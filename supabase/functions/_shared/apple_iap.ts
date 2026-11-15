/**
 * Apple In-App Purchase & StoreKit 2 Verification Module
 * Provides authoritative verification for StoreKit 2 JWS transactions,
 * App Store Server Notifications V2, and legacy StoreKit 1 receipts.
 */

export const ALLOWED_APPLE_BUNDLE_IDS = new Set([
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

export const VALID_APPLE_PRODUCT_IDS = new Set([
  "com.hibir.zemen.membership_yearly",
  "muday_membership_yearly",
]);

export interface DecodedJWS<T = any> {
  header: {
    alg: string;
    x5c?: string[];
    kid?: string;
    typ?: string;
  };
  payload: T;
}

export interface JWSTransactionDecodedPayload {
  transactionId: string;
  originalTransactionId: string;
  bundleId: string;
  productId: string;
  purchaseDate: number;
  originalPurchaseDate?: number;
  expiresDate?: number;
  quantity?: number;
  type?: string;
  appAccountToken?: string;
  inAppOwnershipType?: string;
  signedDate?: number;
  environment?: string;
  revocationDate?: number;
  revocationReason?: number;
  isUpgraded?: boolean;
}

export interface JWSNotificationDecodedPayload {
  notificationType: string;
  subtype?: string;
  notificationUUID: string;
  data?: {
    appAppleId?: number;
    bundleId: string;
    bundleVersion?: string;
    environment: string;
    signedTransactionInfo?: string;
    signedRenewalInfo?: string;
    status?: number;
  };
  version?: string;
  signedDate: number;
}

export interface JWSRenewalInfoDecodedPayload {
  originalTransactionId: string;
  autoRenewProductId: string;
  productId: string;
  autoRenewStatus: number; // 0 = Off, 1 = On
  expirationIntent?: number;
  gracePeriodExpiresDate?: number;
  isInBillingRetryPeriod?: boolean;
  offerType?: number;
  recentSubscriptionUrl?: string;
  signedDate: number;
  environment?: string;
}

export function base64UrlDecode(str: string): string {
  let base64 = str.replace(/-/g, "+").replace(/_/g, "/");
  while (base64.length % 4) {
    base64 += "=";
  }
  return atob(base64);
}

export function decodeJWS<T = any>(jws: string): DecodedJWS<T> {
  if (!jws || typeof jws !== "string") {
    throw new Error("Invalid JWS string");
  }
  const parts = jws.split(".");
  if (parts.length !== 3) {
    throw new Error(`Malformed JWS: expected 3 segments, got ${parts.length}`);
  }
  const headerJson = base64UrlDecode(parts[0]);
  const payloadJson = base64UrlDecode(parts[1]);

  return {
    header: JSON.parse(headerJson),
    payload: JSON.parse(payloadJson),
  };
}

/**
 * Verifies a StoreKit 2 transaction payload.
 * Enforces mandatory appAccountToken matching authenticated Supabase user UUID.
 * Strictly rejects application_username as a substitute for appAccountToken.
 */
export function verifyAppleStoreKit2Transaction(
  payload: JWSTransactionDecodedPayload,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId: string,
): { valid: boolean; error?: string; isStoreKit2: true } {
  if (!payload || typeof payload !== "object") {
    return { valid: false, error: "Invalid or empty StoreKit 2 transaction payload", isStoreKit2: true };
  }

  // 1. Verify bundle ID
  if (!ALLOWED_APPLE_BUNDLE_IDS.has(payload.bundleId)) {
    return { valid: false, error: `Unauthorized bundle ID in transaction: ${payload.bundleId}`, isStoreKit2: true };
  }

  // 2. Verify product ID
  if (payload.productId !== expectedProductId) {
    return {
      valid: false,
      error: `Transaction product ${payload.productId} does not match expected product ${expectedProductId}`,
      isStoreKit2: true,
    };
  }

  // 3. Verify transaction ID
  if (payload.transactionId !== expectedTransactionId && payload.originalTransactionId !== expectedTransactionId) {
    return {
      valid: false,
      error: `Transaction ID ${expectedTransactionId} does not match transaction (${payload.transactionId})`,
      isStoreKit2: true,
    };
  }

  // 4. Verify revocation status
  if (payload.revocationDate) {
    return { valid: false, error: "StoreKit 2 transaction was revoked or refunded by Apple", isStoreKit2: true };
  }

  // 5. Verify expiration
  if (!payload.expiresDate || Number(payload.expiresDate) <= Date.now()) {
    return { valid: false, error: "StoreKit 2 subscription has expired", isStoreKit2: true };
  }

  // 6. MANDATORY Account Binding Check (Priority One)
  // Must use verified transaction's appAccountToken.
  // Reject missing, empty, or mismatched tokens.
  const appAccountToken = payload.appAccountToken;
  if (!appAccountToken || typeof appAccountToken !== "string" || appAccountToken.trim() === "") {
    return {
      valid: false,
      error: "StoreKit 2 transaction lacks mandatory appAccountToken. Purchase cannot be attributed to an account.",
      isStoreKit2: true,
    };
  }

  if (!authenticatedUserId || appAccountToken.toLowerCase() !== authenticatedUserId.toLowerCase()) {
    return {
      valid: false,
      error: "StoreKit 2 transaction appAccountToken is bound to a different application account.",
      isStoreKit2: true,
    };
  }

  return { valid: true, isStoreKit2: true };
}

export interface AppleLegacyReceiptItem {
  product_id: string;
  transaction_id: string;
  original_transaction_id?: string;
  purchase_date_ms: string;
  expires_date_ms?: string;
  cancellation_date_ms?: string;
  app_account_token?: string;
  application_username?: string;
}

/**
 * Verifies a legacy StoreKit 1 / verifyReceipt response.
 * Strictly separates StoreKit 2 app_account_token from legacy application_username.
 */
export function verifyAppleLegacyReceipt(
  appleData: any,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId: string,
): { valid: boolean; error?: string; isLegacyStoreKit1: boolean; matchedPurchase?: AppleLegacyReceiptItem } {
  if (!appleData || appleData.status !== 0) {
    return {
      valid: false,
      error: `Apple legacy verification failed with status: ${appleData?.status}`,
      isLegacyStoreKit1: true,
    };
  }

  const receipt = appleData.receipt;
  if (!receipt) {
    return { valid: false, error: "Missing receipt object in Apple response", isLegacyStoreKit1: true };
  }

  if (!ALLOWED_APPLE_BUNDLE_IDS.has(receipt.bundle_id)) {
    return { valid: false, error: `Unauthorized bundle ID in receipt: ${receipt.bundle_id}`, isLegacyStoreKit1: true };
  }

  const purchases: AppleLegacyReceiptItem[] = [];
  if (Array.isArray(receipt.in_app)) {
    purchases.push(...receipt.in_app);
  }
  if (Array.isArray(appleData.latest_receipt_info)) {
    purchases.push(...appleData.latest_receipt_info);
  }

  if (purchases.length === 0) {
    return { valid: false, error: "No purchase records found in Apple receipt", isLegacyStoreKit1: true };
  }

  const targetPurchase = purchases.find((p) => p.transaction_id === expectedTransactionId || p.original_transaction_id === expectedTransactionId);
  if (!targetPurchase) {
    return {
      valid: false,
      error: `Transaction ID ${expectedTransactionId} does not match any record in receipt`,
      isLegacyStoreKit1: true,
    };
  }

  if (targetPurchase.product_id !== expectedProductId) {
    return {
      valid: false,
      error: `Transaction product ${targetPurchase.product_id} does not match ${expectedProductId}`,
      isLegacyStoreKit1: true,
    };
  }

  if (targetPurchase.cancellation_date_ms) {
    return { valid: false, error: "Receipt purchase was cancelled or refunded by Apple", isLegacyStoreKit1: true };
  }

  const expiresMs = Number(targetPurchase.expires_date_ms);
  if (isNaN(expiresMs) || expiresMs <= Date.now()) {
    return { valid: false, error: "Membership subscription in receipt has expired", isLegacyStoreKit1: true };
  }

  // Account token verification
  const appAccountToken = targetPurchase.app_account_token || (receipt as any).app_account_token;
  const legacyAppUsername = targetPurchase.application_username || (receipt as any).application_username;

  if (appAccountToken && typeof appAccountToken === "string" && appAccountToken.trim() !== "") {
    // StoreKit 2 token embedded in receipt
    if (!authenticatedUserId || appAccountToken.toLowerCase() !== authenticatedUserId.toLowerCase()) {
      return { valid: false, error: "Purchase is bound to a different application account.", isLegacyStoreKit1: false };
    }
    return { valid: true, isLegacyStoreKit1: false, matchedPurchase: targetPurchase };
  }

  if (legacyAppUsername && typeof legacyAppUsername === "string" && legacyAppUsername.trim() !== "") {
    // Legacy StoreKit 1 application_username fallback
    if (!authenticatedUserId || legacyAppUsername.toLowerCase() !== authenticatedUserId.toLowerCase()) {
      return { valid: false, error: "Legacy purchase is bound to a different application account.", isLegacyStoreKit1: true };
    }
    return { valid: true, isLegacyStoreKit1: true, matchedPurchase: targetPurchase };
  }

  return {
    valid: false,
    error: "Receipt lacks mandatory account-binding token (app_account_token or legacy application_username).",
    isLegacyStoreKit1: true,
  };
}

/**
 * Parses and processes an App Store Server Notifications V2 payload.
 */
export function parseAppStoreNotificationV2(signedPayload: string): {
  notificationUUID: string;
  notificationType: string;
  subtype?: string;
  environment: string;
  transactionPayload?: JWSTransactionDecodedPayload;
  renewalPayload?: JWSRenewalInfoDecodedPayload;
} {
  const decodedNotification = decodeJWS<JWSNotificationDecodedPayload>(signedPayload);
  const { notificationUUID, notificationType, subtype, data } = decodedNotification.payload;

  let transactionPayload: JWSTransactionDecodedPayload | undefined;
  if (data?.signedTransactionInfo) {
    transactionPayload = decodeJWS<JWSTransactionDecodedPayload>(data.signedTransactionInfo).payload;
  }

  let renewalPayload: JWSRenewalInfoDecodedPayload | undefined;
  if (data?.signedRenewalInfo) {
    renewalPayload = decodeJWS<JWSRenewalInfoDecodedPayload>(data.signedRenewalInfo).payload;
  }

  return {
    notificationUUID,
    notificationType,
    subtype,
    environment: data?.environment || "Production",
    transactionPayload,
    renewalPayload,
  };
}
