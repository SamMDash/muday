const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const dispatchSecret = Deno.env.get("PUSH_DISPATCH_SECRET") ?? "";
const serviceAccountRaw = Deno.env.get("FCM_SERVICE_ACCOUNT_JSON") ?? "";
const configuredFcmProjectId = Deno.env.get("FCM_PROJECT_ID") ?? "";

function json(status: number, body: Record<string, unknown>) {
  return Response.json(body, { status });
}

function constantTimeEqual(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a);
  const right = new TextEncoder().encode(b);
  let difference = left.length ^ right.length;
  for (let i = 0; i < Math.max(left.length, right.length); i++) {
    difference |= (left[i] ?? 0) ^ (right[i] ?? 0);
  }
  return difference === 0;
}

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function pemToBytes(pem: string): Uint8Array {
  const base64 = pem.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");
  const binary = atob(base64);
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}

async function getFcmAccessToken(account: { client_email: string; private_key: string }): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const claims = base64Url(new TextEncoder().encode(JSON.stringify({
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  })));
  const unsigned = header + "." + claims;
  const key = await crypto.subtle.importKey(
    "pkcs8", pemToBytes(account.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
  );
  const signature = new Uint8Array(await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned),
  ));
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: unsigned + "." + base64Url(signature),
    }),
  });
  if (!response.ok) throw new Error("FCM OAuth token request failed");
  const result = await response.json();
  if (typeof result.access_token !== "string") throw new Error("FCM OAuth response omitted access token");
  return result.access_token;
}

async function db(path: string, init: RequestInit = {}): Promise<Response> {
  return await fetch(`${supabaseUrl}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });
}

function preferenceAllows(preferences: Record<string, unknown>, type: string): boolean {
  if (preferences.allowPushNotifications === false || preferences.pauseAll === true) return false;
  const normalized = type.toLowerCase();
  const key = /order|shipment|delivery|fulfillment/.test(normalized) ? "orderUpdates"
    : /promotion|offer|campaign/.test(normalized) ? "promotions"
    : /restock|stock/.test(normalized) ? "restockAlerts"
    : /security|account|password/.test(normalized) ? "securityAlerts"
    : /message|chat/.test(normalized) ? "messageAlerts" : "";
  return !key || preferences[key] !== false;
}

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") return json(405, { error: "Method not allowed" });
  if (!supabaseUrl || !serviceRoleKey || !dispatchSecret || !serviceAccountRaw) {
    return json(503, { error: "Native push delivery is not configured" });
  }
  const suppliedSecret = request.headers.get("x-push-dispatch-secret") ?? "";
  if (!constantTimeEqual(suppliedSecret, dispatchSecret)) return json(401, { error: "Unauthorized" });

  try {
    const payload = await request.json();
    const notification = payload?.record;
    if (!notification || typeof notification.id !== "string" ||
        typeof notification.user_id !== "string" ||
        typeof notification.title !== "string" || typeof notification.body !== "string") {
      return json(400, { error: "Expected a notifications INSERT webhook payload" });
    }

    const userId = encodeURIComponent(notification.user_id);
    const [profileResponse, tokensResponse] = await Promise.all([
      db(`profiles?id=eq.${userId}&select=notification_preferences`),
      db(`device_push_tokens?user_id=eq.${userId}&select=id,token,platform,app_identifier`),
    ]);
    if (!profileResponse.ok || !tokensResponse.ok) throw new Error("Could not load preferences or registered devices");
    const profiles = await profileResponse.json();
    const tokens = await tokensResponse.json();
    const preferences = (profiles[0]?.notification_preferences ?? {}) as Record<string, unknown>;
    const type = String(notification.type ?? "general");
    if (!preferenceAllows(preferences, type) || !Array.isArray(tokens) || tokens.length === 0) {
      return json(200, { ok: true, skipped: true, reason: "Preferences disabled or no registered devices" });
    }

    const account = JSON.parse(serviceAccountRaw);
    // The service account project is the safe default for existing deployments.
    // An explicit FCM_PROJECT_ID may override it, but must match the credential.
    const fcmProjectId = configuredFcmProjectId || account.project_id;
    if (!account.project_id || !account.client_email || !account.private_key ||
        account.project_id !== fcmProjectId) {
      throw new Error("FCM service account does not match the configured MUDAY Firebase project");
    }
    const accessToken = await getFcmAccessToken(account);
    let sent = 0, invalid = 0, failed = 0;

    for (const device of tokens) {
      if (!["android", "ios"].includes(device.platform) ||
          !["com.mudayshop.app", "com.mudayshop.app.debug", "com.hibir.zemen", "com.hibir.zemen.debug"].includes(device.app_identifier)) continue;

      const claimResponse = await db("rpc/claim_push_delivery", {
        method: "POST",
        body: JSON.stringify({ p_notification_id: notification.id, p_device_token_id: device.id }),
      });
      if (!claimResponse.ok) throw new Error("Could not claim push delivery");
      if (await claimResponse.json() !== true) continue;

      const fcmResponse = await fetch(
        `https://fcm.googleapis.com/v1/projects/${fcmProjectId}/messages:send`,
        {
          method: "POST",
          headers: { Authorization: `Bearer ${accessToken}`, "Content-Type": "application/json" },
          body: JSON.stringify({
            message: {
              token: device.token,
              notification: { title: notification.title.slice(0, 120), body: notification.body.slice(0, 500) },
              data: { notification_id: String(notification.id), type },
              android: { priority: "high", notification: { channel_id: "muday_notifications" } },
              apns: { payload: { aps: { sound: "default" } } },
            },
          }),
        },
      );

      const filter = `device_push_deliveries?notification_id=eq.${notification.id}&device_token_id=eq.${device.id}`;
      if (fcmResponse.ok) {
        const update = await db(filter, {
          method: "PATCH",
          body: JSON.stringify({ status: "sent", sent_at: new Date().toISOString(), last_error: null }),
          headers: { Prefer: "return=minimal" },
        });
        if (!update.ok) throw new Error("Could not persist successful push delivery");
        sent++;
        continue;
      }

      const failure = await fcmResponse.json().catch(() => ({}));
      const details = failure?.error?.details ?? [];
      const isUnregistered = fcmResponse.status === 404 ||
        details.some((detail: Record<string, unknown>) => detail?.errorCode === "UNREGISTERED");
      if (isUnregistered) {
        // Persist the failure before deleting the token. The FK now uses
        // ON DELETE SET NULL so the delivery audit row survives token cleanup.
        const deliveryUpdate = await db(filter, {
          method: "PATCH",
          body: JSON.stringify({ status: "failed", last_error: "FCM token expired; removed" }),
          headers: { Prefer: "return=minimal" },
        });
        if (!deliveryUpdate.ok) {
          throw new Error("Could not persist expired-token delivery failure");
        }
        const remove = await db(`device_push_tokens?id=eq.${device.id}`, {
          method: "DELETE", headers: { Prefer: "return=minimal" },
        });
        if (!remove.ok) throw new Error("Could not remove expired device token");
        invalid++;
        continue;
      }

      const deliveryUpdate = await db(filter, {
        method: "PATCH",
        body: JSON.stringify({ status: "failed", last_error: `FCM HTTP ${fcmResponse.status}` }),
        headers: { Prefer: "return=minimal" },
      });
      if (!deliveryUpdate.ok) {
        throw new Error("Could not persist failed push delivery");
      }
      failed++;
    }

    return failed > 0
      ? json(502, { ok: false, sent, invalid, failed })
      : json(200, { ok: true, sent, invalid, failed });
  } catch (error) {
    console.error("Push dispatch failed:", error instanceof Error ? error.message : "unknown error");
    return json(500, { error: "Push dispatch failed" });
  }
});
