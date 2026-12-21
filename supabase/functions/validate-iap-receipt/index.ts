import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

import {
  decodeJWS,
  verifyAppleStoreKit2Transaction,
  verifyAppleLegacyReceipt,
  VALID_APPLE_PRODUCT_IDS,
} from "../_shared/apple_iap.ts";

import {
  verifyGooglePlaySubscription,
  DefaultGooglePlayApiClient,
  VALID_GOOGLE_PRODUCT_IDS,
  GoogleServiceAccountCredentials,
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

export const VALID_PRODUCT_IDS = new Set([
  ...VALID_APPLE_PRODUCT_IDS,
  ...VALID_GOOGLE_PRODUCT_IDS,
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

    let provider: "apple" | "google";
    let originalTransactionId = transactionId.trim();
    let latestTransactionId = transactionId.trim();
    let verifiedPurchaseToken: string | null = null;
    let currentPeriodEndsAt: string;
    let autoRenew = true;
    const runtimeEnvironment = (Deno.env.get("ENVIRONMENT") || "production").trim().toLowerCase();
    let subscriptionEnvironment: "production" | "sandbox" =
      runtimeEnvironment === "production" ? "production" : "sandbox";
    let rawVerificationPayload: Record<string, unknown> = {};

    if (normalizedPlatform === "ios" || normalizedPlatform === "app_store") {
      provider = "apple";

      // Determine if this is a StoreKit 2 JWS token (contains dots) or legacy base64 receipt
      const isStoreKit2JWS = verificationData.includes(".") && verificationData.split(".").length === 3;

      if (isStoreKit2JWS) {
        // StoreKit 2 Verification: Cryptographic signature and Apple Root CA chain verification
        const sk2Result = verifyAppleStoreKit2Transaction(
          verificationData,
          productId,
          transactionId.trim(),
          user.id,
        );

        if (!sk2Result.valid) {
          console.error("[Apple StoreKit 2] Verification failed:", sk2Result.error);
          return json({ success: false, error: sk2Result.error ?? "Invalid StoreKit 2 transaction" }, 400);
        }

        const decodedPayload = sk2Result.verifiedPayload!;
        if (decodedPayload.environment) {
          subscriptionEnvironment =
            decodedPayload.environment.toLowerCase() === "sandbox" ? "sandbox" : "production";
        }
        originalTransactionId = decodedPayload.originalTransactionId || decodedPayload.transactionId;
        latestTransactionId = decodedPayload.transactionId;
        currentPeriodEndsAt = new Date(Number(decodedPayload.expiresDate)).toISOString();
        rawVerificationPayload = decodedPayload as unknown as Record<string, unknown>;
      } else {
        // Legacy StoreKit 1 Verification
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

          if (typeof appleData.environment === "string") {
            subscriptionEnvironment =
              appleData.environment.toLowerCase() === "sandbox" ? "sandbox" : "production";
          }

          const legacyResult = verifyAppleLegacyReceipt(
            appleData,
            productId,
            transactionId.trim(),
            user.id,
          );

          if (!legacyResult.valid) {
            console.error("[Apple Legacy] Verification failed:", legacyResult.error);
            return json({ success: false, error: legacyResult.error ?? "Invalid receipt" }, 400);
          }

          const matched = legacyResult.matchedPurchase!;
          originalTransactionId = matched.original_transaction_id || matched.transaction_id;
          latestTransactionId = matched.transaction_id;
          currentPeriodEndsAt = new Date(Number(matched.expires_date_ms)).toISOString();
          rawVerificationPayload = appleData;
        } catch (err) {
          console.error("Apple receipt verification network error:", err);
          return json(
            { success: false, error: "Failed to communicate with store verification service." },
            502,
          );
        }
      }
    } else if (normalizedPlatform === "android" || normalizedPlatform === "google_play") {
      provider = "google";

      const googleServiceKeyJson = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_KEY");
      if (!googleServiceKeyJson || googleServiceKeyJson.trim() === "") {
        console.error("GOOGLE_SERVICE_ACCOUNT_KEY is not configured on server.");
        return json(
          {
            success: false,
            error: "Google Play Store verification is not yet configured on this server. Please contact support.",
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

      // Extract purchase token from verificationData
      let purchaseToken = verificationData.trim();
      if (purchaseToken.startsWith("{")) {
        try {
          const parsed = JSON.parse(purchaseToken);
          purchaseToken = parsed.purchaseToken || parsed.token || purchaseToken;
        } catch (_) {
          // Keep raw string
        }
      }

      verifiedPurchaseToken = purchaseToken;

      const packageName = (typeof body.packageName === "string" && body.packageName.trim())
        ? body.packageName.trim()
        : "com.mudayshop.app";

      const apiClient = new DefaultGooglePlayApiClient(credentials);
      const googleResult = await verifyGooglePlaySubscription(
        packageName,
        productId,
        purchaseToken,
        user.id,
        apiClient,
      );

      if (!googleResult.valid) {
        console.error("[Google Play] Verification failed:", googleResult.error);
        return json({ success: false, error: googleResult.error ?? "Invalid Google Play purchase" }, 400);
      }

      // Google purchase tokens are stable across subscription renewals; use
      // the token as the subscription identity and the Play order ID as the
      // latest transaction reference.
      originalTransactionId = purchaseToken;
      latestTransactionId = googleResult.orderId || transactionId.trim();
      subscriptionEnvironment = googleResult.environment || subscriptionEnvironment;
      if (!googleResult.expiresAt) {
        return json({
          success: false,
          error: "Google Play did not return a verified subscription expiry.",
          code: "GOOGLE_PLAY_EXPIRY_MISSING",
        }, 400);
      }
      currentPeriodEndsAt = googleResult.expiresAt;
      autoRenew = googleResult.autoRenewing ?? true;
      rawVerificationPayload = { googleResult };
    } else {
      return json({ success: false, error: `Unsupported platform: ${platform}` }, 400);
    }

    // Authoritative Server-Side Subscription Persistence
    const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const startsAt = new Date().toISOString();
    const { data: syncData, error: syncError } = await serviceClient.rpc(
      "sync_buyer_subscription",
      {
        p_user_id: user.id,
        p_provider: provider,
        p_product_id: productId,
        p_status: "active",
        p_original_transaction_id: originalTransactionId,
        p_latest_transaction_id: latestTransactionId,
        p_purchase_token: provider === "google" ? verifiedPurchaseToken : null,
        p_environment: subscriptionEnvironment,
        p_auto_renew: autoRenew,
        p_current_period_starts_at: startsAt,
        p_current_period_ends_at: currentPeriodEndsAt,
        p_raw_payload: rawVerificationPayload,
      },
    );

    if (syncError) {
      console.error("sync_buyer_subscription RPC failed:", syncError);
      return json(
        { success: false, error: syncError.message ?? "Database subscription sync failed" },
        400,
      );
    }

    return json({
      success: true,
      message: "Membership successfully activated",
      userId: user.id,
      productId,
      expiresAt: currentPeriodEndsAt,
      subscription: syncData,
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
