# Stage 6 — Flutter buyer screens and shopping experience

Scope: Mobile roadmap M1–M5. This work audits and completes the existing Flutter buyer experience rather than rebuilding screens that were already redesigned in earlier implementation phases.

## Existing implementation baseline

- M1 design system: Material 3, centralized `AppDesignSystem`, `MudayBrandTokens`, shared typography/spacing and light/dark theme providers.
- M2 buyer storefront: home screen, category navigation, shop-by-brand, Shop the Latest, promotional banners, recommendations and the floating bottom navigation dock.
- M3 product discovery: product catalogue/grid, search, filters, sorting, category and seller listings, product details, image galleries, reviews/ratings and size guide.
- M4 shopping: cart, live stock validation, checkout/order creation, order history/tracking, wishlist and saved delivery addresses.
- M5 profile/account: profile information, settings, saved payment details, addresses, notifications/preferences and account deletion through the Supabase Edge Function.

## M1 — Core design system

Changes:
- Replaced the dark theme's legacy near-black Material colors with the approved warm Ethiopian-luxe palette: espresso background, warm dark surfaces, champagne primary, muted-teal secondary, copper tertiary and warm borders.
- Updated dark color scheme, app bar, elevated buttons, inputs, icons, cards, snack bars, dialogs, scaffold and divider colors to use the shared design tokens.
- Updated the legacy `appDarkTheme` to use the same espresso background and warm outline tokens.
- Removed the wishlist screen's hardcoded light-theme scaffold background.
- Made section-detail themes resolve to warm dark surfaces and readable text in dark mode.

## M2 — Buyer storefront

Existing code covers the home screen, category navigation, seller/brand spotlight, Shop the Latest, promotional banners and floating navigation. Section-detail navigation now passes the active theme so the section screen does not retain a light-only background in dark mode.

## M3 — Product discovery

Existing code covers the catalogue, search, filters/sorting, seller/category listings, product detail, image gallery, reviews/ratings and size guide. No feature removal was made in this pass.

## M4 — Buyer shopping workflow

Changes:
- Cart item cards and the add-to-cart, added-to-bag and cart-removal sheets now use theme-aware surfaces and text colors rather than hardcoded white/black surfaces.
- Existing live stock validation remains in place.
- Coupon entry remains intentionally unavailable under the current coupon-redemption policy; the UI explains the limitation rather than pretending a discount was applied.
- Product payments remain disabled. The cart communicates the current seller-contact flow; saved payment details are informational and do not imply active card processing.
- Address create/update/default-selection now uses authenticated database RPCs instead of separate client-side update/insert statements.

### Saved-address integrity

Live Supabase migration: `20261217130000_stage6_atomic_address_defaults`.

- Added partial unique index `addresses_one_default_per_user_uidx` to enforce at most one default address per user.
- Added `save_user_address(uuid, jsonb)` and `set_user_default_address(uuid)` SECURITY DEFINER RPCs.
- Both RPCs require `auth.uid()`, serialize changes with a per-user transaction advisory lock, and only operate on rows owned by the authenticated user.
- Anonymous execution is revoked; authenticated execution is granted.
- Flutter `AddressService` now uses the RPCs for create, update and default selection. Delete and single-address reads also explicitly scope to the signed-in user.
- The address provider updates local default flags consistently after successful writes.

Live transactional verification:
- Creating and updating default addresses switches the default without an intermediate no-default state.
- Selecting another default leaves exactly one default address.
- Another user's address is rejected.
- The unique index rejects a second default inserted outside the RPC.
- The test transaction was rolled back; no test addresses remain in the live database.
- Matching automated PostgreSQL integration cases were added to `test/security/db_integration_test.py`.

## M5 — Profile and account

Existing implementation includes personal information, settings, saved payment details, saved addresses, notification preferences and account deletion. Saved card/bank details remain reference-only while product payments are disabled.

## Remaining verification

- [ ] Run Flutter analyze, unit tests, widget tests and integration tests once the user confirms GitHub Actions credits have reset.
- [ ] Test the complete buyer flow on a physical Android device and an iOS simulator/device.
- [ ] Verify light/dark rendering across home, search, product detail, cart, checkout, addresses and profile.
- [ ] Verify screen-reader labels, text scaling, focus order and contrast.
- [ ] Exercise account deletion with a disposable test account and confirm backend records and Auth user are removed.
- [ ] Confirm no regressions in seller/admin screens or messaging after the shared theme changes.

## Verification policy

No GitHub Actions workflow was run for this Stage 6 implementation. The address RPCs and database constraints were tested directly in a rolled-back live database transaction. Full Flutter verification is intentionally deferred until the user's Actions allowance resets.
