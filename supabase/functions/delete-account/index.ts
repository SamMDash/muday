import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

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
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    if (!serviceRoleKey) {
      return json({ success: false, error: "Account deletion is not configured" }, 500);
    }

    const serviceClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      serviceRoleKey,
      { auth: { autoRefreshToken: false, persistSession: false } },
    );
    const userClient = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      {
        global: {
          headers: {
            Authorization: req.headers.get("Authorization") ?? "",
          },
        },
      },
    );

    const { data: { user: requester }, error: authError } =
      await userClient.auth.getUser();
    if (authError || !requester) {
      return json({ success: false, error: "Not authenticated" }, 401);
    }

    const body = await req.json().catch(() => ({}));
    const requestedUserId = typeof body.userId === "string" ? body.userId : "";
    const targetUserId = requestedUserId || requester.id;

    if (targetUserId !== requester.id) {
      const { data: requesterProfile, error: profileError } = await serviceClient
        .from("profiles")
        .select("role")
        .eq("id", requester.id)
        .maybeSingle();

      if (profileError || requesterProfile?.role?.toString().toLowerCase() !== "admin") {
        return json({ success: false, error: "Admin permission required" }, 403);
      }
    }

    // Anonymize historical orders for seller fulfillment, audit, and tax integrity
    const { error: orderAnonError } = await serviceClient
      .from("orders")
      .update({ user_id: null })
      .eq("user_id", targetUserId);
    if (orderAnonError && !orderAnonError.message.toLowerCase().includes("does not exist")) {
      console.error("Failed to anonymize orders for user:", orderAnonError);
      throw new Error(`Critical failure anonymizing user orders: ${orderAnonError.message}`);
    }

    // Clean up personal and shopping data before auth deletion
    const cleanupTables = [
      ["notifications", "user_id"],
      ["carts", "user_id"],
      ["cart_items", "user_id"],
      ["wishlists", "user_id"],
      ["addresses", "user_id"],
      ["user_addresses", "user_id"],
      ["buyer_profiles", "id"],
      ["seller_profiles", "id"],
      ["profiles", "id"],
    ] as const;

    for (const [table, column] of cleanupTables) {
      const { error } = await serviceClient.from(table).delete().eq(column, targetUserId);
      if (error && !error.message.toLowerCase().includes("does not exist")) {
        console.error(`Cleanup failed for ${table}:`, error);
        // Fail-closed for core profile tables
        if (table === "profiles" || table === "buyer_profiles" || table === "seller_profiles") {
          throw new Error(`Failed to remove user record from ${table}: ${error.message}`);
        }
      }
    }

    const { error: deleteAuthError } =
      await serviceClient.auth.admin.deleteUser(targetUserId);
    if (deleteAuthError) {
      console.error("Failed to delete auth user:", deleteAuthError);
      throw new Error(`Failed to delete user authentication record: ${deleteAuthError.message}`);
    }

    return json({ success: true, userId: targetUserId });
  } catch (error) {
    console.error("Account deletion failed", error);
    return json({
      success: false,
      error: error instanceof Error ? error.message : "Account deletion failed",
    }, 500);
  }
});
