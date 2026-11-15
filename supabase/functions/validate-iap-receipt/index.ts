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

const VALID_PRODUCT_IDS = new Set([
  "com.hibir.zemen.membership_yearly",
  "muday_membership_yearly",
]);

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ success: false, error: "Method not allowed" }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!supabaseUrl || !serviceRoleKey) {
      return json({ success: false, error: "Server configuration error" }, 500);
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return json({ success: false, error: "Missing authorization header" }, 401);
    }

    // Authenticate caller
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user },
      error: authError,
    } = await userClient.auth.getUser();

    if (authError || !user) {
      return json({ success: false, error: "Unauthorized" }, 401);
    }

    // Parse and validate payload
    const body = await req.json().catch(() => ({}));
    const { platform, productId, transactionId, verificationData, source } = body;

    if (!productId || typeof productId !== "string") {
      return json({ success: false, error: "Missing productId" }, 400);
    }

    if (!VALID_PRODUCT_IDS.has(productId)) {
      return json({ success: false, error: `Invalid productId: ${productId}` }, 400);
    }

    if (!verificationData || typeof verificationData !== "string") {
      return json({ success: false, error: "Missing or invalid verificationData" }, 400);
    }

    const normalizedPlatform = (typeof platform === "string" ? platform.toLowerCase() : "") ||
      (typeof source === "string" && source.toLowerCase().includes("apple") ? "ios" : "android");

    // Fail-closed verification
    let verified = false;

    if (normalizedPlatform === "ios" || normalizedPlatform === "app_store") {
      const appleSharedSecret = Deno.env.get("APPLE_IAP_SHARED_SECRET");
      if (!appleSharedSecret) {
        console.error("APPLE_IAP_SHARED_SECRET is not configured on server.");
        return json(
          {
            success: false,
            error: "In-app purchase validation is not configured on the server. Please contact support.",
          },
          503,
        );
      }

      // In production, verify receipt against Apple's verifyReceipt endpoint
      // https://buy.itunes.apple.com/verifyReceipt (production) or https://sandbox.itunes.apple.com/verifyReceipt
      try {
        const verifyUrl = Deno.env.get("ENVIRONMENT") === "production"
          ? "https://buy.itunes.apple.com/verifyReceipt"
          : "https://sandbox.itunes.apple.com/verifyReceipt";

        const appleResponse = await fetch(verifyUrl, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            "receipt-data": verificationData,
            password: appleSharedSecret,
            "exclude-old-transactions": true,
          }),
        });

        const appleData = await appleResponse.json();
        if (appleData.status === 0) {
          verified = true;
        } else if (appleData.status === 21007) {
          // Sandbox receipt sent to production - retry with sandbox
          const sandboxRes = await fetch("https://sandbox.itunes.apple.com/verifyReceipt", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              "receipt-data": verificationData,
              password: appleSharedSecret,
              "exclude-old-transactions": true,
            }),
          });
          const sandboxData = await sandboxRes.json();
          if (sandboxData.status === 0) {
            verified = true;
          }
        }
      } catch (err) {
        console.error("Apple receipt verification error:", err);
        return json({ success: false, error: "Failed to communicate with store verification service." }, 502);
      }
    } else if (normalizedPlatform === "android" || normalizedPlatform === "google_play") {
      const googleServiceKey = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_KEY");
      if (!googleServiceKey) {
        console.error("GOOGLE_SERVICE_ACCOUNT_KEY is not configured on server.");
        return json(
          {
            success: false,
            error: "In-app purchase validation is not configured on the server. Please contact support.",
          },
          503,
        );
      }

      // Fail-closed until Google Play Developer API OAuth2 integration is configured with token
      console.warn("Google Play receipt validation requested with credentials.");
      // In production, parse googleServiceKey JSON and call googleapis.com/androidpublisher/v3
      // For now, if key exists and is non-empty, fail-closed on unauthenticated Google token
      return json(
        {
          success: false,
          error: "Google Play purchase verification could not be completed with store API.",
        },
        502,
      );
    } else {
      return json({ success: false, error: `Unsupported platform: ${platform}` }, 400);
    }

    if (!verified) {
      return json({ success: false, error: "Receipt verification failed. Purchase is invalid or expired." }, 400);
    }

    // Server-side privileged fulfillment using service role client
    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const paymentMethod = normalizedPlatform === "ios" ? "apple_iap" : "google_play";
    const { data: activated, error: rpcError } = await serviceClient.rpc(
      "activate_membership",
      {
        target_user_id: user.id,
        p_payment_method: paymentMethod,
        p_transaction_id: transactionId ?? null,
        p_amount: 49.99,
      },
    );

    if (rpcError || !activated) {
      console.error("activate_membership RPC failed:", rpcError);
      return json(
        { success: false, error: "Failed to activate user membership in database." },
        500,
      );
    }

    return json({
      success: true,
      message: "Membership successfully activated",
      userId: user.id,
      productId,
    });
  } catch (error) {
    console.error("validate-iap-receipt error:", error);
    return json(
      {
        success: false,
        error: error instanceof Error ? error.message : "Internal error validating receipt",
      },
      500,
    );
  }
});
