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

export const VALID_PRODUCT_IDS = new Set([
  "com.hibir.zemen.membership_yearly",
  "muday_membership_yearly",
]);

export const ALLOWED_APPLE_BUNDLE_IDS = new Set([
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

export const ALLOWED_GOOGLE_PACKAGE_NAMES = new Set([
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

export interface AppleReceiptItem {
  product_id: string;
  transaction_id: string;
  original_transaction_id?: string;
  purchase_date_ms: string;
  expires_date_ms?: string;
  cancellation_date_ms?: string;
  app_account_token?: string;
  appAccountToken?: string;
  application_username?: string;
}

export function verifyAppleReceiptPayload(
  appleData: any,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId: string,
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

  // 6. MANDATORY Account Binding Check (Task 2)
  // Extract account-binding token from verified transaction or receipt.
  // Must NOT be optional. If missing, reject immediately.
  const appAccountToken =
    targetPurchase.app_account_token ||
    (targetPurchase as any).appAccountToken ||
    (targetPurchase as any).application_username ||
    (receipt as any).app_account_token ||
    (receipt as any).appAccountToken ||
    (receipt as any).application_username;

  if (!appAccountToken || typeof appAccountToken !== "string" || appAccountToken.trim() === "") {
    return {
      valid: false,
      error: "Transaction lacks mandatory account-binding token (StoreKit appAccountToken / applicationUsername). Purchase cannot be verified.",
    };
  }

  if (!authenticatedUserId || appAccountToken.toLowerCase() !== authenticatedUserId.toLowerCase()) {
    return {
      valid: false,
      error: "Purchase is bound to a different application account.",
    };
  }

  return { valid: true };
}

// -----------------------------------------------------------------------------
// Google Play Developer API Integration & Verification (Task 1)
// -----------------------------------------------------------------------------

export interface GoogleServiceAccount {
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export function base64UrlEncode(strOrBuffer: string | Uint8Array): string {
  const bytes = typeof strOrBuffer === "string" ? new TextEncoder().encode(strOrBuffer) : strOrBuffer;
  let binary = "";
  for (let i = 0; i < bytes.byteLength; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

export function pemToBinaryDer(pem: string): Uint8Array {
  const b64 = pem
    .replace(/-----BEGIN (?:RSA )?PRIVATE KEY-----/g, "")
    .replace(/-----END (?:RSA )?PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(b64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

export async function signGoogleJwt(serviceAccount: GoogleServiceAccount): Promise<string> {
  const der = pemToBinaryDer(serviceAccount.private_key);
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    der.buffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const now = Math.floor(Date.now() / 1000);
  const payload = base64UrlEncode(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: "https://www.googleapis.com/auth/androidpublisher",
      aud: serviceAccount.token_uri || "https://oauth2.googleapis.com/token",
      exp: now + 3600,
      iat: now,
    }),
  );

  const dataToSign = new TextEncoder().encode(`${header}.${payload}`);
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", cryptoKey, dataToSign);
  const sigB64 = base64UrlEncode(new Uint8Array(signature));

  return `${header}.${payload}.${sigB64}`;
}

export async function fetchGoogleAccessToken(serviceAccount: GoogleServiceAccount): Promise<string> {
  const jwtAssertion = await signGoogleJwt(serviceAccount);
  const tokenUrl = serviceAccount.token_uri || "https://oauth2.googleapis.com/token";

  const res = await fetch(tokenUrl, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${jwtAssertion}`,
  });

  if (!res.ok) {
    const errText = await res.text().catch(() => "");
    throw new Error(`Google OAuth2 token request failed: ${res.status} ${errText}`);
  }

  const tokenData = await res.json();
  if (!tokenData.access_token) {
    throw new Error("Google OAuth2 response did not contain an access_token");
  }
  return tokenData.access_token;
}

export interface GooglePlayVerificationResult {
  valid: boolean;
  error?: string;
  orderId?: string;
  purchaseTimeMillis?: string;
  productType?: "subscription" | "product";
}

export function verifyGooglePlayPurchasePayload(
  googleData: any,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId: string,
  packageName = "com.hibir.zemen",
): GooglePlayVerificationResult {
  if (!googleData || typeof googleData !== "object") {
    return { valid: false, error: "Empty or invalid Google Play verification data" };
  }

  // 1. Verify package name
  if (!ALLOWED_GOOGLE_PACKAGE_NAMES.has(packageName)) {
    return { valid: false, error: `Unauthorized package name: ${packageName}` };
  }

  // 2. Identify subscription vs product purchase
  const isSubscriptionV2 = Array.isArray(googleData.lineItems);
  const isSubscriptionV1 =
    googleData.kind === "androidpublisher#subscriptionPurchase" ||
    googleData.expiryTimeMillis !== undefined;
  const isProduct =
    googleData.kind === "androidpublisher#productPurchase" ||
    googleData.purchaseState !== undefined;

  // 3. MANDATORY Account Binding Check (Task 1 & Task 2 parity)
  const accountId =
    googleData.obfuscatedExternalAccountId ||
    googleData.externalAccountIdentifiers?.obfuscatedExternalAccountId ||
    googleData.obfuscatedAccountId;

  if (!accountId || typeof accountId !== "string" || accountId.trim() === "") {
    return {
      valid: false,
      error: "Google Play purchase lacks mandatory obfuscatedExternalAccountId binding. Purchase cannot be verified.",
    };
  }

  if (accountId.toLowerCase() !== authenticatedUserId.toLowerCase()) {
    return {
      valid: false,
      error: "Google Play purchase is bound to a different application account.",
    };
  }

  if (isSubscriptionV2) {
    const item = googleData.lineItems.find((l: any) => l.productId === expectedProductId);
    if (!item) {
      return { valid: false, error: `Subscription line item not found for product ${expectedProductId}` };
    }
    const state = googleData.subscriptionState;
    if (state !== "SUBSCRIPTION_STATE_ACTIVE" && state !== "SUBSCRIPTION_STATE_IN_GRACE_PERIOD") {
      return { valid: false, error: `Google Play subscription is not active (state: ${state})` };
    }
    const expiryTime = item.expiryTime ? new Date(item.expiryTime).getTime() : 0;
    if (expiryTime <= Date.now()) {
      return { valid: false, error: "Google Play subscription has expired" };
    }
    return {
      valid: true,
      orderId: googleData.latestOrderId || expectedTransactionId,
      productType: "subscription",
    };
  } else if (isSubscriptionV1) {
    // paymentState: 0 = Pending, 1 = Received, 2 = Free trial
    if (googleData.paymentState === 0) {
      return { valid: false, error: "Google Play payment is still pending confirmation" };
    }
    if (googleData.paymentState !== 1 && googleData.paymentState !== 2) {
      return { valid: false, error: `Invalid Google Play paymentState: ${googleData.paymentState}` };
    }
    if (googleData.cancelReason !== undefined && googleData.cancelReason !== null) {
      return { valid: false, error: `Google Play subscription was cancelled (reason: ${googleData.cancelReason})` };
    }
    const expiresMs = Number(googleData.expiryTimeMillis);
    if (isNaN(expiresMs) || expiresMs <= Date.now()) {
      return { valid: false, error: "Google Play subscription has expired" };
    }
    return {
      valid: true,
      orderId: googleData.orderId || expectedTransactionId,
      purchaseTimeMillis: googleData.startTimeMillis,
      productType: "subscription",
    };
  } else if (isProduct) {
    // purchaseState: 0 = Purchased, 1 = Canceled, 2 = Pending
    if (googleData.purchaseState === 1) {
      return { valid: false, error: "Google Play purchase was canceled or refunded" };
    }
    if (googleData.purchaseState === 2) {
      return { valid: false, error: "Google Play purchase is pending confirmation" };
    }
    if (googleData.purchaseState !== 0) {
      return { valid: false, error: `Invalid Google Play purchaseState: ${googleData.purchaseState}` };
    }
    return {
      valid: true,
      orderId: googleData.orderId || expectedTransactionId,
      purchaseTimeMillis: googleData.purchaseTimeMillis,
      productType: "product",
    };
  }

  return { valid: false, error: "Unrecognized Google Play purchase response format" };
}

export interface GooglePlayApiClient {
  querySubscription(packageName: string, subscriptionId: string, token: string, accessToken: string): Promise<any>;
  queryProduct(packageName: string, productId: string, token: string, accessToken: string): Promise<any>;
}

export const defaultGooglePlayApiClient: GooglePlayApiClient = {
  async querySubscription(packageName: string, subscriptionId: string, token: string, accessToken: string) {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${packageName}/purchases/subscriptions/${subscriptionId}/tokens/${token}`;
    const res = await fetch(url, {
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (!res.ok) {
      const errText = await res.text().catch(() => "");
      throw new Error(`Google Play API error ${res.status}: ${errText}`);
    }
    return res.json();
  },
  async queryProduct(packageName: string, productId: string, token: string, accessToken: string) {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${packageName}/purchases/products/${productId}/tokens/${token}`;
    const res = await fetch(url, {
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (!res.ok) {
      const errText = await res.text().catch(() => "");
      throw new Error(`Google Play API error ${res.status}: ${errText}`);
    }
    return res.json();
  },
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

        // Perform in-depth verification of receipt details with mandatory account binding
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

      let serviceAccount: GoogleServiceAccount;
      try {
        serviceAccount = JSON.parse(googleServiceKeyJson);
        if (!serviceAccount.client_email || !serviceAccount.private_key) {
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

      const packageName = (typeof body.packageName === "string" && body.packageName.trim())
        ? body.packageName.trim()
        : "com.hibir.zemen";

      try {
        const accessToken = await fetchGoogleAccessToken(serviceAccount);

        // Attempt verification via subscription endpoint first, fallback to product endpoint if 404
        let googleData: any;
        try {
          googleData = await defaultGooglePlayApiClient.querySubscription(
            packageName,
            productId,
            purchaseToken,
            accessToken,
          );
        } catch (subErr: any) {
          if (String(subErr.message).includes("404")) {
            googleData = await defaultGooglePlayApiClient.queryProduct(
              packageName,
              productId,
              purchaseToken,
              accessToken,
            );
          } else {
            throw subErr;
          }
        }

        const verificationResult = verifyGooglePlayPurchasePayload(
          googleData,
          productId,
          transactionId.trim(),
          user.id,
          packageName,
        );

        if (!verificationResult.valid) {
          console.error("Google Play purchase validation failed:", verificationResult.error);
          return json(
            { success: false, error: verificationResult.error ?? "Invalid purchase" },
            400,
          );
        }

        verified = true;
      } catch (err: any) {
        console.error("Google Play verification network/API error:", err);
        return json(
          {
            success: false,
            error: `Failed to verify purchase with Google Play Developer API: ${err.message ?? err}`,
          },
          502,
        );
      }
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
