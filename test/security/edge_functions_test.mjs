/**
 * Edge Functions Unit Test Suite
 * Tests security logic for validate-iap-receipt and stripe-payment
 */

import assert from "node:assert";

console.log("================================================================================");
console.log("RUNNING EDGE FUNCTION UNIT TESTS");
console.log("================================================================================");

let testsPassed = 0;
let testsFailed = 0;

function test(name, fn) {
  try {
    fn();
    console.log(`[PASS] ${name}`);
    testsPassed++;
  } catch (err) {
    console.error(`[FAIL] ${name}`);
    console.error(`       Error: ${err.message}`);
    testsFailed++;
  }
}

// -----------------------------------------------------------------------------
// 1. Apple Receipt Validation Unit Logic (Mirroring validate-iap-receipt)
// -----------------------------------------------------------------------------
const ALLOWED_APPLE_BUNDLE_IDS = new Set([
  "com.hibir.zemen",
  "com.hibir.zemen.debug",
]);

function verifyAppleReceiptPayload(
  appleData,
  expectedProductId,
  expectedTransactionId,
  authenticatedUserId
) {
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
  const purchases = [];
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
    targetPurchase.appAccountToken ||
    targetPurchase.application_username ||
    receipt.app_account_token ||
    receipt.appAccountToken ||
    receipt.application_username;
  if (appAccountToken && authenticatedUserId) {
    if (appAccountToken.toLowerCase() !== authenticatedUserId.toLowerCase()) {
      return { valid: false, error: "Purchase is bound to a different application account" };
    }
  }

  return { valid: true };
}

test("Apple IAP: Rejects payload with status != 0", () => {
  const result = verifyAppleReceiptPayload({ status: 21002 }, "com.hibir.zemen.membership_yearly", "tx_123");
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /status: 21002/);
});

test("Apple IAP: Rejects payload with missing receipt object", () => {
  const result = verifyAppleReceiptPayload({ status: 0 }, "com.hibir.zemen.membership_yearly", "tx_123");
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /Missing receipt/);
});

test("Apple IAP: Rejects payload when transactionId is missing or empty", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{ product_id: "com.hibir.zemen.membership_yearly", transaction_id: "100" }],
    },
  };
  const result1 = verifyAppleReceiptPayload(payload, "com.hibir.zemen.membership_yearly", "");
  assert.strictEqual(result1.valid, false);
  assert.match(result1.error, /non-empty transaction identifier is required/);

  const result2 = verifyAppleReceiptPayload(payload, "com.hibir.zemen.membership_yearly", null);
  assert.strictEqual(result2.valid, false);
  assert.match(result2.error, /non-empty transaction identifier is required/);
});

test("Apple IAP: Rejects unauthorized bundle ID (bundle spoofing attempt)", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.malicious.app",
      in_app: [{ product_id: "com.hibir.zemen.membership_yearly", transaction_id: "100" }],
    },
  };
  const result = verifyAppleReceiptPayload(payload, "com.hibir.zemen.membership_yearly", "100");
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /Unauthorized bundle ID/);
});

test("Apple IAP: Rejects empty in_app purchases", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [],
    },
  };
  const result = verifyAppleReceiptPayload(payload, "com.hibir.zemen.membership_yearly", "100");
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /No purchase records found/);
});

test("Apple IAP: Rejects receipt where product ID does not match expected product", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "unrelated_product",
        transaction_id: "tx_12345",
        expires_date_ms: String(Date.now() + 1000000),
      }],
    },
  };
  const result = verifyAppleReceiptPayload(payload, "com.hibir.zemen.membership_yearly", "tx_12345");
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /expected com.hibir.zemen.membership_yearly/);
});

test("Apple IAP: Rejects receipt when transaction ID does not match receipt transactions", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{ product_id: "com.hibir.zemen.membership_yearly", transaction_id: "tx_12345" }],
    },
  };
  const result = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_99999"
  );
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /does not match any transaction record/);
});

test("Apple IAP: Rejects receipt when purchase has been cancelled or refunded", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_12345",
        cancellation_date_ms: "1600000000000",
        expires_date_ms: String(Date.now() + 1000000),
      }],
    },
  };
  const result = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_12345"
  );
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /cancelled or refunded/);
});

test("Apple IAP: Rejects subscription with missing or unparseable expiration timestamp", () => {
  const payloadMissing = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_12345",
      }],
    },
  };
  const res1 = verifyAppleReceiptPayload(payloadMissing, "com.hibir.zemen.membership_yearly", "tx_12345");
  assert.strictEqual(res1.valid, false);
  assert.match(res1.error, /missing an expiration timestamp/);

  const payloadUnparseable = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_12345",
        expires_date_ms: "not_a_number",
      }],
    },
  };
  const res2 = verifyAppleReceiptPayload(payloadUnparseable, "com.hibir.zemen.membership_yearly", "tx_12345");
  assert.strictEqual(res2.valid, false);
  assert.match(res2.error, /invalid or unparseable/);
});

test("Apple IAP: Rejects expired membership subscription", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_12345",
        expires_date_ms: String(Date.now() - 1000000), // in the past
      }],
    },
  };
  const result = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_12345"
  );
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /expired/);
});

test("Apple IAP: Rejects receipt when app_account_token does not match authenticated user", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_valid_001",
        app_account_token: "legitimate_owner_uuid",
        purchase_date_ms: String(Date.now() - 50000),
        expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
      }],
    },
  };
  const result = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_valid_001",
    "attacker_uuid" // Mismatched user
  );
  assert.strictEqual(result.valid, false);
  assert.match(result.error, /bound to a different application account/);
});

test("Apple IAP: Accepts valid receipt with future expiry, exact transaction, and matching account token", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_valid_001",
        original_transaction_id: "tx_orig_001",
        app_account_token: "user_uuid_123",
        purchase_date_ms: String(Date.now() - 50000),
        expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000), // 1 year in future
      }],
    },
  };
  const result = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_valid_001",
    "user_uuid_123"
  );
  assert.strictEqual(result.valid, true);
  assert.strictEqual(result.error, undefined);
});

test("Apple IAP: Binds to StoreKit 1 application_username and rejects mismatched account", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_sk1_001",
        application_username: "user_owner_456",
        purchase_date_ms: String(Date.now() - 50000),
        expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
      }],
    },
  };
  const mismatchRes = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk1_001",
    "attacker_user_789"
  );
  assert.strictEqual(mismatchRes.valid, false);
  assert.match(mismatchRes.error, /bound to a different application account/);

  const matchRes = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk1_001",
    "user_owner_456"
  );
  assert.strictEqual(matchRes.valid, true);
});

test("Apple IAP: Binds to StoreKit 2 appAccountToken (camelCase) and rejects mismatched account", () => {
  const payload = {
    status: 0,
    receipt: {
      bundle_id: "com.hibir.zemen",
      in_app: [{
        product_id: "com.hibir.zemen.membership_yearly",
        transaction_id: "tx_sk2_001",
        appAccountToken: "user_owner_abc",
        purchase_date_ms: String(Date.now() - 50000),
        expires_date_ms: String(Date.now() + 365 * 24 * 60 * 60 * 1000),
      }],
    },
  };
  const mismatchRes = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_001",
    "attacker_user_xyz"
  );
  assert.strictEqual(mismatchRes.valid, false);
  assert.match(mismatchRes.error, /bound to a different application account/);

  const matchRes = verifyAppleReceiptPayload(
    payload,
    "com.hibir.zemen.membership_yearly",
    "tx_sk2_001",
    "user_owner_abc"
  );
  assert.strictEqual(matchRes.valid, true);
});

// -----------------------------------------------------------------------------
// 2. Stripe Currency and Order Validation Unit Logic
// -----------------------------------------------------------------------------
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

function constructIdempotencyKey(orderId, amountInCents) {
  return `create_pi_${orderId}_${amountInCents}`;
}

function shouldReusePendingPaymentIntent(existingPi, order, amountInCents, orderCurrency, userId) {
  const isPending =
    existingPi.status === "requires_payment_method" ||
    existingPi.status === "requires_confirmation" ||
    existingPi.status === "requires_action";

  const matchesOrder =
    existingPi.amount === amountInCents &&
    existingPi.currency.toLowerCase() === orderCurrency &&
    existingPi.metadata?.orderId === order.id &&
    existingPi.metadata?.userId === userId;

  return isPending && matchesOrder;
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

test("Stripe: Rejects domestic ETB currency with informative message", () => {
  const res = validateStripeCurrency("ETB");
  assert.strictEqual(res.valid, false);
  assert.strictEqual(res.code, "UNSUPPORTED_CURRENCY");
  assert.match(res.error, /Telebirr\/CBE/);
});

test("Stripe: Rejects unsupported currency (e.g. JPY, INR, KES)", () => {
  const res = validateStripeCurrency("KES");
  assert.strictEqual(res.valid, false);
  assert.strictEqual(res.code, "UNSUPPORTED_CURRENCY");
  assert.match(res.error, /KES is not supported/);
});

test("Stripe: Accepts valid international currencies (usd, eur, gbp, cad)", () => {
  for (const c of ["usd", "USD", "eur", "gbp", "cad"]) {
    const res = validateStripeCurrency(c);
    assert.strictEqual(res.valid, true);
    assert.strictEqual(res.currency, c.toLowerCase());
  }
});

test("Stripe: Authoritative amount computation handles fractional decimals accurately", () => {
  assert.strictEqual(computeStripeAmountInCents(29.99), 2999);
  assert.strictEqual(computeStripeAmountInCents("45.50"), 4550);
  assert.strictEqual(computeStripeAmountInCents(100), 10000);
  assert.throws(() => computeStripeAmountInCents(0), /Invalid order total/);
  assert.throws(() => computeStripeAmountInCents(-5), /Invalid order total/);
  assert.throws(() => computeStripeAmountInCents("invalid"), /Invalid order total/);
});

test("Stripe: Idempotency key is deterministically generated from orderId and amountInCents", () => {
  const key1 = constructIdempotencyKey("order_abc_123", 4550);
  const key2 = constructIdempotencyKey("order_abc_123", 4550);
  assert.strictEqual(key1, "create_pi_order_abc_123_4550");
  assert.strictEqual(key1, key2);
});

test("Stripe: Strict PaymentIntent reuse prevents reuse when amount or currency changed", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPiMismatchedAmount = {
    status: "requires_payment_method",
    amount: 4000, // $40 instead of $50
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_1" },
  };
  assert.strictEqual(
    shouldReusePendingPaymentIntent(mockPiMismatchedAmount, mockOrder, 5000, "usd", "user_1"),
    false
  );

  const mockPiMismatchedCurrency = {
    status: "requires_payment_method",
    amount: 5000,
    currency: "eur", // EUR instead of USD
    metadata: { orderId: "order_123", userId: "user_1" },
  };
  assert.strictEqual(
    shouldReusePendingPaymentIntent(mockPiMismatchedCurrency, mockOrder, 5000, "usd", "user_1"),
    false
  );

  const mockPiMatching = {
    status: "requires_payment_method",
    amount: 5000,
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_1" },
  };
  assert.strictEqual(
    shouldReusePendingPaymentIntent(mockPiMatching, mockOrder, 5000, "usd", "user_1"),
    true
  );
});

test("Stripe: Rejects payment confirmation when orderId metadata mismatches", () => {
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

test("Stripe: Rejects payment confirmation when userId mismatches caller", () => {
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

test("Stripe: Rejects payment confirmation when paid amount is less than authoritative total", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" }; // $50
  const mockPi = {
    amount: 100, // Attacker paid $1.00
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Paid amount does not match/);
});

test("Stripe: Rejects payment confirmation when currency mismatches", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "eur" };
  const mockPi = {
    amount: 5000,
    currency: "usd", // Paid USD instead of EUR
    metadata: { orderId: "order_123", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, false);
  assert.match(res.error, /Paid currency does not match/);
});

test("Stripe: Accepts valid PaymentIntent with matching metadata, amount, and currency", () => {
  const mockOrder = { id: "order_123", total_price: 50.00, currency: "usd" };
  const mockPi = {
    amount: 5000,
    currency: "usd",
    metadata: { orderId: "order_123", userId: "user_abc" },
  };
  const res = validatePaymentIntentBinding(mockPi, mockOrder, "user_abc");
  assert.strictEqual(res.valid, true);
});

// -----------------------------------------------------------------------------
// 3. Stripe Webhook Finding A & B Remediation Logic
// -----------------------------------------------------------------------------
function handleStripeWebhookPaymentIntentSucceeded(paymentIntent) {
  const orderId = paymentIntent.metadata?.orderId;
  if (!orderId || orderId.trim() === "") {
    return {
      status: 400,
      body: {
        error: "Webhook received payment_intent.succeeded without required orderId metadata. Payment requires manual or automated reconciliation.",
        paymentIntentId: paymentIntent.id,
        requiresReconciliation: true,
      },
    };
  }

  const userId = paymentIntent.metadata?.userId;
  if (!userId || userId.trim() === "") {
    return {
      status: 400,
      body: {
        error: "Webhook received payment_intent.succeeded without required userId metadata. Payment requires manual or automated reconciliation.",
        paymentIntentId: paymentIntent.id,
        requiresReconciliation: true,
      },
    };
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

test("Stripe Webhook (Finding B): Fails closed with 400 when metadata.orderId is missing or empty", () => {
  // Missing metadata
  const piMissing = { id: "pi_test_001", metadata: {} };
  const res1 = handleStripeWebhookPaymentIntentSucceeded(piMissing);
  assert.strictEqual(res1.status, 400);
  assert.strictEqual(res1.body.requiresReconciliation, true);
  assert.match(res1.body.error, /without required orderId metadata/);

  // Blank metadata
  const piBlank = { id: "pi_test_002", metadata: { orderId: "   " } };
  const res2 = handleStripeWebhookPaymentIntentSucceeded(piBlank);
  assert.strictEqual(res2.status, 400);
  assert.strictEqual(res2.body.requiresReconciliation, true);
});

test("Stripe Webhook (Finding A): Fails closed with 400 when metadata.userId is missing or empty", () => {
  const piNoUser = { id: "pi_test_003", metadata: { orderId: "order_123" } };
  const res = handleStripeWebhookPaymentIntentSucceeded(piNoUser);
  assert.strictEqual(res.status, 400);
  assert.strictEqual(res.body.requiresReconciliation, true);
  assert.match(res.body.error, /without required userId metadata/);
});

test("Stripe Webhook: Accepts payment_intent.succeeded when both orderId and userId are present", () => {
  const piValid = {
    id: "pi_test_004",
    metadata: { orderId: "order_123", userId: "user_buyer_1" },
  };
  const res = handleStripeWebhookPaymentIntentSucceeded(piValid);
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.success, true);
  assert.strictEqual(res.body.orderId, "order_123");
  assert.strictEqual(res.body.userId, "user_buyer_1");
});

// -----------------------------------------------------------------------------
// 4. Google Play Billing Fail-Closed Backend Configuration Logic
// -----------------------------------------------------------------------------
function verifyGooglePlayBackendConfig(serviceAccountKeyEnv) {
  if (!serviceAccountKeyEnv || serviceAccountKeyEnv.trim() === "") {
    return {
      status: 503,
      body: {
        error: "Google Play Billing backend verification is temporarily unavailable. Please try again later.",
        code: "GOOGLE_PLAY_UNCONFIGURED",
      },
    };
  }
  return { status: 200 };
}

test("Google Play IAP: Fails closed with 503 when backend service account key is unconfigured", () => {
  const resNull = verifyGooglePlayBackendConfig(null);
  assert.strictEqual(resNull.status, 503);
  assert.strictEqual(resNull.body.code, "GOOGLE_PLAY_UNCONFIGURED");

  const resEmpty = verifyGooglePlayBackendConfig("   ");
  assert.strictEqual(resEmpty.status, 503);
  assert.strictEqual(resEmpty.body.code, "GOOGLE_PLAY_UNCONFIGURED");
});

test("Google Play IAP: Allows validation attempt when service account key is configured", () => {
  const res = verifyGooglePlayBackendConfig('{"type": "service_account", "client_email": "play@iam.gserviceaccount.com"}');
  assert.strictEqual(res.status, 200);
});

console.log("================================================================================");
console.log(`TOTAL EDGE FUNCTION TESTS: ${testsPassed + testsFailed} | PASSED: ${testsPassed} | FAILED: ${testsFailed}`);
console.log("================================================================================");

if (testsFailed > 0) {
  process.exit(1);
}
