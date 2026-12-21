/**
 * Google Play Developer API & RTDN Verification Module
 * Provides authoritative verification for Google Play Subscription (V2 & V1),
 * in-app products, automatic acknowledgement, and Cloud Pub/Sub RTDN messages.
 */

export const ALLOWED_GOOGLE_PACKAGE_NAMES = new Set([
  "com.mudayshop.app",
  "com.mudayshop.app.debug",
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

export const VALID_GOOGLE_PRODUCT_IDS = new Set([
  "com.hibir.zemen.membership_yearly",
  "muday_membership_yearly",
]);

export interface GoogleServiceAccountCredentials {
  client_email: string;
  private_key: string;
  token_uri?: string;
  project_id?: string;
}

export interface GoogleSubscriptionPurchaseV2 {
  kind?: string;
  startTime?: string;
  regionCode?: string;
  subscriptionState:
    | "SUBSCRIPTION_STATE_UNSPECIFIED"
    | "SUBSCRIPTION_STATE_PENDING"
    | "SUBSCRIPTION_STATE_ACTIVE"
    | "SUBSCRIPTION_STATE_PAUSED"
    | "SUBSCRIPTION_STATE_IN_GRACE_PERIOD"
    | "SUBSCRIPTION_STATE_ON_HOLD"
    | "SUBSCRIPTION_STATE_CANCELED"
    | "SUBSCRIPTION_STATE_EXPIRED";
  latestOrderId?: string;
  calculationSequence?: string;
  lineItems: Array<{
    productId: string;
    expiryTime: string; // ISO 8601
    autoRenewingPlan?: {
      autoRenewEnabled: boolean;
    };
  }>;
  acknowledgementState?: "ACKNOWLEDGEMENT_STATE_UNSPECIFIED" | "ACKNOWLEDGEMENT_STATE_PENDING" | "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED";
  externalAccountIdentifiers?: {
    obfuscatedExternalAccountId?: string;
    obfuscatedExternalProfileId?: string;
  };
  canceledStateContext?: {
    userInitiatedCancellation?: {
      cancelSurveyResult?: {
        reason?: string;
      };
      cancelTime?: string;
    };
    systemInitiatedCancellation?: Record<string, unknown>;
  };
  testPurchase?: Record<string, unknown>;
}

export interface GoogleSubscriptionPurchaseV1 {
  kind?: string;
  startTimeMillis?: string;
  expiryTimeMillis: string;
  autoRenewing?: boolean;
  priceCurrencyCode?: string;
  priceAmountMicros?: string;
  countryCode?: string;
  developerPayload?: string;
  paymentState?: number; // 0: Pending, 1: Received, 2: Free trial, 3: Deferred
  cancelReason?: number; // 0: User, 1: System, 2: Replaced, 3: Developer
  userCancellationTimeMillis?: string;
  orderId?: string;
  linkedPurchaseToken?: string;
  purchaseType?: number; // 0: Test
  acknowledgementState: number; // 0: Yet to be acknowledged, 1: Acknowledged
  obfuscatedExternalAccountId?: string;
  obfuscatedExternalProfileId?: string;
}

export interface GoogleProductPurchase {
  kind?: string;
  purchaseTimeMillis: string;
  purchaseState: number; // 0: Purchased, 1: Canceled, 2: Pending
  consumptionState: number; // 0: Yet to be consumed, 1: Consumed
  developerPayload?: string;
  orderId?: string;
  purchaseType?: number; // 0: Test
  acknowledgementState: number; // 0: Yet to be acknowledged, 1: Acknowledged
  obfuscatedExternalAccountId?: string;
  obfuscatedExternalProfileId?: string;
}

export interface GoogleRtdnNotification {
  version: string;
  packageName: string;
  eventTimeMillis: string;
  subscriptionNotification?: {
    version: string;
    notificationType: number;
    purchaseToken: string;
    subscriptionId: string;
  };
  oneTimeProductNotification?: {
    version: string;
    notificationType: number;
    purchaseToken: string;
    sku: string;
  };
  testNotification?: {
    version: string;
  };
}

/**
 * Standard interface for Google Play Developer API operations.
 * Allows clean dependency injection for unit and integration testing without live store accounts.
 */
export interface GooglePlayApiClient {
  getSubscriptionV2(packageName: string, token: string): Promise<GoogleSubscriptionPurchaseV2>;
  getSubscriptionV1(packageName: string, subscriptionId: string, token: string): Promise<GoogleSubscriptionPurchaseV1>;
  getProduct(packageName: string, productId: string, token: string): Promise<GoogleProductPurchase>;
  acknowledgeSubscription(packageName: string, subscriptionId: string, token: string): Promise<void>;
  acknowledgeProduct(packageName: string, productId: string, token: string): Promise<void>;
}

/**
 * Helper to strip PEM headers and decode base64 into PKCS#8 Uint8Array.
 */
export function pemToBinary(pem: string): Uint8Array {
  const cleanPem = pem
    .replace(/-----BEGIN[ A-Z0-9_-]+-----/g, "")
    .replace(/-----END[ A-Z0-9_-]+-----/g, "")
    .replace(/\\n/g, "")
    .replace(/\s+/g, "");

  const binaryString = atob(cleanPem);
  const bytes = new Uint8Array(binaryString.length);
  for (let i = 0; i < binaryString.length; i++) {
    bytes[i] = binaryString.charCodeAt(i);
  }
  return bytes;
}

function base64UrlEncode(bytesOrStr: Uint8Array | string): string {
  let base64: string;
  if (typeof bytesOrStr === "string") {
    base64 = btoa(bytesOrStr);
  } else {
    let binary = "";
    for (let i = 0; i < bytesOrStr.byteLength; i++) {
      binary += String.fromCharCode(bytesOrStr[i]);
    }
    base64 = btoa(binary);
  }
  return base64.replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

export function base64UrlDecode(b64url: string): Uint8Array {
  let b64 = b64url.replace(/-/g, "+").replace(/_/g, "/");
  while (b64.length % 4 !== 0) {
    b64 += "=";
  }
  const binary = atob(b64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

/**
 * Signs a JWT with RSA-SHA256 using standard Web Crypto API.
 */
export async function createGoogleServiceAccountJwt(credentials: GoogleServiceAccountCredentials): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const tokenUri = credentials.token_uri || "https://oauth2.googleapis.com/token";
  const claimSet = {
    iss: credentials.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: tokenUri,
    exp: now + 3600,
    iat: now,
  };

  const headerB64 = base64UrlEncode(JSON.stringify(header));
  const claimB64 = base64UrlEncode(JSON.stringify(claimSet));
  const unsignedPayload = `${headerB64}.${claimB64}`;

  const binaryKey = pemToBinary(credentials.private_key);
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    binaryKey,
    {
      name: "RSASSA-PKCS1-v1_5",
      hash: "SHA-256",
    },
    false,
    ["sign"],
  );

  const encoder = new TextEncoder();
  const signatureBuffer = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    encoder.encode(unsignedPayload),
  );

  const signatureB64 = base64UrlEncode(new Uint8Array(signatureBuffer));
  return `${unsignedPayload}.${signatureB64}`;
}

// In-memory token cache for Google OAuth2
let cachedToken: { accessToken: string; expiresAt: number } | null = null;

export async function fetchGoogleAccessToken(credentials: GoogleServiceAccountCredentials): Promise<string> {
  const now = Date.now();
  if (cachedToken && cachedToken.expiresAt > now + 300000) {
    // Return cached token if valid for at least 5 more minutes
    return cachedToken.accessToken;
  }

  const jwt = await createGoogleServiceAccountJwt(credentials);
  const tokenUri = credentials.token_uri || "https://oauth2.googleapis.com/token";

  const response = await fetch(tokenUri, {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }).toString(),
  });

  if (!response.ok) {
    const errorText = await response.text();
    throw new Error(`Failed to obtain Google access token: HTTP ${response.status} - ${errorText}`);
  }

  const data = await response.json();
  const expiresIn = Number(data.expires_in) || 3600;
  cachedToken = {
    accessToken: data.access_token,
    expiresAt: now + expiresIn * 1000,
  };

  return data.access_token;
}

export function resetGoogleTokenCache(): void {
  cachedToken = null;
}

/**
 * Production implementation of GooglePlayApiClient that connects to Google Play Developer API.
 */
export class DefaultGooglePlayApiClient implements GooglePlayApiClient {
  private credentials: GoogleServiceAccountCredentials;

  constructor(credentials: GoogleServiceAccountCredentials) {
    this.credentials = credentials;
  }

  private async fetchWithAuth(url: string, init?: RequestInit): Promise<Response> {
    const token = await fetchGoogleAccessToken(this.credentials);
    const headers = new Headers(init?.headers);
    headers.set("Authorization", `Bearer ${token}`);
    headers.set("Accept", "application/json");

    return fetch(url, {
      ...init,
      headers,
    });
  }

  async getSubscriptionV2(packageName: string, token: string): Promise<GoogleSubscriptionPurchaseV2> {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(
      packageName,
    )}/purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`;

    const res = await this.fetchWithAuth(url);
    if (!res.ok) {
      const err = await res.text();
      throw new Error(`Google Play SubscriptionV2 API failed (${res.status}): ${err}`);
    }
    return res.json();
  }

  async getSubscriptionV1(packageName: string, subscriptionId: string, token: string): Promise<GoogleSubscriptionPurchaseV1> {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(
      packageName,
    )}/purchases/subscriptions/${encodeURIComponent(subscriptionId)}/tokens/${encodeURIComponent(token)}`;

    const res = await this.fetchWithAuth(url);
    if (!res.ok) {
      const err = await res.text();
      throw new Error(`Google Play SubscriptionV1 API failed (${res.status}): ${err}`);
    }
    return res.json();
  }

  async getProduct(packageName: string, productId: string, token: string): Promise<GoogleProductPurchase> {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(
      packageName,
    )}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}`;

    const res = await this.fetchWithAuth(url);
    if (!res.ok) {
      const err = await res.text();
      throw new Error(`Google Play Product API failed (${res.status}): ${err}`);
    }
    return res.json();
  }

  async acknowledgeSubscription(packageName: string, subscriptionId: string, token: string): Promise<void> {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(
      packageName,
    )}/purchases/subscriptions/${encodeURIComponent(subscriptionId)}/tokens/${encodeURIComponent(token)}:acknowledge`;

    const res = await this.fetchWithAuth(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({}),
    });

    if (!res.ok) {
      const err = await res.text();
      throw new Error(`Google Play acknowledgeSubscription failed (${res.status}): ${err}`);
    }
  }

  async acknowledgeProduct(packageName: string, productId: string, token: string): Promise<void> {
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(
      packageName,
    )}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}:acknowledge`;

    const res = await this.fetchWithAuth(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({}),
    });

    if (!res.ok) {
      const err = await res.text();
      throw new Error(`Google Play acknowledgeProduct failed (${res.status}): ${err}`);
    }
  }
}

export interface GooglePlayVerificationResult {
  valid: boolean;
  error?: string;
  subscriptionState?: string;
  productId?: string;
  orderId?: string;
  expiresAt?: string; // ISO 8601
  environment?: "production" | "sandbox";
  autoRenewing?: boolean;
  needsAcknowledgement?: boolean;
  acknowledged?: boolean;
}

/**
 * Authoritative verification logic for Google Play purchases.
 * 1. Checks package name and product IDs against allowlists.
 * 2. Fetches authoritative subscription or product status from Google Play Developer API.
 * 3. Enforces obfuscatedExternalAccountId binding to authenticated Supabase user UUID.
 * 4. Automatically acknowledges unacknowledged valid purchases.
 * 5. Returns parsed subscription state and expiration date for durable synchronization.
 */
export async function verifyGooglePlaySubscription(
  packageName: string,
  productId: string,
  purchaseToken: string,
  authenticatedUserId: string,
  apiClient: GooglePlayApiClient,
): Promise<GooglePlayVerificationResult> {
  // 1. Verify package name
  if (!ALLOWED_GOOGLE_PACKAGE_NAMES.has(packageName)) {
    return { valid: false, error: `Unauthorized Google Play package name: ${packageName}` };
  }

  // 2. Verify product ID
  if (!VALID_GOOGLE_PRODUCT_IDS.has(productId)) {
    return { valid: false, error: `Unauthorized Google Play product ID: ${productId}` };
  }

  // 3. Query Google Play Developer API (Try V2 first, fallback to V1 if needed)
  try {
    const subV2 = await apiClient.getSubscriptionV2(packageName, purchaseToken);

    // Verify product ID in line items
    const lineItem = subV2.lineItems?.find((item) => item.productId === productId) || subV2.lineItems?.[0];
    if (!lineItem) {
      return { valid: false, error: `No line items found in Google Play subscription V2 for product ${productId}` };
    }

    if (lineItem.productId !== productId) {
      return {
        valid: false,
        error: `Google Play line item product ${lineItem.productId} does not match expected ${productId}`,
      };
    }

    // MANDATORY Account Binding Check
    const boundAccountId = subV2.externalAccountIdentifiers?.obfuscatedExternalAccountId;
    if (!boundAccountId || boundAccountId.trim() === "") {
      return {
        valid: false,
        error: "Google Play subscription lacks mandatory obfuscatedExternalAccountId binding.",
      };
    }

    if (!authenticatedUserId || boundAccountId.toLowerCase() !== authenticatedUserId.toLowerCase()) {
      return {
        valid: false,
        error: "Google Play subscription is bound to a different application account.",
      };
    }

    // Check subscription status
    const state = subV2.subscriptionState;
    const isStateValid =
      state === "SUBSCRIPTION_STATE_ACTIVE" ||
      state === "SUBSCRIPTION_STATE_IN_GRACE_PERIOD";

    if (!isStateValid) {
      return {
        valid: false,
        error: `Google Play subscription is not active (state: ${state})`,
        subscriptionState: state,
      };
    }

    // Expiry check
    const expiresAt = lineItem.expiryTime;
    const expiryMs = new Date(expiresAt).getTime();
    if (isNaN(expiryMs) || expiryMs <= Date.now()) {
      return {
        valid: false,
        error: `Google Play subscription expired at ${expiresAt}`,
        subscriptionState: "SUBSCRIPTION_STATE_EXPIRED",
      };
    }

    // Auto-acknowledgement if unacknowledged
    let acknowledged = subV2.acknowledgementState === "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED";
    if (!acknowledged) {
      try {
        await apiClient.acknowledgeSubscription(packageName, productId, purchaseToken);
        acknowledged = true;
      } catch (ackErr) {
        console.warn(`[GooglePlay] Failed to acknowledge subscription: ${ackErr}`);
      }
    }
    if (!acknowledged) {
      return {
        valid: false,
        error: "Google Play purchase could not be acknowledged. Retry verification before granting membership.",
        subscriptionState: state,
      };
    }

    return {
      valid: true,
      subscriptionState: state,
      productId: lineItem.productId,
      orderId: subV2.latestOrderId,
      expiresAt,
      environment: subV2.testPurchase ? "sandbox" : "production",
      autoRenewing: lineItem.autoRenewingPlan?.autoRenewEnabled ?? true,
      acknowledged,
    };
  } catch (v2Error: any) {
    // If V2 is not supported or returns 404, fallback to V1 subscriptions endpoint
    try {
      const subV1 = await apiClient.getSubscriptionV1(packageName, productId, purchaseToken);

      // Pending or deferred V1 purchases must never unlock membership.
      if (subV1.paymentState === 0 || subV1.paymentState === 3) {
        return {
          valid: false,
          error: "Google Play subscription payment is pending or deferred.",
          subscriptionState: "SUBSCRIPTION_STATE_PENDING",
        };
      }

      // Account binding check
      const boundAccountId = subV1.obfuscatedExternalAccountId;
      if (!boundAccountId || boundAccountId.trim() === "") {
        return {
          valid: false,
          error: "Google Play subscription (V1) lacks mandatory obfuscatedExternalAccountId binding.",
        };
      }

      if (!authenticatedUserId || boundAccountId.toLowerCase() !== authenticatedUserId.toLowerCase()) {
        return {
          valid: false,
          error: "Google Play subscription (V1) is bound to a different application account.",
        };
      }

      const expiryMs = Number(subV1.expiryTimeMillis);
      if (isNaN(expiryMs) || expiryMs <= Date.now()) {
        return {
          valid: false,
          error: `Google Play subscription (V1) has expired`,
          subscriptionState: "SUBSCRIPTION_STATE_EXPIRED",
        };
      }

      // Auto-acknowledgement
      let acknowledged = subV1.acknowledgementState === 1;
      if (!acknowledged) {
        try {
          await apiClient.acknowledgeSubscription(packageName, productId, purchaseToken);
          acknowledged = true;
        } catch (ackErr) {
          console.warn(`[GooglePlay V1] Failed to acknowledge subscription: ${ackErr}`);
        }
      }
      if (!acknowledged) {
        return {
          valid: false,
          error: "Google Play purchase could not be acknowledged. Retry verification before granting membership.",
          subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
        };
      }

      return {
        valid: true,
        subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
        productId,
        orderId: subV1.orderId,
        expiresAt: new Date(expiryMs).toISOString(),
        environment: subV1.purchaseType === 0 ? "sandbox" : "production",
        autoRenewing: subV1.autoRenewing ?? true,
        acknowledged,
      };
    } catch (v1Error: any) {
      return {
        valid: false,
        error: `Google Play verification failed: ${v2Error?.message || v2Error}; V1 fallback: ${v1Error?.message || v1Error}`,
      };
    }
  }
}

export interface GooglePubSubPushMessage {
  notification: GoogleRtdnNotification;
  messageId?: string;
  publishTime?: string;
  subscription?: string;
}

/**
 * Parses a Google Cloud Pub/Sub RTDN (Real-Time Developer Notification) push payload.
 */
export function parseGoogleRtdnMessage(body: any): GoogleRtdnNotification & { messageId?: string; publishTime?: string; subscription?: string } {
  if (!body || typeof body !== "object") {
    throw new Error("Invalid Cloud Pub/Sub body");
  }

  const message = body.message;
  if (!message || !message.data) {
    throw new Error("Pub/Sub body missing message.data field");
  }

  let decodedJsonStr: string;
  try {
    decodedJsonStr = atob(message.data);
  } catch (err) {
    throw new Error(`Failed to base64 decode Pub/Sub data: ${err}`);
  }

  const notification: GoogleRtdnNotification = JSON.parse(decodedJsonStr);
  if (!notification || !notification.packageName) {
    throw new Error("Parsed RTDN notification missing packageName");
  }

  // Attach Pub/Sub message metadata for idempotency and auditing
  return Object.assign(notification, {
    messageId: typeof message.messageId === "string" ? message.messageId : undefined,
    publishTime: typeof message.publishTime === "string" ? message.publishTime : undefined,
    subscription: typeof body.subscription === "string" ? body.subscription : undefined,
  });
}

// ============================================================================
// Google Cloud Pub/Sub OIDC Bearer Token Verification
// ============================================================================

export interface GoogleJwksClient {
  getSigningKey(kid: string): Promise<JsonWebKey | null>;
}

export class DefaultGoogleJwksClient implements GoogleJwksClient {
  private jwksUrl: string;
  private cachedKeys: Map<string, JsonWebKey> = new Map();
  private cacheExpiresAt: number = 0;

  constructor(jwksUrl = "https://www.googleapis.com/oauth2/v3/certs") {
    this.jwksUrl = jwksUrl;
  }

  async getSigningKey(kid: string): Promise<JsonWebKey | null> {
    const now = Date.now();
    if (this.cachedKeys.size > 0 && this.cacheExpiresAt > now) {
      const cached = this.cachedKeys.get(kid);
      if (cached) return cached;
    }

    try {
      const res = await fetch(this.jwksUrl);
      if (!res.ok) {
        throw new Error(`Failed to fetch Google JWKS: HTTP ${res.status}`);
      }
      const data = await res.json();
      this.cachedKeys.clear();
      const cacheControl = res.headers.get("cache-control");
      let maxAge = 3600;
      if (cacheControl) {
        const match = cacheControl.match(/max-age=(\d+)/);
        if (match) maxAge = parseInt(match[1], 10);
      }
      this.cacheExpiresAt = now + maxAge * 1000;

      for (const k of data.keys || []) {
        if (k.kid) {
          this.cachedKeys.set(k.kid, k);
        }
      }
      return this.cachedKeys.get(kid) || null;
    } catch (err) {
      console.error("[GoogleJwksClient] Error fetching JWKS:", err);
      return null;
    }
  }

  setMockKey(kid: string, key: JsonWebKey): void {
    this.cachedKeys.set(kid, key);
    this.cacheExpiresAt = Date.now() + 3600000;
  }
}

export const defaultGoogleJwksClient = new DefaultGoogleJwksClient();

export interface VerifyGoogleOidcOptions {
  expectedAudience?: string;
  expectedEmail?: string;
  requireAudience?: boolean;
  requireEmail?: boolean;
  jwksClient?: GoogleJwksClient;
  now?: number; // seconds timestamp for testing
}

export interface GoogleOidcPayload {
  iss: string;
  aud: string;
  sub: string;
  email?: string;
  email_verified?: boolean;
  exp: number;
  iat: number;
  [key: string]: unknown;
}

/**
 * Cryptographically verifies a Google Cloud Pub/Sub push OIDC Bearer token.
 * Validates RS256 signature against Google's public JWKS certificates,
 * checks issuer (https://accounts.google.com), audience, expiration, and optional service account email.
 */
export async function verifyGooglePubSubOidcToken(
  authHeader: string | null | undefined,
  options: VerifyGoogleOidcOptions = {},
): Promise<{ valid: boolean; error?: string; payload?: GoogleOidcPayload }> {
  if (!authHeader || typeof authHeader !== "string") {
    return { valid: false, error: "Missing Authorization header in Pub/Sub push request." };
  }

  const parts = authHeader.trim().split(" ");
  if (parts.length !== 2 || parts[0].toLowerCase() !== "bearer") {
    return { valid: false, error: "Invalid Authorization header format. Expected 'Bearer <token>'." };
  }

  const token = parts[1];
  const jwtParts = token.split(".");
  if (jwtParts.length !== 3) {
    return { valid: false, error: "Malformed OIDC token: expected 3 dot-separated segments." };
  }

  const [headerB64, payloadB64, signatureB64] = jwtParts;
  let header: any;
  let payload: GoogleOidcPayload;

  try {
    header = JSON.parse(new TextDecoder().decode(base64UrlDecode(headerB64)));
    payload = JSON.parse(new TextDecoder().decode(base64UrlDecode(payloadB64)));
  } catch (err: any) {
    return { valid: false, error: `Failed to parse OIDC token JSON: ${err?.message || err}` };
  }

  if (header.alg !== "RS256") {
    return { valid: false, error: `Unsupported OIDC signing algorithm: ${header.alg}. Expected RS256.` };
  }

  if (!header.kid) {
    return { valid: false, error: "OIDC token header missing 'kid'." };
  }

  // Claim validation
  const iss = payload.iss;
  if (iss !== "https://accounts.google.com" && iss !== "accounts.google.com") {
    return { valid: false, error: `Invalid OIDC token issuer: ${iss}. Expected https://accounts.google.com.` };
  }

  const currentTime = options.now !== undefined ? options.now : Math.floor(Date.now() / 1000);
  if (!payload.exp || payload.exp < currentTime - 60) {
    return { valid: false, error: `OIDC token has expired (exp: ${payload.exp}, current: ${currentTime}).` };
  }

  const requireAudience = options.requireAudience ?? true;
  const requireEmail = options.requireEmail ?? true;

  if (requireAudience) {
    if (!options.expectedAudience || options.expectedAudience.trim() === "") {
      return { valid: false, error: "Missing mandatory expectedAudience configuration (fail-closed)." };
    }
    if (!payload.aud || payload.aud !== options.expectedAudience.trim()) {
      return {
        valid: false,
        error: `OIDC audience mismatch: expected '${options.expectedAudience.trim()}', got '${payload.aud}'.`,
      };
    }
  }

  if (requireEmail) {
    if (!options.expectedEmail || options.expectedEmail.trim() === "") {
      return { valid: false, error: "Missing mandatory expectedEmail configuration (fail-closed)." };
    }
    if (!payload.email || payload.email.toLowerCase() !== options.expectedEmail.trim().toLowerCase()) {
      return {
        valid: false,
        error: `OIDC email mismatch: expected '${options.expectedEmail.trim()}', got '${payload.email}'.`,
      };
    }
    if (payload.email_verified !== true) {
      return { valid: false, error: "OIDC email is not verified by Google (expected email_verified: true)." };
    }
  }

  // Cryptographic signature verification using Google Public Key from JWKS
  const jwksClient = options.jwksClient || defaultGoogleJwksClient;
  const jwk = await jwksClient.getSigningKey(header.kid);
  if (!jwk) {
    return { valid: false, error: `Google public key not found for kid: ${header.kid}` };
  }

  try {
    const cryptoKey = await crypto.subtle.importKey(
      "jwk",
      jwk,
      {
        name: "RSASSA-PKCS1-v1_5",
        hash: "SHA-256",
      },
      false,
      ["verify"],
    );

    const signedData = new TextEncoder().encode(`${headerB64}.${payloadB64}`);
    const signature = base64UrlDecode(signatureB64);

    const isValid = await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      cryptoKey,
      signature,
      signedData,
    );

    if (!isValid) {
      return { valid: false, error: "Cryptographic signature verification failed for Google OIDC token." };
    }

    return { valid: true, payload };
  } catch (err: any) {
    return { valid: false, error: `Cryptographic verification error: ${err?.message || err}` };
  }
}

// ============================================================================
// Authoritative Google Play Subscription State Fetcher
// ============================================================================

export interface AuthoritativeGoogleSubscription {
  valid: boolean;
  error?: string;
  subscriptionState?: string;
  mappedStatus?: "active" | "cancelled" | "expired" | "in_grace_period" | "on_hold" | "paused" | "pending" | "revoked";
  productId?: string;
  orderId?: string;
  userId?: string; // obfuscatedExternalAccountId
  periodStartsAt?: string;
  periodEndsAt?: string; // ISO 8601
  autoRenew?: boolean;
  acknowledged?: boolean;
}

/**
 * Queries Google Play Developer API to obtain authoritative subscription state.
 * Never derives subscription state from unauthenticated RTDN notification types.
 */
export async function fetchAuthoritativeGoogleSubscription(
  packageName: string,
  subscriptionId: string,
  purchaseToken: string,
  apiClient: GooglePlayApiClient,
): Promise<AuthoritativeGoogleSubscription> {
  // 1. Verify package name
  if (!ALLOWED_GOOGLE_PACKAGE_NAMES.has(packageName)) {
    return { valid: false, error: `Unauthorized Google Play package name: ${packageName}` };
  }

  // 2. Verify product ID
  if (!VALID_GOOGLE_PRODUCT_IDS.has(subscriptionId)) {
    return { valid: false, error: `Unauthorized Google Play product ID: ${subscriptionId}` };
  }

  // 3. Query Google Play Developer API (V2 first, V1 fallback)
  try {
    const subV2 = await apiClient.getSubscriptionV2(packageName, purchaseToken);
    const lineItem = subV2.lineItems?.find((item) => item.productId === subscriptionId) || subV2.lineItems?.[0];
    if (!lineItem) {
      return { valid: false, error: `No line items in Google Play subscription V2 for ${subscriptionId}` };
    }

    const state = subV2.subscriptionState;
    const expiresAt = lineItem.expiryTime;
    const expiryMs = new Date(expiresAt).getTime();
    const isExpired = isNaN(expiryMs) || expiryMs <= Date.now();

    let mappedStatus: "active" | "cancelled" | "expired" | "in_grace_period" | "on_hold" | "paused" | "pending" | "revoked";

    switch (state) {
      case "SUBSCRIPTION_STATE_ACTIVE":
        mappedStatus = isExpired ? "expired" : "active";
        break;
      case "SUBSCRIPTION_STATE_IN_GRACE_PERIOD":
        mappedStatus = isExpired ? "expired" : "in_grace_period";
        break;
      case "SUBSCRIPTION_STATE_ON_HOLD":
        mappedStatus = "on_hold";
        break;
      case "SUBSCRIPTION_STATE_PAUSED":
        mappedStatus = "paused";
        break;
      case "SUBSCRIPTION_STATE_PENDING":
        mappedStatus = "pending";
        break;
      case "SUBSCRIPTION_STATE_CANCELED":
        // User canceled auto-renew, but paid-through period may still be active
        mappedStatus = isExpired ? "expired" : "cancelled";
        break;
      case "SUBSCRIPTION_STATE_EXPIRED":
      default:
        mappedStatus = "expired";
        break;
    }

    const boundAccountId = subV2.externalAccountIdentifiers?.obfuscatedExternalAccountId;

    // Acknowledge if pending
    let acknowledged = subV2.acknowledgementState === "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED";
    if (!acknowledged) {
      try {
        await apiClient.acknowledgeSubscription(packageName, subscriptionId, purchaseToken);
        acknowledged = true;
      } catch (ackErr) {
        console.warn(`[GooglePlay] Failed to acknowledge subscription during authoritative fetch: ${ackErr}`);
      }
    }

    return {
      valid: true,
      subscriptionState: state,
      mappedStatus,
      productId: lineItem.productId,
      orderId: subV2.latestOrderId,
      userId: boundAccountId,
      periodStartsAt: subV2.startTime,
      periodEndsAt: expiresAt,
      autoRenew: lineItem.autoRenewingPlan?.autoRenewEnabled ?? false,
      acknowledged,
    };
  } catch (v2Error: any) {
    try {
      const subV1 = await apiClient.getSubscriptionV1(packageName, subscriptionId, purchaseToken);
      const expiryMs = Number(subV1.expiryTimeMillis);
      const isExpired = isNaN(expiryMs) || expiryMs <= Date.now();

      let mappedStatus: "active" | "cancelled" | "expired" | "in_grace_period" | "on_hold" | "paused" | "pending" | "revoked";
      if (isExpired) {
        mappedStatus = "expired";
      } else if (subV1.cancelReason !== undefined) {
        mappedStatus = "cancelled";
      } else {
        mappedStatus = "active";
      }

      let acknowledged = subV1.acknowledgementState === 1;
      if (!acknowledged) {
        try {
          await apiClient.acknowledgeSubscription(packageName, subscriptionId, purchaseToken);
          acknowledged = true;
        } catch (ackErr) {
          console.warn(`[GooglePlay V1] Failed to acknowledge subscription: ${ackErr}`);
        }
      }

      return {
        valid: true,
        subscriptionState: isExpired ? "SUBSCRIPTION_STATE_EXPIRED" : "SUBSCRIPTION_STATE_ACTIVE",
        mappedStatus,
        productId: subscriptionId,
        orderId: subV1.orderId,
        userId: subV1.obfuscatedExternalAccountId,
        periodStartsAt: subV1.startTimeMillis ? new Date(Number(subV1.startTimeMillis)).toISOString() : undefined,
        periodEndsAt: new Date(expiryMs).toISOString(),
        autoRenew: subV1.autoRenewing ?? false,
        acknowledged,
      };
    } catch (v1Error: any) {
      return {
        valid: false,
        error: `Failed to fetch authoritative Google Play subscription: ${v2Error?.message || v2Error}; V1 fallback: ${v1Error?.message || v1Error}`,
      };
    }
  }
}
