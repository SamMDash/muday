# Phase 5 — Next.js storefront and buyer-commerce hardening

**Working branch:** `feat/ethiopian-luxe`  
**Application:** `apps/web` (Next.js)  
**Canonical browser storefront:** `https://app.mudayshop.com` (domain/provider configuration remains separately gated)  
**Backend:** existing Supabase project `rqyudnsguyrelbgznaot`

## Roadmap reconciliation

This is **Phase 5 of the authoritative Muday roadmap** (Phase 0 baseline plus Phases 1–7). It covers Next.js web commerce modernization across buyer, seller and administrator routes. Repository documents named Stage 5–10 are implementation/workstream records, not replacements for the master phase sequence. Do not renumber the roadmap around those files.

Phase 6 is the separate Astro marketing website improvement. Phase 7 is cross-platform quality, integration testing and production release. Neither belongs to Phase 5. Flutter native modernization remains Phase 4; Phase 5 must maintain visual and workflow consistency with that native app without expanding Flutter Web.

## Guardrails

- Flutter remains the Android/iOS application; Next.js owns browser commerce; Astro remains the separate marketing website.
- Preserve Muday's gold-and-black Ethiopian-luxe identity, Ethiopian pattern backgrounds and Tibeb accents.
- Preserve the existing Supabase project, user records and RLS boundaries.
- Keep physical-product card/Stripe/Telebirr payment processing disabled. Seller-direct settlement remains the current product-order model.
- Do not change production domains, Vercel project assignments, production provider settings, or release signing configuration in this phase.
- Work directly on `feat/ethiopian-luxe`; keep `main` untouched.

## Scope

1. Authentication/account: verify callback, redirect, confirmation, password-reset and account-session behavior; harden safe error handling.
2. Discovery: search suggestions, filters, sorting, pagination, product galleries and loading/empty/error/out-of-stock states.
3. Buyer commerce: cart persistence, address ownership/default invariants, idempotent checkout, stock concurrency, order history/tracking/cancellation/returns.
4. Seller/admin handoffs: seller application and approval, product submission/moderation, fulfillment and report workflows.
5. Web quality: responsive browser checks, keyboard/screen-reader semantics, focus, contrast, image delivery and SEO foundations.
6. Preserve consistency with the Phase 4 Flutter app and shared Supabase rules; do not rework Flutter screens here.
7. Verification: run existing web security/checkout tests, typecheck and production build when a permitted environment/Actions allowance is available; perform authenticated staging/browser workflows.

## Implemented in this phase

### Atomic saved-address writes

- Next.js saved-address create/update now calls the existing authenticated `save_user_address(uuid, jsonb)` RPC rather than issuing multiple client-side writes.
- Selecting a default address now calls `set_user_default_address(uuid)`; this preserves the per-user transaction lock and partial unique-index invariant already used by Flutter.
- Checkout now persists the saved delivery address through `save_user_address`, reuses only an address owned by the signed-in user, and logs a persistence failure without falsely treating an already-committed order as failed (which could otherwise encourage a duplicate checkout retry).
- The order's shipping snapshot remains authoritative and is committed independently by `create_order_with_inventory`.

Files:
- `apps/web/app/account/addresses/actions.ts`
- `apps/web/app/checkout/actions.ts`

### Authentication callback consistency and safer reset errors

- Signup confirmation now derives its callback URL through the same canonical-origin helper as login, OAuth and password-reset flows. This keeps production on the app domain and uses the initiating Vercel preview URL for preview deployments.
- Password-reset update failures now return a generic, actionable message while logging only the provider error code; raw auth-provider error messages are no longer exposed in the URL/UI.

Files:
- `apps/web/app/register/actions.ts`
- `apps/web/app/reset-password/actions.ts`

### Seller product moderation and OAuth error handling

- Editing a previously approved or rejected seller listing now resubmits it with `status = 'pending'`; the database moderation trigger clears the prior rejection reason and prevents the changed listing from remaining publicly approved before review.
- The action reads the existing listing status under the authenticated seller ownership filter. Pending listings remain pending; seller-controlled fields cannot set an approved/rejected status.
- OAuth initiation failures now log only the provider error code and return a generic actionable message rather than exposing raw provider details in a redirect URL.

Files:
- `apps/web/app/seller/dashboard/products/actions.ts`
- `apps/web/app/login/actions.ts`
- `test/security/web_auth_flow_test.mjs`

### Seller application and review submission hardening

- Seller signup now uses the same canonical site-origin helper as the other auth flows; it no longer trusts the incoming request `Origin` header to build the email confirmation callback.
- Seller signup failures log only the auth error code and return a generic message. The confirmation landing URL no longer includes the seller's email address in its query string.
- Product review submission validates the product UUID, constrains the return slug to a safe path segment, and returns a generic database failure message while logging only the database error code.

Files:
- `apps/web/app/seller/apply/actions.ts`
- `apps/web/app/product/[id]/review-actions.ts`
- `test/security/web_auth_flow_test.mjs`

### Buyer order cancellation inventory semantics

- Reviewed the buyer cancellation action against the database trigger chain rather than replacing it with an unverified RPC.
- A buyer can update only their own pending order. The `cancel_pending_order_fulfillments` trigger cascades cancellation to its pending reserved seller fulfillments; the fulfillment cancellation trigger releases stock and reservation-ledger entries exactly once.
- The latest cancellation migration preserves NULL/unlimited stock and supports legacy product identifiers (`product_id`, `id`, and UUID-valued `product`). The existing server action is therefore aligned with the current atomic database implementation; no duplicate client-side stock adjustment was added.

Files:
- `apps/web/app/orders/actions.ts`
- `supabase/migrations/20261216061234_secure_order_creation_and_atomic_inventory_reservation.sql`
- `supabase/migrations/20261222214521_preserve_unlimited_stock_on_legacy_cancellation.sql`
- `supabase/migrations/20261222214642_support_legacy_product_ids_in_returns_and_cancellation.sql`

### Catalogue filter correctness

- Search results now apply the same minimum/maximum ETB price filters as the all-products and category listings; the filter state is retained when paging through search results.
- Shared price-query parsing rejects `NaN` and infinite values before they reach PostgREST filters.
- Pagination preserves an explicit zero minimum/maximum instead of silently dropping it.

Files:
- `apps/web/lib/catalogue.ts`
- `apps/web/app/search/page.tsx`
- `apps/web/app/products/page.tsx`
- `apps/web/app/products/[category]/page.tsx`

## Acceptance checklist

- [ ] OAuth Google/Apple, email confirmation, password reset and callback flows pass against configured staging provider settings.
- [ ] Search suggestions, filters, sorting, pagination and product gallery work in a real browser.
- [ ] Loading, empty, error and out-of-stock states are checked with representative data.
- [ ] Concurrent stock reservation and idempotent retry are verified in a disposable/staging database.
- [ ] Buyer order lifecycle is tested with separate buyer and seller accounts.
- [ ] Saved-address ownership/default behavior and address-persistence failure messaging are tested.
- [ ] Seller application, approval, product moderation, fulfillment, returns and analytics are exercised end-to-end.
- [ ] Desktop/tablet/mobile browser and keyboard/screen-reader/contrast checks are completed.
- [ ] Image delivery, caching and Core Web Vitals are reviewed on a verified deployment.
- [ ] Node checkout/security tests, Next.js typecheck and production build pass.
- [ ] No product-payment flag is enabled; no production domain/provider/release configuration is changed.

## Phase boundaries

- **Phase 6 (not part of this phase):** Astro marketing website brand/editorial content, homepage/category/seller conversion, legal/support content, SEO, accessibility and performance.
- **Phase 7 (not part of this phase):** full cross-platform automated/browser/security verification, physical-device/TestFlight/release builds, deployment, monitoring, backups and final release readiness.

## Verification boundary

The address RPCs were inspected in source and the Next.js actions were updated to call their atomic interfaces. This remote GitHub-only workflow has not run Node tests, TypeScript checks, a Next.js production build, browser automation or staging buyer/seller flows. Do not describe Phase 5 as complete until those checks pass.

Phase 4's Flutter analyzer/tests/native builds and Android/iOS accessibility/device review also remain open in `docs/phase4-flutter-ui-ux-modernization.md`; Phase 5 implementation can proceed without falsely closing those gates.

## Progress

- [x] Review the repository roadmap, Phase 1–4 records, original Stages 5–10, architecture, payment and release constraints.
- [x] Record Phase 5 scope and safety guardrails.
- [x] Route Next.js address create/update/default selection through atomic Supabase RPCs.
- [x] Route checkout address persistence through the atomic RPC and avoid duplicate-order retry ambiguity.
- [x] Apply ETB price filters consistently on search results and validate numeric query parameters.
- [x] Use the canonical site-origin helper for signup confirmation and avoid exposing raw password-reset provider errors.
- [x] Align the Phase 5 record with the authoritative seven-phase roadmap and keep Astro marketing work (Phase 6) and release gates (Phase 7) separate.
- [ ] Continue full Next.js route/action/component audit and remediation.
- [ ] Add/extend focused regression tests for the web workflows.
- [ ] Run permitted automated verification and authenticated browser/device-independent acceptance checks.
