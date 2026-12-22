# MUDAY payment architecture and release configuration

## Current release behavior

MUDAY has two separate payment domains. They must never be mixed.

### Buyer registration membership

The buyer registration membership unlocks the full buyer experience. The current product implementation is an **annual auto-renewing subscription**, not a one-time lifetime purchase.

- iOS: Apple StoreKit / App Store In-App Purchase.
- Android: Google Play Billing.
- Server verification: `validate-iap-receipt`.
- Lifecycle updates: `apple-iap-webhook` and `google-play-webhook`.
- Entitlement source of truth: `public.buyer_subscriptions`, synchronized to `public.buyer_profiles` by privileged database functions.
- Restore purchases: supported through the mobile purchase stream and verified against the signed-in MUDAY account.
- Web access: Next.js checks the same `has_active_membership` database entitlement. Buyers without an active membership can browse public catalogue pages, but checkout, orders, and wishlist features direct them to complete or restore membership in the mobile app.

Current product identifiers accepted by the code:

- `com.hibir.zemen.membership_yearly` (recommended canonical identifier for the existing app bundle/package).
- `muday_membership_yearly` (legacy compatibility identifier).

The server currently allowlists `com.mudayshop.app` and `com.mudayshop.app.debug`, while retaining `com.hibir.zemen` and `com.hibir.zemen.debug` for legacy installations. Do not change published bundle/package identifiers without planning a store migration.

### Physical product orders

Buyers and sellers arrange product payment directly with one another in the current release. MUDAY records the order but does not collect, process, or attest to product payment.

- The order is created as `is_paid = false` and `status = pending`.
- The payment method is recorded as `direct`.
- The mobile app does not offer online card checkout while the feature flag is off.
- The web checkout likewise defaults to direct seller-arranged payment.
- Database triggers prevent client applications from changing paid state or granting buyer membership. Only privileged server-side verification functions can change those fields.

## Product-payment integration (implemented, disabled)

Stripe remains in the codebase as the optional product-payment provider. It is not used for the buyer registration membership.

- Flutter mobile: Stripe PaymentSheet backed by a server-created PaymentIntent.
- Next.js web: Stripe-hosted Checkout Session.
- Both paths bind the provider transaction to a real order ID and authenticated MUDAY user.
- The Stripe webhook verifies the signature and uses the database fulfillment RPC to validate the order, amount, currency, ownership, inventory, and duplicate-event state.
- Webhook processing remains available when new product-payment attempts are disabled, so an already-created transaction can still be reconciled.

**Marketplace settlement limitation:** this Stripe path collects a card payment for the MUDAY order and marks the order paid, but it does not yet onboard sellers to Stripe Connect or transfer proceeds to seller accounts. It is therefore not ready to be enabled as a production marketplace settlement system. Before activation, MUDAY must choose its merchant-of-record and seller-payout model, including refunds, disputes, chargebacks, commissions, and settlement timing.

**Additional checkout integration gate:** the current database order-creation path intentionally creates `direct` orders only, while the dormant Stripe Checkout action expects an order whose payment method is `card`. This means the Stripe path is not currently end-to-end activatable even apart from the seller-payout limitation. Keep both Stripe feature flags disabled until a reviewed server-side card-order creation flow and its inventory/payment regression tests are implemented.

### Feature flags

All flags default to disabled.

| Surface | Flag | Default |
|---|---|---|
| Supabase Edge Functions | `PRODUCT_PAYMENTS_ENABLED` | `false` |
| Flutter build | `PRODUCT_PAYMENTS_ENABLED` | `false` |
| Flutter build | `STRIPE_ENABLED` | `false` |
| Next.js server | `PRODUCT_PAYMENTS_ENABLED` | `false` |
| Next.js server | `STRIPE_ENABLED` | `false` |

Do not enable product payments until merchant onboarding, settlement, refunds, support operations, product currency configuration, and end-to-end testing are complete.

### Stripe configuration placeholders

Supabase Edge Function secrets (server-side only):

- `STRIPE_SECRET_KEY` = `sk_test_...` for sandbox or `sk_live_...` for production.
- `STRIPE_WEBHOOK_SECRET` = `whsec_...`.
- `PRODUCT_PAYMENTS_ENABLED` = `false` until launch.
- `APP_BASE_URL` = the canonical public MUDAY web origin, e.g. `https://app.mudayshop.com`.

Flutter build-time defines (publishable key only; never put the secret key in the app):

```sh
flutter build appbundle \
  --dart-define=PRODUCT_PAYMENTS_ENABLED=false \
  --dart-define=STRIPE_ENABLED=false
```

When deliberately enabling a tested Stripe environment in the future:

```sh
flutter build appbundle \
  --dart-define=PRODUCT_PAYMENTS_ENABLED=true \
  --dart-define=STRIPE_ENABLED=true \
  --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_REPLACE_ME
```

The server-side `PRODUCT_PAYMENTS_ENABLED` flag must also be explicitly enabled. Client flags alone cannot enable payment processing.

Next.js server environment variables:

```env
PRODUCT_PAYMENTS_ENABLED=false
STRIPE_ENABLED=false
```

The web checkout uses Stripe-hosted Checkout and therefore does not require the Stripe secret key in the browser.

Stripe currently supports these product-order currencies in this implementation: USD, EUR, GBP, and CAD. The code intentionally does not silently convert ETB or invent an exchange rate. An order priced in an unsupported currency cannot use Stripe card checkout.

## Merchant eligibility warning

Stripe's official global availability list does not currently list Ethiopia. A business registered in Ethiopia should not assume it can open a Stripe merchant account. Stripe's cross-country account guidance requires a genuine legal entity, tax ID, physical location, phone, website, and eligible bank account in the supported country. Do not use an inaccurate country, address, or nominee identity to bypass onboarding. Check the current official rules before enabling the integration.

Official references:

- Stripe global availability: https://stripe.com/global
- Stripe requirements for an account in another country: https://support.stripe.com/questions/requirements-to-open-a-stripe-account-in-another-country

2Checkout / Verifone is a possible alternative to assess because its merchant FAQ states that physical goods are supported. That does **not** confirm that a specific Ethiopian entity will be accepted or can settle funds to its intended bank account. Obtain written onboarding and settlement confirmation before replacing or activating a gateway.

- 2Checkout merchant FAQ: https://www.2checkout.com/merchant-support/faq/
- 2Checkout supported countries: https://www.2checkout.com/checkout/

## Apple App Store setup

1. In App Store Connect, create an auto-renewable subscription group for buyer membership.
2. Create the annual subscription using the canonical product identifier above, or update the server allowlist and app configuration together if choosing a different identifier.
3. Configure the localized price and subscription terms in App Store Connect. The app displays the store-returned localized price; it does not invent a fallback price.
4. Configure App Store Server Notifications V2 to POST to:
   `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/apple-iap-webhook`
5. Configure both Sandbox and Production notification environments.
6. Store `APPLE_IAP_SHARED_SECRET` as a Supabase Edge Function secret only if legacy StoreKit 1 receipt verification is still needed. StoreKit 2 signed transaction verification is preferred.
7. Test purchase, renewal, cancellation, billing retry/grace period, expiration, refund/revocation, and restore on sandbox accounts.

## Google Play setup

1. In Play Console, create the annual buyer membership subscription with the product ID above.
2. Grant the Google service account the minimum Play Console permissions needed to read and acknowledge subscriptions.
3. Enable the Google Play Android Developer API for the service account's cloud project.
4. Configure Real-time Developer Notifications (RTDN) to a Pub/Sub topic.
5. Configure authenticated Pub/Sub push delivery to:
   `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/google-play-webhook`
6. Set the exact expected push audience and service-account email as Supabase secrets.
7. Store the service account JSON as `GOOGLE_SERVICE_ACCOUNT_KEY` in Supabase secrets. Never commit it or embed it in Flutter.
8. Add license testers and verify purchase, acknowledgement, renewal, cancellation, grace period, hold, expiration, refund/revocation, and restore.

## Supabase function secrets

Configure these in the Supabase project, not in source control:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `ENVIRONMENT` = `production` or `development` (development is normalized to the sandbox subscription environment).
- `APPLE_IAP_SHARED_SECRET` (legacy receipt fallback only).
- `GOOGLE_SERVICE_ACCOUNT_KEY` (JSON service-account credentials).
- `GOOGLE_PUBSUB_AUDIENCE` (exact webhook URL/audience).
- `GOOGLE_PUBSUB_SERVICE_ACCOUNT_EMAIL` (expected OIDC principal).
- `PRODUCT_PAYMENTS_ENABLED` = `false`.
- `STRIPE_ENABLED` = `false`.
- `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, and `APP_BASE_URL` are placeholders until product payments are activated.

## Deploy and test

Deploy the Edge Functions after applying all database migrations:

- `validate-iap-receipt`
- `apple-iap-webhook`
- `google-play-webhook`
- `stripe-payment`

The migrations `20261213000002_scope_membership_rpc.sql`, `20261213000003_allow_direct_settlement_fulfillment.sql`, `20261213000004_add_payment_method_to_seller_fulfillment_view.sql`, and `20261213000005_payment_state_server_only.sql` must be applied before release. They protect paid-order and membership state, scope membership checks to the authenticated account, allow sellers to process direct-settlement orders without falsely marking them paid, and expose the payment method safely to seller fulfillment views.

Before any store release, test on real iOS and Android store sandbox/test tracks. Source-level checks alone do not prove store verification, signing, webhooks, settlement, or app-store review readiness.

## Source-level verification

The branch includes a manually triggered GitHub Actions workflow named **Verify MUDAY**. Run it from the Actions tab on the feature branch after a coherent implementation phase is complete. It can run:

- The Flutter unit/widget test suite (`flutter test`).
- The Next.js TypeScript check (`npm run typecheck` in `apps/web`).

The workflow is intentionally not triggered by ordinary pushes, so incremental implementation commits do not create repeated CI runs. A successful run verifies compilation/type-level and automated test behavior only; it does not replace Supabase migration validation, Apple/Google store sandbox transactions, webhook delivery tests, or payment-provider merchant onboarding.

## Commerce payment and inventory release gates

- Product checkout currently supports seller-direct settlement only. The database rejects online/card order creation.
- `products.count_in_stock IS NULL` represents unlimited stock. Checkout, cancellation, delivery, and return-restock logic preserve that meaning; only finite stock is decremented/restored.
- Stripe webhook/manual reconciliation is event-ID serialized and verifies immutable order, purchaser, PaymentIntent, amount, and currency bindings. The hosted checkout retry path fails closed unless the previous session is confirmed expired.
- Telebirr webhook remains a disabled HTTP 410 endpoint. The live Supabase function was inspected and matches the repository's disabled implementation.
- Do not enable Stripe or Telebirr based on source-level completion alone. Merchant-of-record, seller payout, refunds, disputes, chargebacks, commission, settlement/reconciliation design, provider sandbox tests, and automated CI verification remain release gates.
