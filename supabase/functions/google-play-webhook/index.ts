import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";
import { parseGoogleRtdnMessage } from "../_shared/google_play.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

const NOTIFICATION_TYPE_MAP: Record<number, { name: string; status: string; autoRenew: boolean }> = {
  1: { name: "SUBSCRIPTION_RECOVERED", status: "active", autoRenew: true },
  2: { name: "SUBSCRIPTION_RENEWED", status: "active", autoRenew: true },
  3: { name: "SUBSCRIPTION_CANCELED", status: "cancelled", autoRenew: false },
  4: { name: "SUBSCRIPTION_PURCHASED", status: "active", autoRenew: true },
  5: { name: "SUBSCRIPTION_ON_HOLD", status: "on_hold", autoRenew: false },
  6: { name: "SUBSCRIPTION_IN_GRACE_PERIOD", status: "in_grace_period", autoRenew: true },
  7: { name: "SUBSCRIPTION_RESTARTED", status: "active", autoRenew: true },
  8: { name: "SUBSCRIPTION_PRICE_CHANGE_CONFIRMED", status: "active", autoRenew: true },
  9: { name: "SUBSCRIPTION_DEFERRED", status: "active", autoRenew: true },
  10: { name: "SUBSCRIPTION_PAUSED", status: "paused", autoRenew: false },
  11: { name: "SUBSCRIPTION_PAUSE_SCHEDULE_CHANGED", status: "active", autoRenew: true },
  12: { name: "SUBSCRIPTION_REVOKED", status: "revoked", autoRenew: false },
  13: { name: "SUBSCRIPTION_EXPIRED", status: "expired", autoRenew: false },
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

    const body = await req.json().catch(() => ({}));

    // Parse Cloud Pub/Sub RTDN payload
    let rtdn: ReturnType<typeof parseGoogleRtdnMessage>;
    try {
      rtdn = parseGoogleRtdnMessage(body);
    } catch (parseErr: any) {
      console.error("Failed to parse RTDN message:", parseErr);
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

    const notifInfo = NOTIFICATION_TYPE_MAP[subNotif.notificationType] || {
      name: `TYPE_${subNotif.notificationType}`,
      status: "active",
      autoRenew: true,
    };

    const eventTime = Number(rtdn.eventTimeMillis) || Date.now();
    const periodStartsAt = new Date(eventTime).toISOString();
    // Default 1-year period if not explicitly updated
    const periodEndsAt = new Date(eventTime + 365 * 24 * 60 * 60 * 1000).toISOString();

    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: result, error: rpcError } = await serviceClient.rpc(
      "process_google_subscription_notification",
      {
        p_notification_type: subNotif.notificationType,
        p_notification_type_name: notifInfo.name,
        p_event_time_millis: eventTime,
        p_purchase_token: subNotif.purchaseToken,
        p_subscription_id: subNotif.subscriptionId,
        p_user_id: null, // Resolved inside RPC by looking up original purchase_token
        p_status: notifInfo.status,
        p_auto_renew: notifInfo.autoRenew,
        p_period_starts_at: periodStartsAt,
        p_period_ends_at: periodEndsAt,
        p_raw_payload: rtdn,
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
