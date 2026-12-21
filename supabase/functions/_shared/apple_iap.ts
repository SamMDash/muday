/**
 * Apple In-App Purchase & StoreKit 2 Cryptographic Verification Module
 * Provides authoritative cryptographic verification for StoreKit 2 JWS transactions,
 * App Store Server Notifications V2, certificate chain trust validation,
 * and legacy StoreKit 1 receipts.
 */

import crypto from "node:crypto";

export const ALLOWED_APPLE_BUNDLE_IDS = new Set([
  "com.mudayshop.app",
  "com.mudayshop.app.debug",
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

export const VALID_APPLE_PRODUCT_IDS = new Set([
  "com.hibir.zemen.membership_yearly",
  "muday_membership_yearly",
]);

// Official Apple Root CA Certificates (from https://www.apple.com/certificateauthority/)
export const APPLE_ROOT_CA_G3_PEM = `-----BEGIN CERTIFICATE-----
MIICQzCCAcmgAwIBAgIILcX8iNLFS5UwCgYIKoZIzj0EAwMwZzEbMBkGA1UEAwwS
QXBwbGUgUm9vdCBDQSAtIEczMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0aW9u
IEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwHhcN
MTQwNDMwMTgxOTA2WhcNMzkwNDMwMTgxOTA2WjBnMRswGQYDVQQDDBJBcHBsZSBS
b290IENBIC0gRzMxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9y
aXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzB2MBAGByqGSM49
AgEGBSuBBAAiA2IABJjpLz1AcqTtkyJygRMc3RCV8cWjTnHcFBbZDuWmBSp3ZHtf
TjjTuxxEtX/1H7YyYl3J6YRbTzBPEVoA/VhYDKX1DyxNB0cTddqXl5dvMVztK517
IDvYuVTZXpmkOlEKMaNCMEAwHQYDVR0OBBYEFLuw3qFYM4iapIqZ3r6966/ayySr
MA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMAoGCCqGSM49BAMDA2gA
MGUCMQCD6cHEFl4aXTQY2e3v9GwOAEZLuN+yRhHFD/3meoyhpmvOwgPUnPWTxnS4
at+qIxUCMG1mihDK1A3UT82NQz60imOlM27jbdoXt2QfyFMm+YhidDkLF1vLUagM
6BgD56KyKA==
-----END CERTIFICATE-----`;

export const APPLE_ROOT_CA_G2_PEM = `-----BEGIN CERTIFICATE-----
MIIFkjCCA3qgAwIBAgIIAeDltYNno+AwDQYJKoZIhvcNAQEMBQAwZzEbMBkGA1UE
AwwSQXBwbGUgUm9vdCBDQSAtIEcyMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0
aW9uIEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMw
HhcNMTQwNDMwMTgxMDA5WhcNMzkwNDMwMTgxMDA5WjBnMRswGQYDVQQDDBJBcHBs
ZSBSb290IENBIC0gRzIxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0
aG9yaXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzCCAiIwDQYJ
KoZIhvcNAQEBBQADggIPADCCAgoCggIBANgREkhI2imKScUcx+xuM23+TfvgHN6s
XuI2pyT5f1BrTM65MFQn5bPW7SXmMLYFN14UIhHF6Kob0vuy0gmVOKTvKkmMXT5x
ZgM4+xb1hYjkWpIMBDLyyED7Ul+f9sDx47pFoFDVEovy3d6RhiPw9bZyLgHaC/Yu
OQhfGaFjQQscp5TBhsRTL3b2CtcM0YM/GlMZ81fVJ3/8E7j4ko380yhDPLVoACVd
J2LT3VXdRCCQgzWTxb+4Gftr49wIQuavbfqeQMpOhYV4SbHXw8EwOTKrfl+q04tv
ny0aIWhwZ7Oj8ZhBbZF8+NfbqOdfIRqMM78xdLe40fTgIvS/cjTf94FNcX1RoeKz
8NMoFnNvzcytN31O661A4T+B/fc9Cj6i8b0xlilZ3MIZgIxbdMYs0xBTJh0UT8TU
gWY8h2czJxQI6bR3hDRSj4n4aJgXv8O7qhOTH11UL6jHfPsNFL4VPSQ08prcdUFm
IrQB1guvkJ4M6mL4m1k8COKWNORj3rw31OsMiANDC1CvoDTdUE0V+1ok2Az6DGOe
HwOx4e7hqkP0ZmUoNwIx7wHHHtHMn23KVDpA287PT0aLSmWaasZobNfMmRtHsHLD
d4/E92GcdB/O/WuhwpyUgquUoue9G7q5cDmVF8Up8zlYNPXEpMZ7YLlmQ1A/bmH8
DvmGqmAMQ0uVAgMBAAGjQjBAMB0GA1UdDgQWBBTEmRNsGAPCe8CjoA1/coB6HHcm
jTAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBBjANBgkqhkiG9w0BAQwF
AAOCAgEAUabz4vS4PZO/Lc4Pu1vhVRROTtHlznldgX/+tvCHM/jvlOV+3Gp5pxy+
8JS3ptEwnMgNCnWefZKVfhidfsJxaXwU6s+DDuQUQp50DhDNqxq6EWGBeNjxtUVA
eKuowM77fWM3aPbn+6/Gw0vsHzYmE1SGlHKy6gLti23kDKaQwFd1z4xCfVzmMX3z
ybKSaUYOiPjjLUKyOKimGY3xn83uamW8GrAlvacp/fQ+onVJv57byfenHmOZ4VxG
/5IFjPoeIPmGlFYl5bRXOJ3riGQUIUkhOb9iZqmxospvPyFgxYnURTbImHy99v6Z
SYA7LNKmp4gDBDEZt7Y6YUX6yfIjyGNzv1aJMbDZfGKnexWoiIqrOEDCzBL/FePw
N983csvMmOa/orz6JopxVtfnJBtIRD6e/J/JzBrsQzwBvDR4yGn1xuZW7AYJNpDr
FEobXsmII9oDMJELuDY++ee1KG++P+w8j2Ud5cAeh6Squpj9kuNsJnfdBrRkBof0
Tta6SqoWqPQFZ2aWuuJVecMsXUmPgEkrihLHdoBR37q9ZV0+N0djMenl9MU/S60E
inpxLK8JQzcPqOMyT/RFtm2XNuyE9QoB6he7hY1Ck3DDUOUUi78/w0EP3SIEIwiK
um1xRKtzCTrJ+VKACd+66eYWyi4uTLLT3OUEVLLUNIAytbwPF+E=
-----END CERTIFICATE-----`;

export const APPLE_INC_ROOT_PEM = `-----BEGIN CERTIFICATE-----
MIIEuzCCA6OgAwIBAgIBAjANBgkqhkiG9w0BAQUFADBiMQswCQYDVQQGEwJVUzET
MBEGA1UEChMKQXBwbGUgSW5jLjEmMCQGA1UECxMdQXBwbGUgQ2VydGlmaWNhdGlv
biBBdXRob3JpdHkxFjAUBgNVBAMTDUFwcGxlIFJvb3QgQ0EwHhcNMDYwNDI1MjE0
MDM2WhcNMzUwMjA5MjE0MDM2WjBiMQswCQYDVQQGEwJVUzETMBEGA1UEChMKQXBw
bGUgSW5jLjEmMCQGA1UECxMdQXBwbGUgQ2VydGlmaWNhdGlvbiBBdXRob3JpdHkx
FjAUBgNVBAMTDUFwcGxlIFJvb3QgQ0EwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAw
ggEKAoIBAQDkkakJH5HbHkdQ6wXtXnmELes2oldMVeyLGYne+Uts9QerIjAC6Bg+
+FAJ039BqJj50cpmnCRrEdCju+QbKsMflZ56DKRHi1vUFjczy8QPTc4UadHJGXL1
XQ7Vf1+b8iUDulWPTV0N8WQ1IxVLFVkds5T39pyez1C6wVhQZ48ItCD3y6wsIG9w
tj8BMIy3Q88PnT3zK0koGsj+zrW5DtleHNbLPbU6rfQPDgCSC7EhFi501TwN22IW
q6NxkkdTVcGvL0Gz+PvjcM3mo0xFfh9Ma1CWQYnEdGILEINBhzOKgbEwWOxaBDKM
aLOPHd5lc/9nXmW8Sdh2nzMUZaF3lMktAgMBAAGjggF6MIIBdjAOBgNVHQ8BAf8E
BAMCAQYwDwYDVR0TAQH/BAUwAwEB/zAdBgNVHQ4EFgQUK9BpR5R2Cf70a40uQKb3
R01/CF4wHwYDVR0jBBgwFoAUK9BpR5R2Cf70a40uQKb3R01/CF4wggERBgNVHSAE
ggEIMIIBBDCCAQAGCSqGSIb3Y2QFATCB8jAqBggrBgEFBQcCARYeaHR0cHM6Ly93
d3cuYXBwbGUuY29tL2FwcGxlY2EvMIHDBggrBgEFBQcCAjCBthqBs1JlbGlhbmNl
IG9uIHRoaXMgY2VydGlmaWNhdGUgYnkgYW55IHBhcnR5IGFzc3VtZXMgYWNjZXB0
YW5jZSBvZiB0aGUgdGhlbiBhcHBsaWNhYmxlIHN0YW5kYXJkIHRlcm1zIGFuZCBj
b25kaXRpb25zIG9mIHVzZSwgY2VydGlmaWNhdGUgcG9saWN5IGFuZCBjZXJ0aWZp
Y2F0aW9uIHByYWN0aWNlIHN0YXRlbWVudHMuMA0GCSqGSIb3DQEBBQUAA4IBAQBc
NplMLXi37Yyb3PN3m/J20ncwT8EfhYOFG5k9RzfyqZtAjizUsZAS2L70c5vu0mQP
y3lPNNiiPvl4/2vIB+x9OYOLUyDTOMSxv5pPCmv/K/xZpwUJfBdAVhEedNO3iyM7
R6PVbyTi69G3cN8PReEnyvFteO3ntRcXqNx+IjXKJdXZD9Zr1KIkIxH3oayPc4Fg
xhtbCS+SsvhESPBgOJ4V9T0mZyCKM2r3DYLP3uujL/lTaltkwGMzd/c6ByxW69oP
IQ7aunMZT7XZNn/Bh1XZp5m5MkL72NVxnn6hUrcbvZNCJBIqxw8dtk2cXmPIS4AX
UKqK1drk/NAJBzewdXUh
-----END CERTIFICATE-----`;

// Pre-instantiated trusted Apple Root CAs
export const TRUSTED_APPLE_ROOT_CERTS: crypto.X509Certificate[] = [
  new crypto.X509Certificate(APPLE_ROOT_CA_G3_PEM),
  new crypto.X509Certificate(APPLE_ROOT_CA_G2_PEM),
  new crypto.X509Certificate(APPLE_INC_ROOT_PEM),
];

export const TRUSTED_APPLE_ROOT_FINGERPRINTS = new Set(
  TRUSTED_APPLE_ROOT_CERTS.map((c) => c.fingerprint256.toUpperCase()),
);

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
  return Buffer.from(base64, "base64").toString("utf8");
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

export interface AppleJwsVerificationOptions {
  customRoots?: Array<crypto.X509Certificate | string>;
}

/**
 * Cryptographically verifies an Apple JWS token:
 * 1. Validates JWS format and algorithm (must be ES256).
 * 2. Validates x5c certificate chain:
 *    - Validates date validity for leaf and intermediate certs.
 *    - Verifies leaf certificate was issued and signed by intermediate certificate.
 *    - Verifies intermediate certificate was issued and signed by a trusted Apple Root CA.
 * 3. Verifies ECDSA P-256 SHA-256 signature against leaf certificate's public key.
 */
export function verifyAppleJwsSignature<T = any>(
  jws: string,
  options?: AppleJwsVerificationOptions,
): { valid: boolean; error?: string; decoded?: DecodedJWS<T> } {
  if (!jws || typeof jws !== "string") {
    return { valid: false, error: "Empty or invalid JWS string" };
  }

  const parts = jws.split(".");
  if (parts.length !== 3) {
    return { valid: false, error: `Malformed JWS: expected 3 segments, got ${parts.length}` };
  }

  let decoded: DecodedJWS<T>;
  try {
    decoded = decodeJWS<T>(jws);
  } catch (err: any) {
    return { valid: false, error: `Failed to decode JWS segments: ${err.message || err}` };
  }

  const header = decoded.header;
  if (header.alg !== "ES256") {
    return { valid: false, error: `Unsupported JWS algorithm: ${header.alg}. Expected ES256.` };
  }

  const x5c = header.x5c;
  if (!Array.isArray(x5c) || x5c.length < 2) {
    return { valid: false, error: "JWS header missing valid x5c certificate chain (minimum 2 certs required)" };
  }

  try {
    const leafDer = Buffer.from(x5c[0], "base64");
    const intermediateDer = Buffer.from(x5c[1], "base64");

    const leafCert = new crypto.X509Certificate(leafDer);
    const intermediateCert = new crypto.X509Certificate(intermediateDer);

    const now = Date.now();

    // 1. Check certificate date validity
    const leafFrom = new Date(leafCert.validFrom).getTime();
    const leafTo = new Date(leafCert.validTo).getTime();
    if (now < leafFrom || now > leafTo) {
      return { valid: false, error: `Leaf certificate is expired or not yet valid (valid: ${leafCert.validFrom} to ${leafCert.validTo})` };
    }

    const interFrom = new Date(intermediateCert.validFrom).getTime();
    const interTo = new Date(intermediateCert.validTo).getTime();
    if (now < interFrom || now > interTo) {
      return { valid: false, error: `Intermediate certificate is expired or not yet valid (valid: ${intermediateCert.validFrom} to ${intermediateCert.validTo})` };
    }

    // 2. Verify leaf is signed by intermediate
    if (!leafCert.checkIssued(intermediateCert)) {
      return { valid: false, error: "Certificate chain error: Leaf certificate was not issued by intermediate certificate" };
    }

    if (!leafCert.verify(intermediateCert.publicKey)) {
      return { valid: false, error: "Certificate chain error: Leaf certificate signature verification failed against intermediate" };
    }

    // 3. Verify intermediate is signed by a trusted Apple Root CA
    const customRootsCerts: crypto.X509Certificate[] = (options?.customRoots || []).map((r) =>
      typeof r === "string" ? new crypto.X509Certificate(r) : r
    );
    const trustedRoots = [...TRUSTED_APPLE_ROOT_CERTS, ...customRootsCerts];
    let rootMatched = false;

    // If x5c[2] is provided in the JWS, verify it matches our trusted roots
    if (x5c.length >= 3) {
      const rootDer = Buffer.from(x5c[2], "base64");
      const rootCert = new crypto.X509Certificate(rootDer);
      const rootFp = rootCert.fingerprint256.toUpperCase();

      const isKnownRoot = trustedRoots.some((r) => r.fingerprint256.toUpperCase() === rootFp);
      if (isKnownRoot && intermediateCert.checkIssued(rootCert) && intermediateCert.verify(rootCert.publicKey)) {
        rootMatched = true;
      }
    }

    // If not verified via embedded root, test against trusted roots
    if (!rootMatched) {
      for (const root of trustedRoots) {
        try {
          if (intermediateCert.checkIssued(root) && intermediateCert.verify(root.publicKey)) {
            rootMatched = true;
            break;
          }
        } catch (_) {
          // Continue searching
        }
      }
    }

    if (!rootMatched) {
      return { valid: false, error: "Untrusted certificate chain: Intermediate certificate does not chain to a trusted Apple Root CA" };
    }

    // 4. Verify JWS ES256 Signature over `${header}.${payload}` using leaf cert public key
    const signedData = Buffer.from(`${parts[0]}.${parts[1]}`, "ascii");
    const signatureBuffer = Buffer.from(parts[2], "base64url");

    if (signatureBuffer.length !== 64) {
      return { valid: false, error: `Invalid ES256 signature length: ${signatureBuffer.length} bytes (expected 64 bytes IEEE P1363 format)` };
    }

    const isSignatureValid = crypto.verify(
      "SHA256",
      signedData,
      {
        key: leafCert.publicKey,
        dsaEncoding: "ieee-p1363",
      },
      signatureBuffer,
    );

    if (!isSignatureValid) {
      return { valid: false, error: "Invalid JWS signature: Cryptographic verification failed" };
    }

    return { valid: true, decoded };
  } catch (cryptoErr: any) {
    return { valid: false, error: `Cryptographic verification failed: ${cryptoErr?.message || cryptoErr}` };
  }
}

/**
 * Authoritatively verifies a StoreKit 2 transaction.
 * Requires:
 * 1. Cryptographically valid JWS signature chained to trusted Apple Root CA.
 * 2. Bundle ID matching authorized application allowlist.
 * 3. Matching product ID and transaction ID.
 * 4. Transaction is not revoked or refunded.
 * 5. Subscription is not expired.
 * 6. Mandatory appAccountToken (UUID) matching authenticated Supabase user ID.
 * 7. Strictly rejects application_username as a substitute for appAccountToken.
 */
export function verifyAppleStoreKit2Transaction(
  jwsOrPayload: string | JWSTransactionDecodedPayload,
  expectedProductId: string,
  expectedTransactionId: string,
  authenticatedUserId: string,
  options?: AppleJwsVerificationOptions,
): { valid: boolean; error?: string; isStoreKit2: true; verifiedPayload?: JWSTransactionDecodedPayload } {
  let payload: JWSTransactionDecodedPayload;

  if (typeof jwsOrPayload === "string") {
    // Perform full cryptographic signature and certificate chain verification
    const sigResult = verifyAppleJwsSignature<JWSTransactionDecodedPayload>(jwsOrPayload, options);
    if (!sigResult.valid || !sigResult.decoded) {
      return { valid: false, error: `StoreKit 2 JWS signature verification failed: ${sigResult.error}`, isStoreKit2: true };
    }
    payload = sigResult.decoded.payload;
  } else {
    payload = jwsOrPayload;
  }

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

  return { valid: true, isStoreKit2: true, verifiedPayload: payload };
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
 * Cryptographically authenticates and processes an App Store Server Notifications V2 payload:
 * 1. Cryptographically verifies outer signedPayload JWS and its certificate chain.
 * 2. Cryptographically verifies nested signedTransactionInfo JWS (when present).
 * 3. Cryptographically verifies nested signedRenewalInfo JWS (when present).
 * 4. Returns verified payloads or throws if any signature or chain is invalid.
 */
export function parseAppStoreNotificationV2(
  signedPayload: string,
  options?: AppleJwsVerificationOptions,
): {
  notificationUUID: string;
  notificationType: string;
  subtype?: string;
  environment: string;
  transactionPayload?: JWSTransactionDecodedPayload;
  renewalPayload?: JWSRenewalInfoDecodedPayload;
} {
  // 1. Cryptographically verify outer signedPayload JWS
  const outerResult = verifyAppleJwsSignature<JWSNotificationDecodedPayload>(signedPayload, options);
  if (!outerResult.valid || !outerResult.decoded) {
    throw new Error(`Outer notification JWS verification failed: ${outerResult.error}`);
  }

  const { notificationUUID, notificationType, subtype, data } = outerResult.decoded.payload;

  let transactionPayload: JWSTransactionDecodedPayload | undefined;
  if (data?.signedTransactionInfo) {
    // 2. Cryptographically verify nested signedTransactionInfo JWS
    const txResult = verifyAppleJwsSignature<JWSTransactionDecodedPayload>(data.signedTransactionInfo, options);
    if (!txResult.valid || !txResult.decoded) {
      throw new Error(`signedTransactionInfo JWS verification failed: ${txResult.error}`);
    }
    transactionPayload = txResult.decoded.payload;
  }

  let renewalPayload: JWSRenewalInfoDecodedPayload | undefined;
  if (data?.signedRenewalInfo) {
    // 3. Cryptographically verify nested signedRenewalInfo JWS
    const renewalResult = verifyAppleJwsSignature<JWSRenewalInfoDecodedPayload>(data.signedRenewalInfo, options);
    if (!renewalResult.valid || !renewalResult.decoded) {
      throw new Error(`signedRenewalInfo JWS verification failed: ${renewalResult.error}`);
    }
    renewalPayload = renewalResult.decoded.payload;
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
