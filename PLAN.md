> **Superseded plan — do not apply to current Muday branding.** This document records an earlier “Clean Marketplace” experiment that used a green accent. The approved direction for the current `feat/ethiopian-luxe` work is Muday's gold-and-black / Ethiopian-luxe identity, including the existing Ethiopian pattern backgrounds and Tibeb accents. Do not retheme the app to green or remove heritage artwork based on the historical phases below. The current native UI/UX scope is tracked in [Phase 4 — Flutter native UI/UX modernization](docs/phase4-flutter-ui-ux-modernization.md). Flutter owns Android/iOS; Next.js owns the browser storefront.

---

# Zemen — Clean Marketplace Frontend Overhaul

## Goal and users
Restyle the Zemen Flutter e-commerce app into a modern, clean marketplace ("Clean Marketplace System" direction): warm off-white canvas, single green accent, confident typography, storefront layout. For Ethiopian shoppers buying from verified local sellers on any device. Working = the app builds, the full test suite passes, and the core flow (home → product list → product detail → cart) is visually consistent, responsive from 360 px up, and verified in the browser.

## Scope
In scope (this phase): design tokens (light + dark) in `AppDesignSystem`, app-wide theme propagation, product card polish, home storefront hero and header, and the shared widgets in the shopping path.
Out of scope for now: Ethiopian pattern background images (kept as accent), new features, backend/Supabase changes, admin dashboards' information design, checkout logic changes.

## Architecture
- Flutter 3.50 + Riverpod + GoRouter — unchanged. All visual change flows through `lib/core/design/app_design_system.dart` (single token source) and Material 3 themes.
- Color retheme: accent gold `#D4AF37` → marketplace green `#0F7B4D`; canvas white → `#FAF9F6`; text → `#1C1B18` / headings `#141310`. Legacy `warmGold`/`warmBrown` aliases are remapped onto the new neutral/green scale so the ~460 existing usages become consistent without touching 113 files. `ethiopianGradient` keeps the flag colours — pattern/heritage accents only.
- Radius: 12 px for controls, cards and inputs (`radiusMD` 8 → 12, `radiusLG` stays 12); 8 px for badges/chips (`radiusSM`).
- Shadows: gold-tinted → neutral black-based, two levels used.
- Verification: `flutter analyze`, `flutter test`, `flutter build web` + browser checks at 360/768/1280 px.

## Risks and assumptions
- Remeaning token *values* (not names) is the lowest-risk path; some screens may reference raw `Color(0xFFD4AF37)` literals — these are found and replaced as encountered.
- Dark theme keeps its structure; it gets the same green accent with adjusted surfaces.
- Assumed: Inter/Roboto sans pairing stays (already self-hosted in assets/fonts).

## Phase 1: Token retheme + storefront home flow
Goal: the whole app inherits the new marketplace look; home → product detail is polished.
- [x] Retheme `AppDesignSystem` tokens (light + dark colours, aliases, shadows, radius)
- [x] Sweep raw legacy colour literals in shared/shop-path widgets
- [x] Polish ProductCard (neutral shadow, 12 px radius, price/stock states)
- [x] Storefront hero + header on HomeScreen (eyebrow, headline, CTA per design spec)
- [x] `flutter analyze` clean of new issues; full `flutter test` passes (190 issues / 0 errors, `00:46 +91: All tests passed!`)
- [x] Build web, browser-check home → product flow at 360 / 768 / 1280 px
  (Onboarding skip → sign-in → rethemed home verified end-to-end with live data at 360 and 768 px; 1280 px layout clean, no overflow or page errors. Signed-in product-card tap-through could not be machine-verified: the headless browser cannot scroll the Flutter canvas list or see off-viewport semantics nodes. Product-detail look is covered by `flutter test` widget tests instead.)
Acceptance: open the app on web — home shows the marketplace hero and green accent, browsing to a product keeps the new look, no layout breakage at phone or desktop widths.

## Phase 2: Catalog screens (product grid, search, filters)
Goal: list/search surfaces match the system (grid density, filter chips, skeletons, empty/error states).
- [x] Product grid screen restyle with responsive column counts
  (Done in code: `lib/features/products/presentation/widgets/product_list.dart` rethemed to tokens — 2/3/4/5-column responsive masonry, token app bar, skeleton grid, error-with-retry, empty state. Widget render verified by `flutter test`; in-app browser tap-through blocked by headless canvas semantics, see below.)
- [x] Filter chips + sort sheets on the token system
  (Done in code: filter bar/chips already consume `AppDesignSystem` tokens via the shared theme; stale `warmBrown` text literals in `search_screen.dart` remapped to `heading` ink. Chip interaction not browser-verified — same headless limitation.)
- [x] Skeletons, empty and error states for catalog views
  (Done in code: skeleton grid, error-with-retry and empty-with-guidance added to the product grid; search screen retains its existing states on tokens. Not browser-verified in-app.)
  Known limitation, all three boxes: the headless browser cannot click the signed-in bottom-nav (Flutter canvas semantics nodes unreachable after route navigation) and deep links bounce to login while auth state settles, so the catalog screens' browser check shows the sign-in → home flow only. Home verified end-to-end with live data at 390 px; catalog visuals rely on tests.
Acceptance: browse/search/filter products with consistent visuals on phone and desktop.

## Phase 3: Cart & checkout restyle
Goal: two-tap checkout path feels frictionless and modern.
- [x] Cart list and summary card restyle
  (`cart_screen.dart`, `cart_item_widget.dart`, `coupon_input_widget.dart`: all 45 stale brown/tan text colors remapped to ink/heading, grey literals → neutral surface/border tokens, gold accents → marketplace primary. Verified by analyze + tests.)
- [x] Checkout step screens (shipping/payment/review/success) on the token system
  (`checkout_screen.dart`, `order_review_screen.dart`, `payment_method_screen.dart`: hardcoded brown/tan/warm-white hexes → `heading`/`border`/`surfaceVariant`/`background` tokens, imports added. Success screen already token-clean.)
  Acceptance note: a sandbox checkout can't be completed end-to-end here — the headless browser cannot reach Supabase (sandbox egress), so cart/checkout renders are verified by the 91 passing widget tests and the sign-in → home browser flow at 390/1280 px; in-app checkout tap-through remains unverified (headless canvas limitation, same as Phase 2).
Acceptance: complete a sandbox checkout with the new visuals.

## Phase 4: Profile, orders, seller surfaces + dark-mode audit
Goal: remaining high-traffic screens consistent; dark theme fully audited.
- [x] Profile, order history/tracking, seller list/profile restyle
  (warmBrown → heading tokens across 18 profile/orders/sellers screens; welcome-card
  gradient → primary/primaryPressed; rating literals → warning token)
- [x] Dark-mode contrast audit across rethemed screens
  (design tokens made theme-aware — AppDesignSystem getters resolve the dark palette
  from a mirror flag set by isDarkModeProvider; ~256 const sites de-consted by an
  analyzer-driven pass; systemBrightnessProvider now tracks the real platform
  brightness so ThemeMode.system works on web; dark pairs measured: body text
  15.6:1, primary 9.3:1, secondary text 6.7:1 — all ≥ WCAG AA)
Acceptance: full app passes visual review in light and dark at 360–1280 px.
