# Phase 4 — Flutter native UI/UX modernization

**Working branch:** `feat/ethiopian-luxe`  
**Platform boundary:** Flutter is the native Android/iOS application. Next.js remains the browser storefront. Do not expand Flutter Web as part of this phase.

## Design guardrails

- Preserve Muday's approved gold-and-black / Ethiopian-luxe identity.
- Keep the Ethiopian pattern background artwork and Tibeb accents; do not remove or replace them with generic gradients.
- Keep the shared `AppDesignSystem` and `MudayBrandTokens` as the design-token source of truth.
- Preserve existing commerce, authentication, moderation and payment rules. This phase changes presentation and interaction quality, not business policy.
- Maintain readable light and dark themes; do not regress the warm ivory and espresso palettes.

## Scope

1. Audit every native screen and shared component for inconsistent visual treatment, fixed-width overflow, weak hierarchy, inaccessible controls and avoidable interaction friction.
2. Refine the buyer journey: storefront/home, category and product discovery, search/filtering, product details, cart, checkout, orders/tracking, wishlist and profile.
3. Modernize seller workflows: dashboard, product management, orders, analytics and seller profile.
4. Modernize administrator workflows: seller approvals, user/role management, catalogue moderation, reports, audit trail and operational health.
5. Improve phone/tablet layouts, dynamic text scaling, screen-reader semantics, focus order, touch targets and reduced-motion behavior.
6. Reduce unnecessary rebuilds, layout work and image-loading jank without changing data contracts.

## Implemented refinements to date

- Seller approval summary metrics now adapt to available width: three columns on wide layouts, two columns on typical phone/tablet widths, and one column on very narrow viewports. This avoids compressing three metric cards into unreadable phone-width tiles.
- Each approval metric exposes a concise combined screen-reader announcement (for example, “Pending: 4”) instead of forcing assistive-technology users to navigate the decorative icon and duplicated visual text separately.
- The native storefront search header's notification action now has a 44×44 logical-pixel target, with zero vertical inner padding so existing 44–46 pixel header variants do not clip or overflow.
- The buyer profile shortcut grid now switches from two columns to a single full-width row below 520 logical pixels, keeping labels and tap areas usable on narrow phones and split-screen layouts.
- Mobile checkout line-item names are now capped at two lines with ellipsis, preventing long product titles from squeezing the quantity and price columns on narrow devices.
- The add-product publishing overlay now sizes to the available phone width, and its Drafts/Save/Publish actions stack below 420 logical pixels so the primary publishing action remains full-width and readable.
- Cart item cards now reduce the product-image footprint on very narrow phones and wrap quantity/action groups instead of forcing them into one horizontal row. Quantity controls meet a 44×44 logical-pixel target and expose explicit decrease/increase labels to assistive technology.
- Seller dashboard quick-stat cards now expose one concise screen-reader announcement combining each metric label and value; decorative iconography is hidden from assistive technology to avoid redundant or misleading announcements.
- Saved-address and payment-method list headers now wrap their title and primary action rather than forcing both into one row on narrow layouts.
- Saved-address forms now stack City/Region and Postal Code/Country pairs below 420 logical pixels instead of compressing required fields into narrow columns.
- The seller profile editor stacks its City/Region fields on compact widths and stacks the specialty input/action below 360 logical pixels; desktop layouts retain their side-by-side form controls.
- Order tracking now constrains long carrier/tracking identifiers to a two-line selectable region, preventing a long tracking code from pushing the package ledger beyond the phone viewport.
- Seller shipment status choices now wrap naturally instead of squeezing multiple long fulfillment actions into a single phone-width row.
- Operational-health metrics now wrap long values, expose a single label/value announcement to screen readers, and avoid duplicated semantic text.
- Audit-trail detail labels tighten on very small phones while keeping their values selectable.
- Administrator audit-trail and crash-report detail dialogs now constrain their widths to the available viewport while preserving their desktop maximums, so long diagnostic metadata can be inspected on phones without horizontal overflow.
- Inventory-adjustment, product-approval and product-rejection dialogs in the admin dashboard now use viewport-aware widths instead of fixed 400–450 pixel content widths.
- Cart wishlist and remove actions now also meet a 44×44 logical-pixel touch target.
- The administrator content-report review dialog now sizes itself to the available viewport (up to its existing 560-pixel desktop maximum), and its detail-label column tightens on narrow screens so long report metadata remains readable without forcing a fixed-width dialog.
- No database, payment, auth or seller-approval business logic was changed.

## Acceptance criteria

- No horizontal overflow at 320, 360, 390, 600, 768, 900 and 1280 logical-pixel widths across representative buyer, seller and admin screens.
- Buyer, seller and admin flows retain consistent typography, spacing, surfaces, controls and status treatments.
- Light and dark modes remain legible and coherent; Ethiopian patterns remain visible as intentional heritage accents.
- Interactive controls have accessible labels, adequate touch targets and visible focus; text scaling does not clip critical actions.
- Reduced-motion preferences are respected and transitions remain purposeful.
- Flutter analyzer, unit/widget tests and native builds pass. Physical Android and iOS review remains required before release.

## Verification boundary

Phase 3 implementation is complete on this branch and its Vercel preview for the documentation commit reached READY. Phase 3 still has external release gates (hosted Supabase email/OAuth settings, Firebase/APNs credentials, Android domain association and real-device authentication/push tests); these do not block starting this native UI/UX phase.

Flutter analyzer/tests and physical-device checks are not claimed as passed by the remote GitHub-only workflow. The user's GitHub Actions allowance was previously exhausted, so verification must be reported honestly and run when the allowance is available. The latest available web Preview, built from commit `e4057bb`, reached `READY`; the homepage plus `/products`, `/search`, `/login`, `/register`, `/cart`, `/wishlist` and `/seller` returned HTTP 200. `/account`, `/orders` and `/checkout` correctly resolved to the login route while unauthenticated. These are Next.js web checks only; they do not execute the native Flutter UI. A further deployment request was refused by Vercel's 100-deployments-per-day API limit, so no new deployment was created for the later native-only changes.


The repository's `Verify MUDAY` workflow is manual-dispatch only; it does not run on pushes. It covers Flutter analysis/tests and a Next.js production build, but no run has been dispatched for this phase. The latest commit status reports a Vercel `build-rate-limit` failure. A preceding deployment for commit `20266b8` was also returned as `BLOCKED` by Vercel team configuration before build execution, with no build events. These are Vercel deployment gates, not Flutter test results. Do not mark analyzer/tests/native builds or the full viewport matrix complete until they are actually run.

## Progress

- [x] Confirm Phase 3 preview deployment reached READY.
- [x] Record Phase 4 scope and design guardrails.
- [x] Make the first admin responsive-layout improvement.
- [x] Add accessible metric announcements and improve the native search-header notification touch target.
- [ ] Continue the full screen-by-screen audit and remediation.
- [ ] Run analyzer, tests and native builds.
- [ ] Complete Android/iOS visual, accessibility and interaction review.
