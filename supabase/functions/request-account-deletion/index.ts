import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

function secretKey() {
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (legacy) return legacy;
  const keys = Deno.env.get("SUPABASE_SECRET_KEYS");
  if (keys) {
    try { return JSON.parse(keys).default ?? ""; } catch { /* handled below */ }
  }
  return "";
}
async function sha256(value: string) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}
function randomToken() {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ success: false, error: "Method not allowed" }, 405);

  const apiKey = Deno.env.get("RESEND_API_KEY");
  if (!apiKey) {
    return json({
      success: false,
      code: "EMAIL_PROVIDER_NOT_CONFIGURED",
      error: "Account deletion email is not configured yet. Add RESEND_API_KEY to Supabase Edge Function secrets and try again.",
    }, 503);
  }
  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const adminKey = secretKey();
  if (!url || !adminKey) return json({ success: false, error: "Account deletion is not configured." }, 500);

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    const jwt = authorization.replace(/^Bearer\s+/i, "");
    if (!jwt) return json({ success: false, error: "Not authenticated." }, 401);

    const admin = createClient(url, adminKey, { auth: { autoRefreshToken: false, persistSession: false } });
    const { data: { user }, error: authError } = await admin.auth.getUser(jwt);
    if (authError || !user || !user.email) return json({ success: false, error: "Not authenticated." }, 401);
    if (!user.email_confirmed_at) {
      return json({ success: false, error: "Please verify your email address before requesting account deletion." }, 403);
    }

    const rawToken = randomToken();
    const tokenHash = await sha256(rawToken);
    const { error: cancelError } = await admin.schema("private")
      .from("account_deletion_requests")
      .update({ status: "cancelled" })
      .eq("user_id", user.id)
      .eq("status", "pending");
    if (cancelError) throw new Error("Could not prepare the confirmation request.");

    const { error: insertError } = await admin.schema("private")
      .from("account_deletion_requests")
      .insert({ user_id: user.id, token_hash: tokenHash, expires_at: new Date(Date.now() + 30 * 60 * 1000).toISOString() });
    if (insertError) throw new Error("Could not create the confirmation request.");

    const confirmationUrl = `${url}/functions/v1/delete-account?token=${encodeURIComponent(rawToken)}`;
    const html = `<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><title>Confirm MUDAY account deletion</title></head><body style="font-family:Arial,sans-serif;background:#111;color:#f5f1e8;padding:32px 18px"><main style="max-width:520px;margin:40px auto;background:#1c1c1c;border:1px solid #9b7b35;border-radius:18px;padding:28px"><h1 style="color:#d6b45b">Confirm account deletion</h1><p>You requested permanent deletion of your MUDAY account. This link expires in 30 minutes and can only be used once.</p><p>Open the MUDAY app to review and confirm the deletion. If the app is not installed, you can confirm securely in this browser instead.</p><a href="muday://auth/account-deletion/confirm?token=${encodeURIComponent(rawToken)}" style="display:inline-block;background:#c9a64d;color:#111;padding:13px 20px;border-radius:10px;text-decoration:none;font-weight:bold">Open MUDAY</a><form method="POST" action="${confirmationUrl}" style="margin-top:22px"><input type="hidden" name="token" value="${rawToken}"><button type="submit" style="background:transparent;color:#d6b45b;border:1px solid #9b7b35;padding:12px 18px;border-radius:10px">Confirm deletion in browser</button></form><p style="color:#aaa;font-size:12px;margin-top:24px">If you did not request this, ignore this email. Your account will remain active.</p></main><script>setTimeout(function(){window.location.href='muday://auth/account-deletion/confirm?token=${encodeURIComponent(rawToken)}'},350)</script></body></html>`;
    const mail = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${apiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        from: "MUDAY <no-reply@mail.mudayshop.com>",
        to: [user.email],
        subject: "Confirm your MUDAY account deletion",
        html,
        text: `You requested permanent deletion of your MUDAY account. This link expires in 30 minutes and can only be used once. Open: ${confirmationUrl}`,
      }),
    });
    if (!mail.ok) {
      await admin.schema("private").from("account_deletion_requests").delete().eq("token_hash", tokenHash);
      console.error("Resend rejected account deletion email", { status: mail.status });
      return json({ success: false, error: "We could not send the confirmation email. Your account has not been deleted. Please try again later." }, 502);
    }
    return json({ success: true, message: "A confirmation link has been sent to your verified email address.", expiresInMinutes: 30 });
  } catch (error) {
    console.error("Account deletion request failed", error instanceof Error ? error.name : "UnknownError");
    return json({ success: false, error: "Could not request account deletion. Your account is unchanged." }, 500);
  }
});
