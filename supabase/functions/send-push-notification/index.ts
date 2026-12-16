// Stage 8: native push dispatch is intentionally disabled.
// Supabase Realtime and in-app notifications remain active.
// Do not reintroduce FCM/Firebase credentials or APIs here. Browser Web Push
// will be implemented separately with VAPID subscriptions and this project's
// Supabase Edge Functions once the subscription flow is in place.

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "content-type, x-push-dispatch-secret",
      },
    });
  }

  if (request.method !== "POST") {
    return Response.json({ error: "Method not allowed" }, { status: 405 });
  }

  // Acknowledge legacy database-webhook invocations without forwarding
  // notifications to a third-party native push provider.
  return Response.json({
    ok: true,
    skipped: true,
    reason: "Native remote push is disabled; Supabase in-app notifications remain available.",
  });
});
