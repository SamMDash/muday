/**
 * Edge Functions Security & Verification Test Suite
 * Directly exercises production modules:
 *   - supabase/functions/_shared/apple_iap.ts
 *   - supabase/functions/_shared/google_play.ts
 * Plus Stripe payment security, webhook error handling, and durable reconciliation.
 */

import assert from "node:assert";
import crypto from "node:crypto";
import fs from "node:fs";
import { execSync } from "node:child_process";

import {
  ALLOWED_APPLE_BUNDLE_IDS,
  VALID_APPLE_PRODUCT_IDS,
  decodeJWS,
  verifyAppleJwsSignature,
  verifyAppleStoreKit2Transaction,
  verifyAppleLegacyReceipt,
  parseAppStoreNotificationV2,
} from "../../supabase/functions/_shared/apple_iap.ts";

import {
  ALLOWED_GOOGLE_PACKAGE_NAMES,
  VALID_GOOGLE_PRODUCT_IDS,
  verifyGooglePlaySubscription,
  fetchAuthoritativeGoogleSubscription,
  verifyGooglePubSubOidcToken,
  DefaultGoogleJwksClient,
  parseGoogleRtdnMessage,
  pemToBinary,
  createGoogleServiceAccountJwt,
} from "../../supabase/functions/_shared/google_play.ts";

console.log("================================================================================");
console.log("RUNNING EDGE FUNCTION PRODUCTION MODULE TESTS");
console.log("================================================================================");

let testsPassed = 0;
let testsFailed = 0;

async function test(name, fn) {
  try {
    await fn();
    console.log(`[PASS] ${name}`);
    testsPassed++;
  } catch (err) {
    console.error(`[FAIL] ${name}`);
    console.error(`       Error: ${err.message}`);
    testsFailed++;
  }
}

// Helper: base64Url encode for mock JWS creation
function b64Url(obj) {
  const json = typeof obj === "string" ? obj : JSON.stringify(obj);
  return Buffer.from(json).toString("base64url");
}

function pemToB64(pem) {
  return pem.replace(/-----BEGIN[ A-Z0-9_-]+-----/g, "").replace(/-----END[ A-Z0-9_-]+-----/g, "").replace(/\s+/g, "");
}

function getTestPki() {
  const pkiDir = "/tmp/zemen_test_pki";
  if (!fs.existsSync(`${pkiDir}/root.crt`)) {
    fs.mkdirSync(pkiDir, { recursive: true });
    execSync(`
      cd ${pkiDir}
      # Root CA
      openssl ecparam -name prime256v1 -genkey -noout -out root.key
      openssl req -new -x509 -key root.key -out root.crt -days 3650 -subj "/C=US/O=Test Apple/CN=Test Apple Root CA - G3" -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign"

      # Intermediate CA
      openssl ecparam -name prime256v1 -genkey -noout -out inter.key
      openssl req -new -key inter.key -out inter.csr -subj "/C=US/O=Test Apple/CN=Test Apple Worldwide Developer Relations CA"
      openssl x509 -req -in inter.csr -CA root.crt -CAkey root.key -CAcreateserial -out inter.crt -days 1825 -copy_extensions copy -extfile <(echo -e "basicConstraints=critical,CA:TRUE\\nkeyUsage=critical,keyCertSign,cRLSign")

      # Leaf Certificate
      openssl ecparam -name prime256v1 -genkey -noout -out leaf.key
      openssl req -new -key leaf.key -out leaf.csr -subj "/C=US/O=Test Apple/CN=Test StoreKit 2 Leaf"
      openssl x509 -req -in leaf.csr -CA inter.crt -CAkey inter.key -CAcreateserial -out leaf.crt -days 365 -extfile <(echo -e "basicConstraints=critical,CA:FALSE\\nkeyUsage=critical,digitalSignature")

      # Expired Leaf
      openssl ecparam -name prime256v1 -genkey -noout -out expired_leaf.key
      openssl req -new -key expired_leaf.key -out expired_leaf.csr -subj "/C=US/O=Test Apple/CN=Test Expired Leaf"
      openssl x509 -req -in expired_leaf.csr -CA inter.crt -CAkey inter.key -CAcreateserial -out expired_leaf.crt -days 1 -extfile <(echo -e "basicConstraints=critical,CA:FALSE\\nkeyUsage=critical,digitalSignature")

      # Untrusted Root & Leaf
      openssl ecparam -name prime256v1 -genkey -noout -out untrusted_root.key
      openssl req -new -x509 -key untrusted_root.key -out untrusted_root.crt -days 3650 -subj "/C=US/O=Evil Corp/CN=Evil Root CA" -addext "basicConstraints=critical,CA:TRUE"

      openssl ecparam -name prime256v1 -genkey -noout -out untrusted_inter.key
      openssl req -new -key untrusted_inter.key -out untrusted_inter.csr -subj "/C=US/O=Evil Corp/CN=Evil Intermediate CA"
      openssl x509 -req -in untrusted_inter.csr -CA untrusted_root.crt -CAkey untrusted_root.key -CAcreateserial -out untrusted_inter.crt -days 1825 -extfile <(echo -e "basicConstraints=critical,CA:TRUE\\nkeyUsage=critical,keyCertSign,cRLSign")

      openssl ecparam -name prime256v1 -genkey -noout -out untrusted_leaf.key
      openssl req -new -key untrusted_leaf.key -out untrusted_leaf.csr -subj "/C=US/O=Evil Corp/CN=Evil Leaf"
      openssl x509 -req -in untrusted_leaf.csr -CA untrusted_inter.crt -CAkey untrusted_inter.key -CAcreateserial -out untrusted_leaf.crt -days 365 -extfile <(echo -e "basicConstraints=critical,CA:FALSE\\nkeyUsage=critical,digitalSignature")
    `, { shell: "/bin/bash" });
  }

  return {
    rootPem: fs.readFileSync(`${pkiDir}/root.crt`, "utf8"),
    interPem: fs.readFileSync(`${pkiDir}/inter.crt`, "utf8"),
    leafPem: fs.readFileSync(`${pkiDir}/leaf.crt`, "utf8"),
    leafKey: fs.readFileSync(`${pkiDir}/leaf.key`, "utf8"),
    expiredLeafPem: fs.readFileSync(`${pkiDir}/expired_leaf.crt`, "utf8"),
    expiredLeafKey: fs.readFileSync(`${pkiDir}/expired_leaf.key`, "utf8"),
    untrustedRootPem: fs.readFileSync(`${pkiDir}/untrusted_root.crt`, "utf8"),
    untrustedInterPem: fs.readFileSync(`${pkiDir}/untrusted_inter.crt`, "utf8"),
    untrustedLeafPem: fs.readFileSync(`${pkiDir}/untrusted_leaf.crt`, "utf8"),
    untrustedLeafKey: fs.readFileSync(`${pkiDir}/untrusted_leaf.key`, "utf8"),
  };
}

const testPki = getTestPki();

function createSignedAppleJws(payload, leafPem, interPem, leafKey, headerOverrides = {}) {
  const header = {
    alg: "ES256",
    x5c: [pemToB64(leafPem), pemToB64(interPem)],
    ...headerOverrides,
  };

  const hB64 = Buffer.from(JSON.stringify(header)).toString("base64url");
  const pB64 = Buffer.from(JSON.stringify(payload)).toString("base64url");
  const signedData = Buffer.from(`${hB64}.${pB64}`, "ascii");

  const signature = crypto.sign("SHA256", signedData, {
    key: leafKey,
    dsaEncoding: "ieee-p1363",
  });
  return `${hB64}.${pB64}.${signature.toString("base64url")}`;
}

// =============================================================================
// SECTION 1: StoreKit 2 & Legacy Apple Verification (Production Module: apple_iap.ts)
// =============================================================================

await test("Apple SK2 Cryptographic: Accepts valid ES256 JWS with trusted certificate chain", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_crypto_100",
    originalTransactionId: "tx_sk2_crypto_orig_100",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const validJws = createSignedAppleJws(payload, testPki.leafPem, testPki.interPem, testPki.leafKey);

  const res = verifyAppleStoreKit2Transaction(
    validJws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_crypto_100",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.isStoreKit2, true);
  assert.strictEqual(res.verifiedPayload.transactionId, "tx_sk2_crypto_100");
});

await test("Apple SK2 Cryptographic: Strictly rejects tampered transaction payload", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_crypto_tamper",
    originalTransactionId: "tx_sk2_crypto_orig_tamper",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const validJws = createSignedAppleJws(payload, testPki.leafPem, testPki.interPem, testPki.leafKey);
  const parts = validJws.split(".");
  const tamperedPayload = { ...payload, expiresDate: Date.now() + 10 * 365 * 24 * 60 * 60 * 1000 };
  const tamperedJws = `${parts[0]}.${Buffer.from(JSON.stringify(tamperedPayload)).toString("base64url")}.${parts[2]}`;

  const res = verifyAppleStoreKit2Transaction(
    tamperedJws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_crypto_tamper",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Cryptographic verification failed|Invalid JWS signature/);
});

await test("Apple SK2 Cryptographic: Strictly rejects forged or corrupted signature bytes", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_crypto_bad_sig",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const validJws = createSignedAppleJws(payload, testPki.leafPem, testPki.interPem, testPki.leafKey);
  const parts = validJws.split(".");
  const badSig = Buffer.alloc(64, 0x41).toString("base64url");
  const badJws = `${parts[0]}.${parts[1]}.${badSig}`;

  const res = verifyAppleStoreKit2Transaction(
    badJws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_crypto_bad_sig",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Cryptographic verification failed|Invalid JWS signature/);
});

await test("Apple SK2 Cryptographic: Strictly rejects certificate chain issued by untrusted Root CA", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_untrusted",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const untrustedJws = createSignedAppleJws(
    payload,
    testPki.untrustedLeafPem,
    testPki.untrustedInterPem,
    testPki.untrustedLeafKey
  );

  const res = verifyAppleStoreKit2Transaction(
    untrustedJws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_untrusted",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Untrusted certificate chain/);
});

await test("Apple SK2 Cryptographic: Strictly rejects unsupported signing algorithm (e.g. none)", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_bad_alg",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const badAlgJws = createSignedAppleJws(
    payload,
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey,
    { alg: "none" }
  );

  const res = verifyAppleStoreKit2Transaction(
    badAlgJws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_bad_alg",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Unsupported JWS algorithm/);
});

await test("Apple SK2 Cryptographic: Strictly rejects JWS missing x5c certificate chain", () => {
  const header = { alg: "ES256", typ: "JWT" };
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_no_x5c",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };
  const hB64 = Buffer.from(JSON.stringify(header)).toString("base64url");
  const pB64 = Buffer.from(JSON.stringify(payload)).toString("base64url");
  const jws = `${hB64}.${pB64}.fake_sig`;

  const res = verifyAppleStoreKit2Transaction(
    jws,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_no_x5c",
    "550e8400-e29b-41d4-a716-446655440000",
    { customRoots: [testPki.rootPem] }
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /missing valid x5c certificate chain/);
});

await test("Apple SK2: Accepts valid transaction with matching appAccountToken and future expiry", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_100",
    originalTransactionId: "tx_sk2_orig_100",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_100",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.isStoreKit2, true);
});

await test("Apple SK2 Priority 1: Strictly rejects StoreKit 2 transaction lacking appAccountToken", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_101",
    originalTransactionId: "tx_sk2_orig_101",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    // appAccountToken omitted
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_101",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /lacks mandatory appAccountToken/);
});

await test("Apple SK2 Priority 1: Strictly rejects application_username as substitute for StoreKit 2 appAccountToken", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_102",
    originalTransactionId: "tx_sk2_orig_102",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    application_username: "550e8400-e29b-41d4-a716-446655440000", // Non-StoreKit 2 field
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_102",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /lacks mandatory appAccountToken/);
});

await test("Apple SK2: Rejects transaction when appAccountToken mismatches authenticated user", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_103",
    originalTransactionId: "tx_sk2_orig_103",
    purchaseDate: Date.now() - 60000,
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_103",
    "661f9511-f30c-52e5-b827-557766551111" // Attacker user
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /bound to a different application account/);
});

await test("Apple SK2: Rejects transaction with unauthorized bundle ID (bundle spoofing)", () => {
  const payload = {
    bundleId: "com.malicious.app",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_104",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_104",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Unauthorized bundle ID/);
});

await test("Apple SK2: Rejects revoked or refunded transaction", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_105",
    originalTransactionId: "tx_sk2_orig_105",
    expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    revocationDate: Date.now() - 10000,
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_105",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /revoked or refunded/);
});

await test("Apple SK2: Rejects expired subscription", () => {
  const payload = {
    bundleId: "com.hibir.zemen",
    productId: "com.hibir.zemen.membership_yearly",
    transactionId: "tx_sk2_106",
    originalTransactionId: "tx_sk2_orig_106",
    expiresDate: Date.now() - 50000, // Expired
    appAccountToken: "550e8400-e29b-41d4-a716-446655440000",
  };

  const res = verifyAppleStoreKit2Transaction(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_106",
    "550e8400-e29b-41d4-a716-446655440000"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /has expired/);
});

await test("Apple Legacy: Accepts valid StoreKit 1 receipt with matching application_username fallback", () => {
  const receiptData = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [
        {
          product_id: "com.hibir.zemen.membership_yearly",
          transaction_id: "tx_leg_200",
          original_transaction_id: "tx_leg_orig_200",
          application_username: "user_sk1_uuid",
          purchase_date_ms: String(Date.now() - 60000),
          expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
        },
      ],
    },
  };

  const res = verifyAppleLegacyReceipt(
    receiptData,
    "com.hibir.zemen.membership_yearly",
    "tx_leg_200",
    "user_sk1_uuid"
  );
  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.isLegacyStoreKit1, true);
  assert.strictEqual(res.matchedPurchase.transaction_id, "tx_leg_200");
});

await test("Apple Legacy: Rejects StoreKit 1 receipt when application_username mismatches authenticated user", () => {
  const receiptData = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [
        {
          product_id: "com.hibir.zemen.membership_yearly",
          transaction_id: "tx_leg_201",
          application_username: "user_owner_uuid",
          expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
        },
      ],
    },
  };

  const res = verifyAppleLegacyReceipt(
    receiptData,
    "com.hibir.zemen.membership_yearly",
    "tx_leg_201",
    "attacker_uuid"
  );
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /bound to a different application account/);
});

await test("Apple Notification V2 Cryptographic: Correctly verifies valid outer notification, nested transaction, and renewal info", () => {
  const txJws = createSignedAppleJws(
    {
      transactionId: "tx_v2_notif",
      originalTransactionId: "tx_v2_orig",
      bundleId: "com.hibir.zemen",
      productId: "com.hibir.zemen.membership_yearly",
      appAccountToken: "user_notif_uuid",
      purchaseDate: Date.now() - 10000,
      expiresDate: Date.now() + 365 * 24 * 60 * 60 * 1000,
    },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  const renewalJws = createSignedAppleJws(
    {
      originalTransactionId: "tx_v2_orig",
      autoRenewProductId: "com.hibir.zemen.membership_yearly",
      productId: "com.hibir.zemen.membership_yearly",
      autoRenewStatus: 1,
      signedDate: Date.now(),
    },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  const notificationJws = createSignedAppleJws(
    {
      notificationType: "DID_RENEW",
      subtype: "BILLING_RECOVERY",
      notificationUUID: "notif-uuid-12345",
      version: "2.0",
      signedDate: Date.now(),
      data: {
        bundleId: "com.hibir.zemen",
        environment: "Production",
        signedTransactionInfo: txJws,
        signedRenewalInfo: renewalJws,
      },
    },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  const parsed = parseAppStoreNotificationV2(notificationJws, { customRoots: [testPki.rootPem] });
  assert.strictEqual(parsed.notificationUUID, "notif-uuid-12345");
  assert.strictEqual(parsed.notificationType, "DID_RENEW");
  assert.strictEqual(parsed.subtype, "BILLING_RECOVERY");
  assert.strictEqual(parsed.environment, "Production");
  assert.strictEqual(parsed.transactionPayload.transactionId, "tx_v2_notif");
  assert.strictEqual(parsed.transactionPayload.appAccountToken, "user_notif_uuid");
  assert.strictEqual(parsed.renewalPayload.autoRenewStatus, 1);
});

await test("Apple Notification V2 Cryptographic: Rejects notification when outer signature is invalid", () => {
  const txJws = createSignedAppleJws(
    { transactionId: "tx_1" },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  const notificationJws = createSignedAppleJws(
    {
      notificationType: "DID_RENEW",
      notificationUUID: "uuid_tamper",
      data: { signedTransactionInfo: txJws },
    },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  // Corrupt outer signature
  const parts = notificationJws.split(".");
  const badNotifJws = `${parts[0]}.${parts[1]}.${Buffer.alloc(64, 0x00).toString("base64url")}`;

  assert.throws(
    () => parseAppStoreNotificationV2(badNotifJws, { customRoots: [testPki.rootPem] }),
    /Outer notification JWS verification failed/
  );
});

await test("Apple Notification V2 Cryptographic: Rejects notification when nested signedTransactionInfo is invalid", () => {
  const badTxJws = "invalid.nested.tx";

  const notificationJws = createSignedAppleJws(
    {
      notificationType: "DID_RENEW",
      notificationUUID: "uuid_bad_nested",
      data: { signedTransactionInfo: badTxJws },
    },
    testPki.leafPem,
    testPki.interPem,
    testPki.leafKey
  );

  assert.throws(
    () => parseAppStoreNotificationV2(notificationJws, { customRoots: [testPki.rootPem] }),
    /signedTransactionInfo JWS verification failed/
  );
});

// Helper simulating Apple Webhook notification dispatch and lifecycle mapping from supabase/functions/apple-iap-webhook/index.ts
function simulateAppleWebhookProcessing(parsedNotification) {
  const {
    notificationUUID,
    notificationType,
    subtype,
    transactionPayload,
    renewalPayload,
  } = parsedNotification;

  if (transactionPayload?.bundleId && !ALLOWED_APPLE_BUNDLE_IDS.has(transactionPayload.bundleId)) {
    return {
      status: 400,
      body: { success: false, error: `Unauthorized bundle identifier: ${transactionPayload.bundleId}` },
    };
  }

  if (notificationType === "TEST") {
    return {
      status: 200,
      body: { success: true, test: true, notificationUUID },
    };
  }

  let mappedStatus = null;
  let gracePeriodEndsAt = null;
  let revocationAt = null;
  let revocationReason = null;
  const autoRenew = renewalPayload ? renewalPayload.autoRenewStatus === 1 : false;

  switch (notificationType) {
    case "SUBSCRIBED":
    case "DID_RENEW":
      mappedStatus = "active";
      break;
    case "DID_CHANGE_RENEWAL_STATUS":
      mappedStatus = autoRenew ? "active" : "cancelled";
      break;
    case "DID_FAIL_TO_RENEW":
      if (renewalPayload?.isInBillingRetryPeriod) {
        mappedStatus = "billing_retry";
      } else if (renewalPayload?.gracePeriodExpiresDate) {
        mappedStatus = "in_grace_period";
        gracePeriodEndsAt = new Date(Number(renewalPayload.gracePeriodExpiresDate)).toISOString();
      } else {
        mappedStatus = "billing_retry";
      }
      break;
    case "GRACE_PERIOD_EXPIRED":
    case "EXPIRED":
      mappedStatus = "expired";
      break;
    case "REVOKE":
    case "REFUND":
      mappedStatus = "revoked";
      revocationAt = transactionPayload?.revocationDate
        ? new Date(Number(transactionPayload.revocationDate)).toISOString()
        : new Date().toISOString();
      revocationReason = transactionPayload?.revocationReason != null
        ? `Apple revocation reason code: ${transactionPayload.revocationReason}`
        : "Apple App Store revocation";
      break;
    case "CONSUMPTION_REQUEST":
      return {
        status: 200,
        body: { success: true, skipped: true, notificationType, notificationUUID },
      };
    default:
      return {
        status: 400,
        body: {
          success: false,
          error: `Unsupported Apple notification type: ${notificationType}. Entitlement unchanged.`,
          notificationType,
        },
      };
  }

  let periodEndsAt = null;
  if (transactionPayload?.expiresDate) {
    const dateMs = Number(transactionPayload.expiresDate);
    if (!isNaN(dateMs) && dateMs > 0) {
      periodEndsAt = new Date(dateMs).toISOString();
    }
  }

  if (["active", "cancelled", "in_grace_period", "billing_retry"].includes(mappedStatus)) {
    if (!periodEndsAt) {
      return {
        status: 400,
        body: {
          success: false,
          error: `Missing mandatory expiresDate in transaction payload for ${notificationType}. Entitlement activation rejected.`,
        },
      };
    }
  } else if (!periodEndsAt) {
    periodEndsAt = new Date().toISOString();
  }

  return {
    status: 200,
    body: {
      success: true,
      mappedStatus,
      periodEndsAt,
      transactionId: transactionPayload?.transactionId || transactionPayload?.originalTransactionId,
      notificationUUID,
    },
  };
}

await test("Apple Notification V2 (Finding 2): Safely handles TEST notifications without altering subscriptions", () => {
  const notif = {
    notificationUUID: "uuid-test-999",
    notificationType: "TEST",
    environment: "Sandbox",
    transactionPayload: null,
  };
  const res = simulateAppleWebhookProcessing(notif);
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.success, true);
  assert.strictEqual(res.body.test, true);
});

await test("Apple Notification V2 (Finding 2): Safely handles CONSUMPTION_REQUEST notifications without altering subscriptions", () => {
  const notif = {
    notificationUUID: "uuid-consumption-888",
    notificationType: "CONSUMPTION_REQUEST",
    environment: "Production",
    transactionPayload: { bundleId: "com.hibir.zemen" },
  };
  const res = simulateAppleWebhookProcessing(notif);
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.success, true);
  assert.strictEqual(res.body.skipped, true);
});

await test("Apple Notification V2 (Finding 2): Strictly fails closed for unknown notification types (never activates active status)", () => {
  const unknownTypes = ["OFFER_REDEEMED", "PRICE_INCREASE", "REFUND_REVERSED", "SOMETHING_NEW"];
  for (const t of unknownTypes) {
    const notif = {
      notificationUUID: `uuid-${t}`,
      notificationType: t,
      environment: "Production",
      transactionPayload: {
        bundleId: "com.hibir.zemen",
        transactionId: "tx_123",
        expiresDate: Date.now() + 1000000,
      },
    };
    const res = simulateAppleWebhookProcessing(notif);
    assert.strictEqual(res.status, 400);
    assert.strictEqual(res.body.success, false);
    assert.match(res.body.error, /Unsupported Apple notification type: .*\. Entitlement unchanged\./);
  }
});

await test("Apple Notification V2 (Finding 2): Rejects access-granting notification missing expiresDate (no fabricated dates)", () => {
  const notifNoExpiry = {
    notificationUUID: "uuid-no-expiry-111",
    notificationType: "SUBSCRIBED",
    environment: "Production",
    transactionPayload: {
      bundleId: "com.hibir.zemen",
      transactionId: "tx_no_expiry",
      originalTransactionId: "tx_no_expiry_orig",
      purchaseDate: Date.now() - 1000,
      // expiresDate omitted entirely
    },
  };
  const res = simulateAppleWebhookProcessing(notifNoExpiry);
  assert.strictEqual(res.status, 400);
  assert.strictEqual(res.body.success, false);
  assert.match(res.body.error, /Missing mandatory expiresDate in transaction payload.*Entitlement activation rejected/);
});

await test("Apple Notification V2: Rejects notification with unauthorized bundle ID", () => {
  const notif = {
    notificationUUID: "uuid-bad-bundle",
    notificationType: "SUBSCRIBED",
    environment: "Production",
    transactionPayload: {
      bundleId: "com.malicious.app",
      transactionId: "tx_bad_bundle",
      expiresDate: Date.now() + 1000000,
    },
  };
  const res = simulateAppleWebhookProcessing(notif);
  assert.strictEqual(res.status, 400);
  assert.strictEqual(res.body.success, false);
  assert.match(res.body.error, /Unauthorized bundle identifier/);
});

// =============================================================================
// SECTION 2: Google Play Developer API & RTDN (Production Module: google_play.ts)
// =============================================================================

class MockGooglePlayClient {
  constructor(options = {}) {
    this.options = options;
    this.acknowledgedSubscriptions = [];
    this.acknowledgedProducts = [];
  }

  async getSubscriptionV2(packageName, token) {
    if (this.options.v2Throws) {
      throw new Error(this.options.v2Throws);
    }
    return this.options.subscriptionV2Response;
  }

  async getSubscriptionV1(packageName, subscriptionId, token) {
    if (this.options.v1Throws) {
      throw new Error(this.options.v1Throws);
    }
    return this.options.subscriptionV1Response;
  }

  async getProduct(packageName, productId, token) {
    return this.options.productResponse;
  }

  async acknowledgeSubscription(packageName, subscriptionId, token) {
    this.acknowledgedSubscriptions.push({ packageName, subscriptionId, token });
  }

  async acknowledgeProduct(packageName, productId, token) {
    this.acknowledgedProducts.push({ packageName, productId, token });
  }
}

await test("Google Play: Accepts active Subscription V2 with matching obfuscatedExternalAccountId", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
      latestOrderId: "GPA.1234-5678-9012-11111",
      acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
          autoRenewingPlan: { autoRenewEnabled: true },
        },
      ],
      externalAccountIdentifiers: {
        obfuscatedExternalAccountId: "550e8400-e29b-41d4-a716-446655440000",
      },
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_12345",
    "550e8400-e29b-41d4-a716-446655440000",
    mockClient
  );

  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.subscriptionState, "SUBSCRIPTION_STATE_ACTIVE");
  assert.strictEqual(res.orderId, "GPA.1234-5678-9012-11111");
  assert.strictEqual(res.autoRenewing, true);
  assert.strictEqual(mockClient.acknowledgedSubscriptions.length, 0); // Already acknowledged
});

await test("Google Play: Automatically acknowledges unacknowledged valid subscription", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
      latestOrderId: "GPA.1234-5678-9012-22222",
      acknowledgementState: "ACKNOWLEDGEMENT_STATE_UNACKNOWLEDGED",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
        },
      ],
      externalAccountIdentifiers: {
        obfuscatedExternalAccountId: "user_auto_ack_uuid",
      },
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_unacked",
    "user_auto_ack_uuid",
    mockClient
  );

  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.acknowledged, true);
  assert.strictEqual(mockClient.acknowledgedSubscriptions.length, 1);
  assert.strictEqual(mockClient.acknowledgedSubscriptions[0].token, "token_unacked");
});

await test("Google Play Priority 1: Strictly rejects subscription lacking obfuscatedExternalAccountId", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
        },
      ],
      // externalAccountIdentifiers omitted
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_no_account",
    "550e8400-e29b-41d4-a716-446655440000",
    mockClient
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /lacks mandatory obfuscatedExternalAccountId binding/);
});

await test("Google Play: Rejects subscription bound to a different application account", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
        },
      ],
      externalAccountIdentifiers: {
        obfuscatedExternalAccountId: "legitimate_buyer_uuid",
      },
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_mismatch",
    "attacker_uuid",
    mockClient
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /bound to a different application account/);
});

await test("Google Play: Rejects non-active subscription (SUBSCRIPTION_STATE_CANCELED / EXPIRED)", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_CANCELED",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() - 1000).toISOString(),
        },
      ],
      externalAccountIdentifiers: {
        obfuscatedExternalAccountId: "user_uuid_123",
      },
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_canceled",
    "user_uuid_123",
    mockClient
  );

  assert.strictEqual(res.valid, false);
  assert.match(res.error, /not active/);
});

await test("Google Play: Gracefully falls back to Subscription V1 if V2 fails", async () => {
  const mockClient = new MockGooglePlayClient({
    v2Throws: "V2 endpoint returned HTTP 404",
    subscriptionV1Response: {
      kind: "androidpublisher#subscriptionPurchase",
      startTimeMillis: String(Date.now() - 60000),
      expiryTimeMillis: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
      paymentState: 1,
      orderId: "GPA.9999-0000-1111-22222",
      acknowledgementState: 1,
      obfuscatedExternalAccountId: "user_v1_fallback",
    },
  });

  const res = await verifyGooglePlaySubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_v1",
    "user_v1_fallback",
    mockClient
  );

  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.orderId, "GPA.9999-0000-1111-22222");
});

await test("Google Play RTDN: Successfully parses Cloud Pub/Sub push notification payload", () => {
  const rawRtdn = {
    version: "1.0",
    packageName: "com.hibir.zemen",
    eventTimeMillis: String(Date.now()),
    subscriptionNotification: {
      version: "1.0",
      notificationType: 2, // SUBSCRIPTION_RENEWED
      purchaseToken: "purch_token_rtdn_abc",
      subscriptionId: "com.hibir.zemen.membership_yearly",
    },
  };

  const pubSubMessage = {
    message: {
      data: Buffer.from(JSON.stringify(rawRtdn)).toString("base64"),
      messageId: "msg_pubsub_999",
      publishTime: new Date().toISOString(),
    },
  };

  const parsed = parseGoogleRtdnMessage(pubSubMessage);
  assert.strictEqual(parsed.packageName, "com.hibir.zemen");
  assert.strictEqual(parsed.subscriptionNotification.notificationType, 2);
  assert.strictEqual(parsed.subscriptionNotification.purchaseToken, "purch_token_rtdn_abc");
});

await test("Google Play Crypto: Signs valid RSA-SHA256 JWT using Web Crypto API", async () => {
  const { privateKey, publicKey } = crypto.generateKeyPairSync("rsa", {
    modulusLength: 2048,
    publicKeyEncoding: { type: "spki", format: "pem" },
    privateKeyEncoding: { type: "pkcs8", format: "pem" },
  });

  const jwt = await createGoogleServiceAccountJwt({
    client_email: "test-service-account@iam.gserviceaccount.com",
    private_key: privateKey,
  });

  const parts = jwt.split(".");
  assert.strictEqual(parts.length, 3);

  // Verify header and claims
  const header = JSON.parse(Buffer.from(parts[0], "base64url").toString());
  const claims = JSON.parse(Buffer.from(parts[1], "base64url").toString());

  assert.strictEqual(header.alg, "RS256");
  assert.strictEqual(claims.iss, "test-service-account@iam.gserviceaccount.com");
  assert.strictEqual(claims.scope, "https://www.googleapis.com/auth/androidpublisher");

  // Verify cryptographic signature with public key
  const verifier = crypto.createVerify("RSA-SHA256");
  verifier.update(`${parts[0]}.${parts[1]}`);
  const isValidSig = verifier.verify(publicKey, Buffer.from(parts[2], "base64url"));
  assert.strictEqual(isValidSig, true);
});

// Google Cloud Pub/Sub Push Authentication Tests (Priority 3)
const googleTestRsa = crypto.generateKeyPairSync("rsa", { modulusLength: 2048 });
const googleTestJwk = googleTestRsa.publicKey.export({ format: "jwk" });
googleTestJwk.kid = "test-pubsub-kid";
googleTestJwk.alg = "RS256";
googleTestJwk.use = "sig";

const mockGoogleJwks = new DefaultGoogleJwksClient();
mockGoogleJwks.setMockKey("test-pubsub-kid", googleTestJwk);

function createGoogleOidcToken(claims = {}, headerOverrides = {}, signingKey = googleTestRsa.privateKey) {
  const header = {
    alg: "RS256",
    typ: "JWT",
    kid: "test-pubsub-kid",
    ...headerOverrides,
  };
  const payload = {
    iss: "https://accounts.google.com",
    aud: "https://my-app.supabase.co/functions/v1/google-play-webhook",
    sub: "pubsub-service-account-12345",
    email: "pubsub@project.iam.gserviceaccount.com",
    email_verified: true,
    exp: Math.floor(Date.now() / 1000) + 3600,
    iat: Math.floor(Date.now() / 1000),
    ...claims,
  };

  const hB64 = Buffer.from(JSON.stringify(header)).toString("base64url");
  const pB64 = Buffer.from(JSON.stringify(payload)).toString("base64url");
  const signedData = Buffer.from(`${hB64}.${pB64}`, "utf8");

  const sig = crypto.sign("SHA256", signedData, signingKey);
  return `${hB64}.${pB64}.${sig.toString("base64url")}`;
}

const defaultExpectedAudience = "https://my-app.supabase.co/functions/v1/google-play-webhook";
const defaultExpectedEmail = "pubsub@project.iam.gserviceaccount.com";

await test("Google Pub/Sub Push: Accepts valid authenticated OIDC Bearer token from Google JWKS", async () => {
  const token = createGoogleOidcToken();
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.payload.email, "pubsub@project.iam.gserviceaccount.com");
});

await test("Google Pub/Sub Push: Rejects push request missing Authorization header", async () => {
  const res = await verifyGooglePubSubOidcToken(null, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Missing Authorization header/);
});

await test("Google Pub/Sub Push: Rejects malformed Authorization header", async () => {
  const res1 = await verifyGooglePubSubOidcToken("Basic 12345", {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res1.valid, false);
  assert.match(res1.error, /Expected 'Bearer <token>'/);

  const res2 = await verifyGooglePubSubOidcToken("Bearer not-three-segments", {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res2.valid, false);
  assert.match(res2.error, /expected 3 dot-separated segments/);
});

await test("Google Pub/Sub Push: Rejects OIDC token with invalid cryptographic signature", async () => {
  const token = createGoogleOidcToken();
  const parts = token.split(".");
  const badToken = `${parts[0]}.${parts[1]}.${Buffer.alloc(256, 0x00).toString("base64url")}`;

  const res = await verifyGooglePubSubOidcToken(`Bearer ${badToken}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Cryptographic signature verification failed/);
});

await test("Google Pub/Sub Push: Rejects OIDC token from untrusted issuer", async () => {
  const token = createGoogleOidcToken({ iss: "https://evil-issuer.com" });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Invalid OIDC token issuer/);
});

await test("Google Pub/Sub Push: Rejects OIDC token with mismatched audience", async () => {
  const token = createGoogleOidcToken({ aud: "https://wrong-audience.com" });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC audience mismatch/);
});

await test("Google Pub/Sub Push: Rejects expired OIDC token", async () => {
  const token = createGoogleOidcToken({ exp: Math.floor(Date.now() / 1000) - 300 });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC token has expired/);
});

await test("Google Pub/Sub Push: Rejects OIDC token when service account email mismatches", async () => {
  const token = createGoogleOidcToken({ email: "attacker@iam.gserviceaccount.com" });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC email mismatch/);
});

await test("Google Pub/Sub Push (Finding 1): Fails closed when expectedAudience is missing or empty", async () => {
  const token = createGoogleOidcToken();
  const resMissing = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resMissing.valid, false);
  assert.match(resMissing.error, /Missing mandatory expectedAudience configuration \(fail-closed\)/);

  const resEmpty = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: "   ",
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resEmpty.valid, false);
  assert.match(resEmpty.error, /Missing mandatory expectedAudience configuration \(fail-closed\)/);
});

await test("Google Pub/Sub Push (Finding 1): Fails closed when expectedEmail is missing or empty", async () => {
  const token = createGoogleOidcToken();
  const resMissing = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resMissing.valid, false);
  assert.match(resMissing.error, /Missing mandatory expectedEmail configuration \(fail-closed\)/);

  const resEmpty = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: "  ",
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resEmpty.valid, false);
  assert.match(resEmpty.error, /Missing mandatory expectedEmail configuration \(fail-closed\)/);
});

await test("Google Pub/Sub Push: Accepts verified email claim (email_verified: true)", async () => {
  const token = createGoogleOidcToken({ email_verified: true });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.payload.email_verified, true);
});

await test("Google Pub/Sub Push: Rejects unverified email claim (email_verified: false)", async () => {
  const token = createGoogleOidcToken({ email_verified: false });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC email is not verified by Google/);
});

await test("Google Pub/Sub Push: Rejects missing email_verified claim", async () => {
  const token = createGoogleOidcToken({ email_verified: undefined });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC email is not verified by Google/);
});

await test("Google Pub/Sub Push: Rejects malformed string email_verified claim ('true')", async () => {
  const token = createGoogleOidcToken({ email_verified: "true" });
  const res = await verifyGooglePubSubOidcToken(`Bearer ${token}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /OIDC email is not verified by Google/);
});

await test("Google Pub/Sub Push: Rejects malformed null or numeric email_verified claim", async () => {
  const tokenNull = createGoogleOidcToken({ email_verified: null });
  const resNull = await verifyGooglePubSubOidcToken(`Bearer ${tokenNull}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resNull.valid, false);
  assert.match(resNull.error, /OIDC email is not verified by Google/);

  const tokenNum = createGoogleOidcToken({ email_verified: 1 });
  const resNum = await verifyGooglePubSubOidcToken(`Bearer ${tokenNum}`, {
    expectedAudience: defaultExpectedAudience,
    expectedEmail: defaultExpectedEmail,
    jwksClient: mockGoogleJwks,
  });
  assert.strictEqual(resNum.valid, false);
  assert.match(resNum.error, /OIDC email is not verified by Google/);
});

await test("Google Play Authoritative: Correctly maps active, grace period, on hold, paused, pending, canceled, expired", async () => {
  const states = [
    { state: "SUBSCRIPTION_STATE_ACTIVE", expected: "active" },
    { state: "SUBSCRIPTION_STATE_IN_GRACE_PERIOD", expected: "in_grace_period" },
    { state: "SUBSCRIPTION_STATE_ON_HOLD", expected: "on_hold" },
    { state: "SUBSCRIPTION_STATE_PAUSED", expected: "paused" },
    { state: "SUBSCRIPTION_STATE_PENDING", expected: "pending" },
    { state: "SUBSCRIPTION_STATE_CANCELED", expected: "cancelled" },
    { state: "SUBSCRIPTION_STATE_EXPIRED", expected: "expired" },
  ];

  for (const { state, expected } of states) {
    const mockClient = new MockGooglePlayClient({
      subscriptionV2Response: {
        subscriptionState: state,
        latestOrderId: "GPA.9999-1111",
        acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
        externalAccountIdentifiers: { obfuscatedExternalAccountId: "user_bound_100" },
        lineItems: [
          {
            productId: "com.hibir.zemen.membership_yearly",
            expiryTime: new Date(Date.now() + 365 * 24 * 60 * 60 * 1000).toISOString(),
            autoRenewingPlan: { autoRenewEnabled: state === "SUBSCRIPTION_STATE_ACTIVE" },
          },
        ],
      },
    });

    const res = await fetchAuthoritativeGoogleSubscription(
      "com.hibir.zemen",
      "com.hibir.zemen.membership_yearly",
      "token_test",
      mockClient
    );

    assert.strictEqual(res.valid, true);
    assert.strictEqual(res.mappedStatus, expected, `State ${state} should map to ${expected}`);
  }
});

await test("Google Play Authoritative: Notification type ALONE does not grant active subscription", async () => {
  const mockClient = new MockGooglePlayClient({
    subscriptionV2Response: {
      subscriptionState: "SUBSCRIPTION_STATE_EXPIRED",
      latestOrderId: "GPA.9999-0000",
      acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
      lineItems: [
        {
          productId: "com.hibir.zemen.membership_yearly",
          expiryTime: new Date(Date.now() - 3600000).toISOString(),
        },
      ],
    },
  });

  const res = await fetchAuthoritativeGoogleSubscription(
    "com.hibir.zemen",
    "com.hibir.zemen.membership_yearly",
    "token_expired_auth",
    mockClient
  );

  assert.strictEqual(res.valid, true);
  assert.strictEqual(res.mappedStatus, "expired");
});

// =============================================================================
// SECTION 3: Stripe Order Validation & PaymentIntent Binding
// =============================================================================

const STRIPE_SUPPORTED_CURRENCIES = new Set(["usd", "eur", "gbp", "cad"]);

function validateStripeCurrency(currency) {
  const norm = (currency ?? "ETB").toLowerCase();
  if (norm === "etb") {
    return {
      valid: false,
      error: "Currency ETB (Ethiopian Birr) is not directly supported by Stripe card processing. Domestic orders must be paid via domestic gateways (e.g. Telebirr/CBE) or converted via an approved forex rate.",
      code: "UNSUPPORTED_CURRENCY",
    };
  }
  if (!STRIPE_SUPPORTED_CURRENCIES.has(norm)) {
    return {
      valid: false,
      error: `Currency ${norm.toUpperCase()} is not supported by the payment gateway.`,
      code: "UNSUPPORTED_CURRENCY",
    };
  }
  return { valid: true, currency: norm };
}

function computeStripeAmountInCents(totalPrice) {
  const total = Number(totalPrice);
  if (isNaN(total) || total <= 0) {
    throw new Error("Invalid order total in database.");
  }
  return Math.round(total * 100);
}

function validatePaymentIntentBinding(paymentIntent, order, authenticatedUserId) {
  if (paymentIntent.metadata?.orderId !== order.id) {
    return { valid: false, error: "Security validation failed: PaymentIntent is not bound to this order." };
  }
  if (paymentIntent.metadata?.userId !== authenticatedUserId) {
    return { valid: false, error: "Security validation failed: PaymentIntent user mismatch." };
  }
  const expectedCents = Math.round(Number(order.total_price) * 100);
  if (paymentIntent.amount !== expectedCents) {
    return { valid: false, error: "Security validation failed: Paid amount does not match order total in database." };
  }
  const expectedCurrency = (order.currency ?? "USD").toLowerCase();
  if (paymentIntent.currency.toLowerCase() !== expectedCurrency) {
    return { valid: false, error: "Security validation failed: Paid currency does not match order currency." };
  }
  return { valid: true };
}

await test("Stripe: Rejects domestic ETB currency with informative message", () => {
  const res = validateStripeCurrency("ETB");
  assert.strictEqual(res.valid, false);
  assert.strictEqual(res.code, "UNSUPPORTED_CURRENCY");
  assert.match(res.error, /Telebirr\/CBE/);
});

await test("Stripe: Rejects unsupported currency (e.g. JPY, INR, KES)", () => {
  const res = validateStripeCurrency("KES");
  assert.strictEqual(res.valid, false);
  assert.strictEqual(res.code, "UNSUPPORTED_CURRENCY");
  assert.match(res.error, /KES is not supported/);
});

await test("Stripe: Accepts valid international currencies (usd, eur, gbp, cad)", () => {
  for (const c of ["usd", "USD", "eur", "gbp", "cad"]) {
    const res = validateStripeCurrency(c);
    assert.strictEqual(res.valid, true);
    assert.strictEqual(res.currency, c.toLowerCase());
  }
});

await test("Stripe: Authoritative amount computation handles fractional decimals accurately", () => {
  assert.strictEqual(computeStripeAmountInCents(29.99), 2999);
  assert.strictEqual(computeStripeAmountInCents("45.50"), 4550);
  assert.strictEqual(computeStripeAmountInCents(100), 10000);
  assert.throws(() => computeStripeAmountInCents(0), /Invalid order total/);
  assert.throws(() => computeStripeAmountInCents(-5), /Invalid order total/);
  assert.throws(() => computeStripeAmountInCents("invalid"), /Invalid order total/);
});

await test("Stripe: Rejects payment confirmation when orderId metadata mismatches", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPi = {
    amount: 5000,
    currency: "usd",
    metadata: { orderId: "order_DIFFERENT", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /not bound to this order/);
});

await test("Stripe: Rejects payment confirmation when userId mismatches caller", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPi = {
    amount: 5000,
    currency: "usd",
    metadata: { orderId: "order_123", userId: "attacker_user" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "legit_user");
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /user mismatch/);
});

await test("Stripe: Rejects payment confirmation when paid amount is less than authoritative total", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPi = {
    amount: 100, // $1 instead of $50
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Paid amount does not match/);
});

await test("Stripe: Accepts valid PaymentIntent with matching metadata, amount, and currency", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPi = {
    amount: 5000,
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, true);
});

// =============================================================================
// SECTION 4: Stripe Durable Reconciliation & Failure Handling
// =============================================================================

const mockReconciliationDb = new Map();

function mockRecordStripeReconciliationEvent({
  eventId,
  eventType,
  stripeObjectId,
  orderId,
  userId,
  amount,
  currency,
  failureReason,
  diagnosticData,
  simulatedDbFailure = false,
}) {
  if (simulatedDbFailure) {
    throw new Error("Simulated database connection failure");
  }

  const existing = mockReconciliationDb.get(eventId);
  if (existing) {
    existing.updatedAt = new Date();
    existing.failureReason = failureReason;
    existing.diagnosticData = diagnosticData;
    return { success: true, reconciliationId: existing.id, status: existing.status };
  }

  const id = `rec_${mockReconciliationDb.size + 1}_${eventId}`;
  const record = {
    id,
    eventId,
    eventType: eventType || "payment_intent.succeeded",
    stripeObjectId: stripeObjectId || "unknown",
    orderId: orderId || null,
    userId: userId || null,
    amount,
    currency,
    failureReason,
    diagnosticData: diagnosticData || {},
    status: "pending",
    createdAt: new Date(),
    updatedAt: new Date(),
  };

  mockReconciliationDb.set(eventId, record);
  return { success: true, reconciliationId: id, status: "pending" };
}

function mockReconcileStripePayment(reconciliationId, orderId, userId, adminNotes) {
  let targetRec = null;
  for (const rec of mockReconciliationDb.values()) {
    if (rec.id === reconciliationId) {
      targetRec = rec;
      break;
    }
  }

  if (!targetRec) {
    throw new Error(`Reconciliation record ${reconciliationId} not found`);
  }

  if (targetRec.status === "reconciled") {
    return { success: true, alreadyReconciled: true, orderId };
  }

  if (targetRec.status === "rejected") {
    throw new Error(`Cannot reconcile rejected record ${reconciliationId}`);
  }

  targetRec.status = "reconciled";
  targetRec.reconciledAt = new Date();
  targetRec.reconciliationNotes = adminNotes;
  targetRec.orderId = orderId;
  targetRec.userId = userId;

  return {
    success: true,
    reconciliationId,
    orderId,
    status: "reconciled",
  };
}

function handleStripeWebhookPaymentIntentSucceeded(paymentIntent, eventId = "evt_default_123", simulatedDbFailure = false) {
  const orderId = paymentIntent.metadata?.orderId;
  const userId = paymentIntent.metadata?.userId;
  const amount = (paymentIntent.amount || 0) / 100;
  const currency = paymentIntent.currency || "usd";

  if (!orderId || typeof orderId !== "string" || orderId.trim() === "") {
    try {
      const rec = mockRecordStripeReconciliationEvent({
        eventId,
        eventType: "payment_intent.succeeded",
        stripeObjectId: paymentIntent.id,
        orderId: null,
        userId: userId || null,
        amount,
        currency,
        failureReason: `Missing mandatory metadata.orderId for PaymentIntent ${paymentIntent.id}`,
        diagnosticData: { paymentIntentId: paymentIntent.id, missingField: "orderId" },
        simulatedDbFailure,
      });

      return {
        status: 400,
        body: {
          error: "Webhook received payment_intent.succeeded without required orderId metadata. Payment requires manual or automated reconciliation.",
          paymentIntentId: paymentIntent.id,
          reconciliationId: rec.reconciliationId,
          requiresReconciliation: true,
        },
      };
    } catch (err) {
      return {
        status: 500,
        body: {
          error: "Failed to persist reconciliation state for missing orderId. Webhook delivery will be retried.",
          paymentIntentId: paymentIntent.id,
        },
      };
    }
  }

  if (!userId || typeof userId !== "string" || userId.trim() === "") {
    try {
      const rec = mockRecordStripeReconciliationEvent({
        eventId,
        eventType: "payment_intent.succeeded",
        stripeObjectId: paymentIntent.id,
        orderId,
        userId: null,
        amount,
        currency,
        failureReason: `Missing mandatory metadata.userId for PaymentIntent ${paymentIntent.id}`,
        diagnosticData: { paymentIntentId: paymentIntent.id, orderId, missingField: "userId" },
        simulatedDbFailure,
      });

      return {
        status: 400,
        body: {
          error: "Webhook received payment_intent.succeeded without required userId metadata. Payment requires manual or automated reconciliation.",
          paymentIntentId: paymentIntent.id,
          reconciliationId: rec.reconciliationId,
          requiresReconciliation: true,
        },
      };
    } catch (err) {
      return {
        status: 500,
        body: {
          error: "Failed to persist reconciliation state for missing userId. Webhook delivery will be retried.",
          paymentIntentId: paymentIntent.id,
        },
      };
    }
  }

  return {
    status: 200,
    body: {
      success: true,
      orderId,
      userId,
      paymentIntentId: paymentIntent.id,
    },
  };
}

await test("Stripe Webhook (Finding B): Fails closed with 400 and creates durable reconciliation record when metadata.orderId is missing or empty", () => {
  mockReconciliationDb.clear();
  const piMissing = { id: "pi_test_001", metadata: {} };
  const res1 = handleStripeWebhookPaymentIntentSucceeded(piMissing, "evt_missing_order_1");
  assert.strictEqual(res1.status, 400);
  assert.strictEqual(res1.body.requiresReconciliation, true);
  assert.ok(res1.body.reconciliationId);
  assert.match(res1.body.error, /without required orderId metadata/);

  const storedRec = mockReconciliationDb.get("evt_missing_order_1");
  assert.ok(storedRec);
  assert.strictEqual(storedRec.status, "pending");
  assert.strictEqual(storedRec.stripeObjectId, "pi_test_001");
  assert.strictEqual(storedRec.orderId, null);
});

await test("Stripe Webhook (Finding A): Fails closed with 400 and creates durable reconciliation record when metadata.userId is missing or empty", () => {
  const piNoUser = { id: "pi_test_003", metadata: { orderId: "order_123" } };
  const res = handleStripeWebhookPaymentIntentSucceeded(piNoUser, "evt_missing_user_3");
  assert.strictEqual(res.status, 400);
  assert.strictEqual(res.body.requiresReconciliation, true);
  assert.ok(res.body.reconciliationId);
  assert.match(res.body.error, /without required userId metadata/);

  const storedRec = mockReconciliationDb.get("evt_missing_user_3");
  assert.ok(storedRec);
  assert.strictEqual(storedRec.status, "pending");
  assert.strictEqual(storedRec.orderId, "order_123");
  assert.strictEqual(storedRec.userId, null);
});

await test("Stripe Webhook: Returns 500 when database reconciliation write fails so Stripe retries delivery", () => {
  const piNoOrder = { id: "pi_test_db_fail", metadata: {} };
  const res = handleStripeWebhookPaymentIntentSucceeded(piNoOrder, "evt_db_fail", true);
  assert.strictEqual(res.status, 500);
  assert.strictEqual(res.body.requiresReconciliation, undefined);
  assert.match(res.body.error, /Failed to persist reconciliation state/);
});

await test("Stripe Webhook: Accepts payment_intent.succeeded when both orderId and userId are present", () => {
  const piValid = {
    id: "pi_test_004",
    metadata: { orderId: "order_123", userId: "user_buyer_1" },
  };
  const res = handleStripeWebhookPaymentIntentSucceeded(piValid, "evt_valid_4");
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.success, true);
  assert.strictEqual(res.body.orderId, "order_123");
  assert.strictEqual(res.body.userId, "user_buyer_1");
});

await test("Stripe Reconciliation: Administrative workflow successfully reconciles pending record", () => {
  const piUnlinked = { id: "pi_reconcile_me", metadata: {} };
  const res = handleStripeWebhookPaymentIntentSucceeded(piUnlinked, "evt_to_reconcile");
  const recId = res.body.reconciliationId;

  const reconcileResult = mockReconcileStripePayment(
    recId,
    "order_resolved_999",
    "user_verified_888",
    "Matched via customer support receipt"
  );
  assert.strictEqual(reconcileResult.success, true);
  assert.strictEqual(reconcileResult.status, "reconciled");

  const record = mockReconciliationDb.get("evt_to_reconcile");
  assert.strictEqual(record.status, "reconciled");
  assert.strictEqual(record.orderId, "order_resolved_999");
  assert.strictEqual(record.userId, "user_verified_888");
});

console.log("================================================================================");
console.log(`TOTAL EDGE FUNCTION TESTS: ${testsPassed + testsFailed} | PASSED: ${testsPassed} | FAILED: ${testsFailed}`);
console.log("================================================================================");

if (testsFailed > 0) {
  process.exit(1);
}
