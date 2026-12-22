# Phase 2 — Commerce and payment integrity

**Started:** 2026-12-23  
**Working branch:** `feat/ethiopian-luxe`  
**Supabase project:** existing project `rqyudnsguyrelbgznaot`

## Guardrails

- Keep buyer membership purchases on Apple App Store / Google Play Billing.
- Keep physical-product payments in seller-direct mode.
- Stripe product payments remain disabled. Do not enable them until the merchant-of-record, seller payout, refund, dispute, chargeback, commission, and settlement model is approved and tested.
- Telebirr remains disabled until its signed callback, amount/currency binding, idempotency, and reconciliation implementation is complete.
- Do not alter production user/order data or existing payment configuration as part of this remediation.

## Initial audit findings

The live database already contains the earlier subscription lifecycle, Stripe reconciliation, atomic inventory reservation, seller fulfillment, return/restock ledger, and settlement migrations. The live Apple and Google webhook functions are active and use cryptographic/authoritative provider verification. Product payments are still gated off.

Two defects remained in the dormant Stripe fulfillment path:

1. **Double inventory deduction:** current checkout decrements product stock in `protect_order_insert()` and sets `orders.inventory_reserved = true`. The old `fulfill_order()` decremented the same stock again after Stripe payment succeeded. This could incorrectly reduce stock twice and cause valid payments to enter reconciliation or fail fulfillment.
2. **Wrong product identifier source:** checkout snapshots store the UUID in `product_id` (and `id`) while the `product` field can contain a route such as `/product/<slug>`. The old `fulfill_order()` cast `product` directly to UUID, which fails for current order snapshots.
3. **Card-order creation mismatch:** the current database checkout path deliberately accepts only `direct` orders, while the dormant Stripe hosted-checkout action rejects any order not already marked `card`. No approved server-side card-order creation path bridges those states. This is a separate activation blocker, and remains intentionally unresolved while the merchant-of-record and seller-payout model is undecided.

## Fix applied

Migration:
`supabase/migrations/20261222213523_fix_stripe_fulfillment_inventory_reservation.sql`

The replacement `fulfill_order()` now:

- Reuses stock already reserved at checkout instead of deducting it a second time.
- Reads product identifiers in compatibility order: `product_id`, `id`, then legacy `product` only when it is a UUID.
- Validates product IDs and positive quantities before a legacy reservation.
- For legacy orders with no inventory reservation, reserves stock once during fulfillment and records the reservation ledger so later cancellation/delivery follows the same release/consume path.
- Preserves order ownership, PaymentIntent binding, amount/currency checks, cancelled-order rejection, row locking, and idempotent same-PaymentIntent replay.
- Does not change payment feature flags, create a payment, or enable Stripe.

## Live verification

- Migration applied successfully to the existing Supabase project.
- Queried the deployed function definition and confirmed the product-ID fallback and reservation guard are present.
- Verified `anon` and `authenticated` cannot execute `fulfill_order()`; the existing privileged-only execution boundary remains intact.
- No live order or stock rows were modified by this migration.
- Added Flutter source-regression tests covering the reservation guard, canonical product-ID precedence, legacy ledger creation, and concurrent webhook idempotency in `test/security/stage3_commerce_integrity_test.dart`; execution is deferred to the later manual GitHub Actions run.
- Added migration `supabase/migrations/20261222213748_serialize_stripe_webhook_event_processing.sql`: duplicate deliveries for one Stripe event ID now serialize on a transaction-scoped advisory lock before the processed-event lookup, preventing concurrent duplicate fulfillment attempts. The event insert also safely handles a conflict.
- Supabase advisors were rerun: no new security, performance, or health findings appeared. Existing warnings remain the previously audited 18 authenticated `SECURITY DEFINER` RPCs and plan-limited leaked-password protection.
- End-to-end Stripe test transactions were not run because product payments are disabled and merchant settlement is not approved.

## Remaining release verification (not implementation tasks)

- Run the committed Flutter regression suite and full Flutter analysis through GitHub Actions.
- Run the Next.js typecheck, lint, and production build through GitHub Actions.
- Run database-level integration tests for reserved and legacy fulfillment, duplicate webhook/reconciliation races, cancellation, delivery, and partial returns.
- Validate Apple/Google membership restore and webhook replay in sandbox/test tracks when developer accounts and test credentials are available.
- Complete provider sandbox and real-device testing before any production payment activation.

The Phase 2 implementation and migration reconciliation are complete on the working branch. The checks above are deliberately deferred because the user cannot run local tests now and wants verification through GitHub Actions later.

## Release gate

Phase 2 implementation completion does not mean payment activation approval. Do not enable Stripe or Telebirr until automated tests and provider sandbox flows pass, and the merchant-of-record, seller payout, refunds, disputes, chargebacks, commission, and settlement model is approved. This work does not change the current direct seller-settlement model.

## Further hardening — reconciliation and returns

Migration:
`supabase/migrations/20261222214237_harden_stripe_reconciliation_and_return_restock.sql`

The live `reconcile_stripe_payment()` previously substituted the order's total/currency when reconciliation evidence omitted the provider amount or currency. It also did not require the reconciliation record's stored order/user binding to match the requested target. The replacement now:

- Accepts only pending `payment_intent.succeeded` records with a PaymentIntent-shaped ID, explicit positive amount, and explicit currency.
- Requires the record's stored order and purchaser IDs to match the requested target.
- Verifies purchaser ownership, exact amount, and currency before fulfillment; it never invents missing provider evidence.
- Rejects a processed event ID already bound to a different order, PaymentIntent, amount, or currency.
- Keeps already-reconciled retries idempotent only for the same original order/user binding.

The same migration fixes a return-restocking gap: the old function could increase product stock even when no original reservation-ledger row existed. The replacement locks and validates the consumed reservation before any stock increment, rejects missing or over-consumed ledger entries for manual review, and preserves `NULL` stock as unlimited instead of converting it into a finite stock count. Return item payloads are validated again at restock time.

The migration was applied successfully to the existing Supabase project. The deployed definitions of both functions were queried immediately afterward and confirmed to contain the new guards. No order, return, or product stock rows were changed. Regression assertions were added to the existing commerce integrity test file; execution remains deferred to GitHub Actions.

### Stripe retry safety and cancellation accounting

The dormant `supabase/functions/stripe-payment/index.ts` also had a duplicate-charge risk: if an existing PaymentIntent was already `succeeded` (or was still processing) while the order webhook update was delayed, a retry could create another PaymentIntent. It also treated a provider retrieval failure as permission to create a replacement.

The function now:
- Reuses only a matching PaymentIntent in a resumable state.
- Creates a replacement only after Stripe authoritatively reports the previous PaymentIntent as `canceled`.
- Fails closed if the existing PaymentIntent cannot be retrieved or its order/user/amount/currency binding differs.
- Blocks new attempts while a previous intent is succeeded, processing, requires capture, or otherwise not canceled.
- Requires mobile `confirm-payment` to use the exact PaymentIntent ID saved on that order, in addition to the existing Stripe metadata, amount, currency, and success-status checks.

Migration:
`supabase/migrations/20261222214521_preserve_unlimited_stock_on_legacy_cancellation.sql`

The cancellation-release trigger previously converted `count_in_stock IS NULL` into a finite quantity when restoring stock, in both ledger and legacy fallback paths. The replacement preserves NULL as unlimited stock while still releasing finite reservations once.

The Stripe payment Edge Function is present in the repository but is not currently listed among the active deployed Supabase Edge Functions. Product payments remain disabled; no payment provider was called and no PaymentIntent or Checkout Session was created during this audit.

### Legacy product snapshot compatibility

Migration:
`supabase/migrations/20261222214642_support_legacy_product_ids_in_returns_and_cancellation.sql`

The return-eligibility calculation and legacy cancellation fallback now recognize product UUIDs in `product_id`, `id`, or the legacy `product` field. Route/slug values in `product` are not treated as UUIDs. This keeps older order snapshots from silently failing return eligibility or missing a cancellation stock release when no reservation ledger exists. The cancellation path continues to preserve NULL unlimited-stock semantics.

### Final checkout and payment-event consistency

Migrations:
- `supabase/migrations/20261222215335_allow_unlimited_stock_checkout.sql`
- `supabase/migrations/20261222215423_serialize_manual_stripe_reconciliation.sql`

Checkout now consistently treats `products.count_in_stock IS NULL` as unlimited: it does not reject such a product as out of stock and does not convert its stock value to zero/negative during reservation. Finite stock remains row-locked, validated, and decremented in the same checkout transaction.

Manual reconciliation now takes the same transaction-scoped advisory lock keyed by Stripe event ID as webhook fulfillment. This closes the race where a webhook and manual reconciliation could otherwise observe an event as unprocessed simultaneously. The webhook RPC also rejects an already-recorded event ID if the order, PaymentIntent, event type, amount, or currency differs from the original ledger binding.

The dormant hosted Checkout Session path now fails closed when an existing session cannot be retrieved or is in an unresolved state. A replacement is permitted only after Stripe reports the previous session as expired; open sessions are reused and completed/paid sessions are blocked.

### Provider deployment state

The linked Supabase project currently lists `telebirr-webhook` as ACTIVE, but the deployed function source was retrieved and verified to return HTTP 410 with `payment_method_disabled`; it does not mark orders or memberships paid. Its `verify_jwt` setting is also true. The repository and deployed source match. This is a disabled tombstone endpoint, not an enabled Telebirr payment integration.

The linked project does not list a Stripe payment Edge Function among its active functions. Stripe product payment code remains dormant in the repository and blocked by the database order-creation guard. No payment provider calls, live payments, or order mutations were performed.

## Phase 2 implementation completion

The planned code/database hardening work for checkout inventory, fulfillment reservations, cancellation, delivery, return/restock accounting, Stripe retry safety, webhook concurrency, and manual reconciliation has been implemented on the working branch and applied to the linked Supabase project where applicable.

**Release verification is still outstanding:** GitHub Actions execution, Flutter/Next.js automated checks, provider sandbox testing, and a real-device regression pass have not been completed. This phase is implementation-complete but is not a production payment activation approval. Stripe and Telebirr must remain disabled until the separate seller-settlement/merchant-of-record design and provider validation are approved.

The final audit also found and fixed two edge cases: checkout now reserves finite inventory only while preserving `NULL` unlimited stock, and legacy return snapshots ignore empty `product_id`/`id` fields before falling back to the next available UUID field. Added indexes cover return fulfillment/order lookups and reconciliation actor foreign-key lookups. These changes are included in the regression test suite.

### Final database and migration reconciliation

The nine Phase 2 migrations are now present in both the repository and the live Supabase migration history with matching versioned filenames. The deployed definitions were queried after application; the checkout NULL-stock guard, finite-stock-only decrement, manual-reconciliation advisory lock, webhook event-binding guard, return ledger guard, and legacy cancellation identifier fallback were all confirmed present.

The final Supabase advisor run reports all security, performance, and health checks completed. Phase 2-specific unindexed foreign-key findings were reduced from 15 to 12 after adding the return/reconciliation indexes. Remaining advisor findings are documented and not silently suppressed: 18 authenticated-callable SECURITY DEFINER RPCs previously audited for caller authorization, six intentionally server-managed RLS/no-policy tables, plan-limited leaked-password protection, and unrelated unindexed/unused-index notices.

The new/updated RPC execution grants were checked: Stripe fulfillment, webhook, reconciliation, and reconciliation-recording RPCs remain service-role-only; buyer return requests and seller/admin return review/restock remain authenticated and enforce ownership/role checks inside the function; direct-settlement confirmation remains seller/admin-gated. No grants were broadened to `anon`.
