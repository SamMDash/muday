import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";
import { parseAppStoreNotificationV2, ALLOWED_APPLE_BUNDLE_IDS } from "../_shared/apple_iap.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ success: false, error: "Method not allowed" }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!supabaseUrl || !serviceRoleKey) {
      console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
      return json({ success: false, error: "Server configuration error" }, 500);
    }

    const body = await req.json().catch(() => ({}));
    const signedPayload = body.signedPayload;

    if (!signedPayload || typeof signedPayload !== "string") {
      return json({ success: false, error: "Missing signedPayload" }, 400);
    }

    // Parse notification
    let parsedNotification: ReturnType<typeof parseAppStoreNotificationV2>;
    try {
      parsedNotification = parseAppStoreNotificationV2(signedPayload);
    } catch (parseErr: any) {
      console.error("Failed to parse App Store notification:", parseErr);
      return json({ success: false, error: `Invalid notification payload: ${parseErr?.message || parseErr}` }, 400);
    }

    const {
      notificationUUID,
      notificationType,
      subtype,
      environment,
      transactionPayload,
      renewalPayload,
    } = parsedNotification;

    if (transactionPayload?.bundleId && !ALLOWED_APPLE_BUNDLE_IDS.has(transactionPayload.bundleId)) {
      console.error(`[Apple Webhook] Unauthorized bundleId: ${transactionPayload.bundleId}`);
      return json({ success: false, error: `Unauthorized bundle identifier: ${transactionPayload.bundleId}` }, 400);
    }

    if (notificationType === "TEST") {
      console.log(`[Apple Webhook] Test notification received (UUID: ${notificationUUID}).`);
      return json({ success: true, test: true, notificationUUID });
    }

    console.log(`[Apple Webhook] Received ${notificationType} (subtype: ${subtype}) UUID: ${notificationUUID}`);

    // Map Apple notification to database lifecycle state
    let mappedStatus: "active" | "cancelled" | "in_grace_period" | "billing_retry" | "expired" | "revoked" | null = null;
    let gracePeriodEndsAt: string | null = null;
    let revocationAt: string | null = null;
    let revocationReason: string | null = null;
    const autoRenew = renewalPayload ? renewalPayload.autoRenewStatus === 1 : false;

    switch (notificationType) {
      case "SUBSCRIBED":
      case "DID_RENEW":
        mappedStatus = "active";
        break;
      case "DID_CHANGE_RENEWAL_STATUS":
        mappedStatus = autoRenew ? "active" : "cancelled";
        break;
      case "DID_FAIL_TO_RENEW":
        if (renewalPayload?.isInBillingRetryPeriod) {
          mappedStatus = "billing_retry";
        } else if (renewalPayload?.gracePeriodExpiresDate) {
          mappedStatus = "in_grace_period";
          gracePeriodEndsAt = new Date(Number(renewalPayload.gracePeriodExpiresDate)).toISOString();
        } else {
          mappedStatus = "billing_retry";
        }
        break;
      case "GRACE_PERIOD_EXPIRED":
      case "EXPIRED":
        mappedStatus = "expired";
        break;
      case "REVOKE":
      case "REFUND":
        mappedStatus = "revoked";
        revocationAt = transactionPayload?.revocationDate
          ? new Date(Number(transactionPayload.revocationDate)).toISOString()
          : new Date().toISOString();
        revocationReason = transactionPayload?.revocationReason != null
          ? `Apple revocation reason code: ${transactionPayload.revocationReason}`
          : "Apple App Store revocation";
        break;
      case "CONSUMPTION_REQUEST":
        console.log(`[Apple Webhook] Informational notification type ${notificationType}, safely skipped.`);
        return json({ success: true, skipped: true, notificationType, notificationUUID });
      default:
        // Fail-closed: Never default unknown notification types to "active"
        console.warn(`[Apple Webhook] Unsupported or unknown Apple notification type: ${notificationType}. Safely rejected.`);
        return json(
          {
            success: false,
            error: `Unsupported Apple notification type: ${notificationType}. Entitlement unchanged.`,
            notificationType,
          },
          400,
        );
    }

    const originalTransactionId = transactionPayload?.originalTransactionId;
    const transactionId = transactionPayload?.transactionId || originalTransactionId;
    const productId = transactionPayload?.productId || renewalPayload?.autoRenewProductId;
    const appAccountToken = transactionPayload?.appAccountToken; // UUID of user if present

    let periodStartsAt: string = new Date().toISOString();
    if (transactionPayload?.originalPurchaseDate || transactionPayload?.purchaseDate) {
      const dateMs = Number(transactionPayload.purchaseDate || transactionPayload.originalPurchaseDate);
      if (!isNaN(dateMs)) {
        periodStartsAt = new Date(dateMs).toISOString();
      }
    }

    // Authoritative expiration: Never fabricate one-year expiration dates.
    let periodEndsAt: string | null = null;
    if (transactionPayload?.expiresDate) {
      const dateMs = Number(transactionPayload.expiresDate);
      if (!isNaN(dateMs) && dateMs > 0) {
        periodEndsAt = new Date(dateMs).toISOString();
      }
    }

    // For states that confer access (active, cancelled, in_grace_period, billing_retry),
    // a valid cryptographically verified expiresDate from Apple is strictly mandatory.
    if (["active", "cancelled", "in_grace_period", "billing_retry"].includes(mappedStatus)) {
      if (!periodEndsAt) {
        console.error(`[Apple Webhook] Missing mandatory expiresDate in verified transaction payload for ${notificationType}`);
        return json(
          {
            success: false,
            error: `Missing mandatory expiresDate in transaction payload for ${notificationType}. Entitlement activation rejected.`,
          },
          400,
        );
      }
    } else if (!periodEndsAt) {
      // Terminal events (revoked, expired) use current timestamp if expiresDate was omitted by Apple
      periodEndsAt = new Date().toISOString();
    }

    // Call database RPC with service role client
    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: result, error: rpcError } = await serviceClient.rpc(
      "process_apple_subscription_notification",
      {
        p_notification_uuid: notificationUUID,
        p_notification_type: notificationType,
        p_subtype: subtype || null,
        p_original_transaction_id: originalTransactionId || null,
        p_transaction_id: transactionId || null,
        p_user_id: appAccountToken || null,
        p_product_id: productId || "com.hibir.zemen.membership_yearly",
        p_status: mappedStatus,
        p_environment: environment,
        p_auto_renew: autoRenew,
        p_period_starts_at: periodStartsAt,
        p_period_ends_at: periodEndsAt,
        p_grace_period_ends_at: gracePeriodEndsAt,
        p_revocation_at: revocationAt,
        p_revocation_reason: revocationReason,
        p_raw_payload: {
          notificationType,
          subtype,
          notificationUUID,
          transactionPayload,
          renewalPayload,
        },
      },
    );

    if (rpcError) {
      console.error("[Apple Webhook] process_apple_subscription_notification RPC error:", rpcError);
      return json({ success: false, error: rpcError.message }, 500);
    }

    return json({ success: true, processed: result });
  } catch (err: any) {
    console.error("[Apple Webhook] Handler error:", err);
    return json({ success: false, error: err?.message || "Internal error" }, 500);
  }
});
