import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";
import {
  parseGoogleRtdnMessage,
  verifyGooglePubSubOidcToken,
  fetchAuthoritativeGoogleSubscription,
  DefaultGooglePlayApiClient,
  GooglePlayApiClient,
  GoogleServiceAccountCredentials,
  ALLOWED_GOOGLE_PACKAGE_NAMES,
  VALID_GOOGLE_PRODUCT_IDS,
} from "../_shared/google_play.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const NOTIFICATION_TYPE_MAP: Record<number, string> = {
  1: "SUBSCRIPTION_RECOVERED",
  2: "SUBSCRIPTION_RENEWED",
  3: "SUBSCRIPTION_CANCELED",
  4: "SUBSCRIPTION_PURCHASED",
  5: "SUBSCRIPTION_ON_HOLD",
  6: "SUBSCRIPTION_IN_GRACE_PERIOD",
  7: "SUBSCRIPTION_RESTARTED",
  8: "SUBSCRIPTION_PRICE_CHANGE_CONFIRMED",
  9: "SUBSCRIPTION_DEFERRED",
  10: "SUBSCRIPTION_PAUSED",
  11: "SUBSCRIPTION_PAUSE_SCHEDULE_CHANGED",
  12: "SUBSCRIPTION_REVOKED",
  13: "SUBSCRIPTION_EXPIRED",
};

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

    // 1. Mandatory Pub/Sub Push Authentication: Verify Google OIDC Bearer Token (Fail-Closed)
    const authHeader = req.headers.get("Authorization");
    const expectedAudience = Deno.env.get("GOOGLE_PUBSUB_AUDIENCE")?.trim();
    const expectedEmail = Deno.env.get("GOOGLE_PUBSUB_SERVICE_ACCOUNT_EMAIL")?.trim();

    if (!expectedAudience || !expectedEmail) {
      console.error("[Google Play RTDN] Missing mandatory server configuration: GOOGLE_PUBSUB_AUDIENCE or GOOGLE_PUBSUB_SERVICE_ACCOUNT_EMAIL.");
      return json(
        {
          success: false,
          error: "Pub/Sub authentication configuration is missing on server. Request rejected (fail-closed).",
          code: "PUBSUB_AUTH_UNCONFIGURED",
        },
        500,
      );
    }

    const authResult = await verifyGooglePubSubOidcToken(authHeader, {
      expectedAudience,
      expectedEmail,
      requireAudience: true,
      requireEmail: true,
    });

    if (!authResult.valid) {
      console.error("[Google Play RTDN] Authentication failed:", authResult.error);
      return json({ success: false, error: authResult.error || "Unauthorized Pub/Sub request" }, 401);
    }

    // 2. Parse Cloud Pub/Sub RTDN payload
    const body = await req.json().catch(() => ({}));
    let rtdn: ReturnType<typeof parseGoogleRtdnMessage>;
    try {
      rtdn = parseGoogleRtdnMessage(body);
    } catch (parseErr: any) {
      console.error("[Google Play RTDN] Failed to parse RTDN message:", parseErr);
      return json({ success: false, error: `Invalid RTDN body: ${parseErr?.message || parseErr}` }, 400);
    }

    if (rtdn.testNotification) {
      console.log("[Google Play RTDN] Received test notification from Google Play Console.");
      return json({ success: true, test: true });
    }

    const subNotif = rtdn.subscriptionNotification;
    if (!subNotif) {
      console.log("[Google Play RTDN] Non-subscription notification received, skipping.");
      return json({ success: true, skipped: true });
    }

    // 3. Validate package name and subscription ID against allowlists
    if (!ALLOWED_GOOGLE_PACKAGE_NAMES.has(rtdn.packageName)) {
      console.error(`[Google Play RTDN] Unauthorized package name: ${rtdn.packageName}`);
      return json({ success: false, error: `Unauthorized package name: ${rtdn.packageName}` }, 400);
    }

    if (!VALID_GOOGLE_PRODUCT_IDS.has(subNotif.subscriptionId)) {
      console.error(`[Google Play RTDN] Unauthorized product ID: ${subNotif.subscriptionId}`);
      return json({ success: false, error: `Unauthorized product ID: ${subNotif.subscriptionId}` }, 400);
    }

    // 4. Query Authoritative State from Google Play Developer API
    // Subscription status is NEVER derived from notification types.
    const googleServiceKeyJson = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_KEY");
    if (!googleServiceKeyJson || googleServiceKeyJson.trim() === "") {
      console.error("GOOGLE_SERVICE_ACCOUNT_KEY is not configured on server.");
      return json(
        {
          success: false,
          error: "Google Play Store verification is not yet configured on this server.",
          code: "GOOGLE_PLAY_UNCONFIGURED",
        },
        503,
      );
    }

    let credentials: GoogleServiceAccountCredentials;
    try {
      credentials = JSON.parse(googleServiceKeyJson);
      if (!credentials.client_email || !credentials.private_key) {
        throw new Error("Missing client_email or private_key in service account key");
      }
    } catch (parseErr) {
      console.error("Failed to parse GOOGLE_SERVICE_ACCOUNT_KEY:", parseErr);
      return json(
        {
          success: false,
          error: "Server configuration error for Google Play verification.",
          code: "GOOGLE_PLAY_CONFIG_ERROR",
        },
        500,
      );
    }

    const apiClient: GooglePlayApiClient = new DefaultGooglePlayApiClient(credentials);
    const authoritative = await fetchAuthoritativeGoogleSubscription(
      rtdn.packageName,
      subNotif.subscriptionId,
      subNotif.purchaseToken,
      apiClient,
    );

    if (!authoritative.valid || !authoritative.mappedStatus || !authoritative.periodEndsAt) {
      console.error("[Google Play RTDN] Authoritative subscription fetch failed:", authoritative.error);
      return json(
        {
          success: false,
          error: authoritative.error || "Failed to fetch authoritative Google Play subscription status",
        },
        400,
      );
    }

    const notificationTypeName = NOTIFICATION_TYPE_MAP[subNotif.notificationType] || `TYPE_${subNotif.notificationType}`;
    const eventTime = Number(rtdn.eventTimeMillis) || Date.now();
    const periodStartsAt = authoritative.periodStartsAt || new Date(eventTime).toISOString();

    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    // 5. Update database via RPC with authoritative data
    const { data: result, error: rpcError } = await serviceClient.rpc(
      "process_google_subscription_notification",
      {
        p_notification_type: subNotif.notificationType,
        p_notification_type_name: notificationTypeName,
        p_event_time_millis: eventTime,
        p_purchase_token: subNotif.purchaseToken,
        p_subscription_id: authoritative.productId || subNotif.subscriptionId,
        p_user_id: authoritative.userId || null,
        p_status: authoritative.mappedStatus,
        p_auto_renew: authoritative.autoRenew ?? false,
        p_period_starts_at: periodStartsAt,
        p_period_ends_at: authoritative.periodEndsAt,
        p_raw_payload: {
          rtdn,
          authoritative,
        },
        p_message_id: rtdn.messageId || null,
      },
    );

    if (rpcError) {
      console.error("[Google Play RTDN] process_google_subscription_notification error:", rpcError);
      return json({ success: false, error: rpcError.message }, 500);
    }

    return json({ success: true, processed: result });
  } catch (err: any) {
    console.error("[Google Play RTDN] Handler error:", err);
    return json({ success: false, error: err?.message || "Internal error" }, 500);
  }
});
