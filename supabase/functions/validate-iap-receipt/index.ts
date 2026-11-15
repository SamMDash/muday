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

const ALLOWED_APPLE_BUNDLE_IDS = new Set([
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

interface AppleReceiptItem {
  product_id: string;
  transaction_id: string;
  original_transaction_id?: string;
  purchase_date_ms: string;
  expires_date_ms?: string;
  cancellation_date_ms?: string;
  app_account_token?: string;
}

function verifyAppleReceiptPayload(
  appleData: any,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId?: string,
): { valid: boolean; error?: string } {
  if (!appleData || appleData.status !== 0) {
    return { valid: false, error: `Apple verification failed with status: ${appleData?.status}` };
  }

  if (!expectedTransactionId || expectedTransactionId.trim() === "") {
    return { valid: false, error: "A non-empty transaction identifier is required for verification." };
  }

  const receipt = appleData.receipt;
  if (!receipt) {
    return { valid: false, error: "Missing receipt object in Apple response" };
  }

  // 1. Verify bundle identifier
  const bundleId = receipt.bundle_id;
  if (!ALLOWED_APPLE_BUNDLE_IDS.has(bundleId)) {
    return { valid: false, error: `Unauthorized bundle ID in receipt: ${bundleId}` };
  }

  // 2. Gather all purchase items from in_app and latest_receipt_info
  const purchases: AppleReceiptItem[] = [];
  if (Array.isArray(receipt.in_app)) {
    purchases.push(...receipt.in_app);
  }
  if (Array.isArray(appleData.latest_receipt_info)) {
    purchases.push(...appleData.latest_receipt_info);
  }

  if (purchases.length === 0) {
    return { valid: false, error: "No purchase records found in Apple receipt" };
  }

  // 3. Find exact matching transaction by transaction_id
  const targetPurchase = purchases.find((item) => item.transaction_id === expectedTransactionId);
  if (!targetPurchase) {
    return {
      valid: false,
      error: `Transaction ID ${expectedTransactionId} does not match any transaction record in receipt`,
    };
  }

  // Verify that the matched transaction is for the expected product
  if (targetPurchase.product_id !== expectedProductId) {
    return {
      valid: false,
      error: `Transaction ${expectedTransactionId} is for product ${targetPurchase.product_id}, expected ${expectedProductId}`,
    };
  }

  // 4. Verify purchase is not revoked/refunded
  if (targetPurchase.cancellation_date_ms) {
    return { valid: false, error: "Purchase was cancelled or refunded by Apple" };
  }

  // 5. Require valid, parseable subscription expiration timestamp for yearly subscription
  if (!targetPurchase.expires_date_ms) {
    return { valid: false, error: "Subscription purchase record is missing an expiration timestamp" };
  }

  const expiresMs = Number(targetPurchase.expires_date_ms);
  if (isNaN(expiresMs) || expiresMs <= 0) {
    return { valid: false, error: "Subscription expiration timestamp is invalid or unparseable" };
  }

  if (expiresMs <= Date.now()) {
    return { valid: false, error: "Membership subscription has expired" };
  }

  // 6. Account binding check (StoreKit 2 appAccountToken or StoreKit 1 applicationUsername)
  const appAccountToken =
    targetPurchase.app_account_token ||
    (targetPurchase as any).appAccountToken ||
    (targetPurchase as any).application_username ||
    (receipt as any).app_account_token ||
    (receipt as any).appAccountToken ||
    (receipt as any).application_username;

  if (appAccountToken && authenticatedUserId) {
    if (appAccountToken.toLowerCase() !== authenticatedUserId.toLowerCase()) {
      return { valid: false, error: "Purchase is bound to a different application account." };
    }
  }

  return { valid: true };
}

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

    // Authenticate caller JWT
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

    if (!transactionId || typeof transactionId !== "string" || transactionId.trim() === "") {
      return json({ success: false, error: "A non-empty transactionId is required for membership activation." }, 400);
    }

    if (!verificationData || typeof verificationData !== "string") {
      return json({ success: false, error: "Missing or invalid verificationData" }, 400);
    }

    const normalizedPlatform = (typeof platform === "string" ? platform.toLowerCase() : "") ||
      (typeof source === "string" && source.toLowerCase().includes("apple") ? "ios" : "android");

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

      try {
        const verifyUrl = Deno.env.get("ENVIRONMENT") === "production"
          ? "https://buy.itunes.apple.com/verifyReceipt"
          : "https://sandbox.itunes.apple.com/verifyReceipt";

        let appleResponse = await fetch(verifyUrl, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            "receipt-data": verificationData,
            password: appleSharedSecret,
            "exclude-old-transactions": false,
          }),
        });

        let appleData = await appleResponse.json();

        // Status 21007 indicates sandbox receipt sent to production server - retry with sandbox
        if (appleData.status === 21007) {
          appleResponse = await fetch("https://sandbox.itunes.apple.com/verifyReceipt", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              "receipt-data": verificationData,
              password: appleSharedSecret,
              "exclude-old-transactions": false,
            }),
          });
          appleData = await appleResponse.json();
        }

        // Perform in-depth verification of receipt details
        const verificationResult = verifyAppleReceiptPayload(
          appleData,
          productId,
          transactionId.trim(),
          user.id,
        );

        if (!verificationResult.valid) {
          console.error("Apple receipt content validation failed:", verificationResult.error);
          return json(
            { success: false, error: verificationResult.error ?? "Invalid receipt" },
            400,
          );
        }

        verified = true;
      } catch (err) {
        console.error("Apple receipt verification network error:", err);
        return json(
          { success: false, error: "Failed to communicate with store verification service." },
          502,
        );
      }
    } else if (normalizedPlatform === "android" || normalizedPlatform === "google_play") {
      const googleServiceKey = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_KEY");
      if (!googleServiceKey) {
        console.error("GOOGLE_SERVICE_ACCOUNT_KEY is not configured on server.");
        return json(
          {
            success: false,
            error: "Google Play Store verification is not yet configured on this server. Please contact support.",
          },
          503,
        );
      }

      // Fail-closed: Never simulate successful verification for Google Play
      return json(
        {
          success: false,
          error: "Google Play Developer API backend verification is pending service account activation.",
        },
        503,
      );
    } else {
      return json({ success: false, error: `Unsupported platform: ${platform}` }, 400);
    }

    if (!verified) {
      return json(
        { success: false, error: "Receipt verification failed. Purchase is invalid or expired." },
        400,
      );
    }

    // Privileged membership activation via service client
    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const paymentMethod = normalizedPlatform === "ios" ? "apple_iap" : "google_play";
    const { data: activated, error: rpcError } = await serviceClient.rpc(
      "activate_membership",
      {
        target_user_id: user.id,
        p_payment_method: paymentMethod,
        p_transaction_id: transactionId.trim(),
      },
    );

    if (rpcError || !activated) {
      console.error("activate_membership RPC failed:", rpcError);
      const errorMsg = rpcError?.message ?? "Database activation failed";
      return json(
        { success: false, error: errorMsg },
        400,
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
