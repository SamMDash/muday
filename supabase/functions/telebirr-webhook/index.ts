// Telebirr is intentionally disabled until a repository-owned integration
// implements provider signature verification, amount/currency binding,
// idempotency, and reconciliation. Do not mark orders or memberships paid here.
Deno.serve(async (_req: Request) => {
  return new Response(
    JSON.stringify({
      code: "payment_method_disabled",
      message: "Telebirr payments are not currently enabled.",
    }),
    {
      status: 410,
      headers: {
        "content-type": "application/json",
        "cache-control": "no-store",
      },
    },
  );
});
