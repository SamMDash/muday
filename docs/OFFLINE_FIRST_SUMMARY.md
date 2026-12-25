# Muday Local-First Migration Status

The previous offline-cache implementation is being retired in favor of the Telegram-style authenticated local-first architecture documented in OFFLINE_FIRST_ARCHITECTURE.md.

## Removed or disabled in the current foundation

- Offline banner and cache-management screen/route
- Offline/cache status section in Settings
- Unused offline Riverpod provider module
- Legacy TTL persistence manager from runtime initialization
- Catalogue preloading while signed out
- Guest catalogue/product/category/search access in Flutter services
- Unauthenticated outbox processing

## Security and startup foundation now implemented

- Supabase mobile session persistence uses platform secure storage, migrating the existing project-scoped preferences session on upgrade.
- User profiles are stored securely and keyed by Supabase user ID.
- The app restores the matching local profile before remote profile refresh.
- A missing Supabase session causes local private/cache cleanup; a local profile alone cannot unlock the app.
- Logout locks the UI before cleanup and clears the Supabase local session, private databases, cache envelopes, and preloaded catalogue data.
- Account switching purges the previous account's local data.
- Flutter catalogue service calls require a valid session, recheck ownership after asynchronous reads, and reject guest product/category/search/detail requests.
- Featured-product, category, and seller preloading is keyed by authenticated user ID to prevent account crossover during account switching.
- Guest cart/wishlist reads and writes are disabled; legacy guest keys are cleared on logout.
- Cart and wishlist mutations now use the account-scoped persistent sync queue when remote writes fail.
- Outbox records are account-scoped; anonymous legacy queue rows are discarded during database migration.
- SQLite schema v4 adds owner-scoped entity snapshots, per-entity sequence cursors, and a UUID-keyed typed mutation outbox.
- `LocalEntityStore` provides account-guarded reads, optimistic writes with atomic outbox insertion, deletion tombstones, delta-page/cursor transactions, retry metadata, and reactive streams invalidated on auth changes.
- `localEntitiesProvider` exposes the generic local entity streams through Riverpod.
- Cart and wishlist local snapshots now read/write SQLite, with a one-time import of matching account-scoped legacy SharedPreferences data.
- ProductRepository now stores paginated catalogue records and category taxonomy in the same account-scoped SQLite entity store; product-cache/catalogue reads are session-gated.
- Buyer order history now hydrates from SQLite first, reconciles from Supabase, imports the matching legacy order-history snapshot once, and reacts to safe order-history delta snapshots for inserts, updates, and deletions.
- Chat conversation summaries and message pages are cached in SQLite per authenticated account and are used when the network request fails.
- Seller category lists, featured sellers, and seller detail snapshots use account-scoped SQLite read-through caches with offline fallback only for the matching authenticated user.
- Seller category, featured-seller, and seller-profile screens now observe SQLite-backed Riverpod streams; cached records render before silent remote reconciliation, while cold-cache screens retain their initial loading state until the first fetch completes.
- Seller profile snapshots preserve follower/report metrics and approved product lists when reconstructed from SQLite. The signed-in account profile remains user-ID-keyed in secure storage and hydrates before background profile refresh.
- Seller discovery and seller actions reject unauthenticated callers; the static business-category taxonomy remains available to the registration/onboarding flow.
- Profile identity is restored from secure storage only when its embedded user ID matches the active Supabase session. Profile refresh and profile mutations are guarded against stale account-switch responses.
- Address and payment-method provider state is cleared on sign-out/account changes; in-flight reads and mutations cannot repopulate the previous account's view.
- Product and chat provider state is invalidated on auth changes, and late responses from an earlier account are discarded.
- SyncScheduler silently drains the authenticated feature outbox on app resume and connectivity restoration.

## Remaining boundaries before APK validation

The Flutter app now has a secure authenticated local-first foundation, but it is not accurate to claim every feature works offline like Telegram yet:

- Durable offline mutation replay covers cart/wishlist snapshots and plain-text chat sends. Offline messages appear immediately with a sending state, use client-generated UUIDs for idempotent replay, and can be manually retried after a permanent rejection. The monotonic server change feed and client delta pull cover participant-scoped chat message inserts, read-state updates, and deletions, complete per-conversation inbox snapshots (latest message, unread count, and deletion tombstones), the aggregate unread-message badge, and safe buyer order-history projections. Product-reference messages and media uploads remain online-only.
- Seller discovery and seller detail reads are now SQLite-first/reactive. The authenticated user's own profile is restored from secure storage; profile edits update `AuthState` and secure storage optimistically, with a per-account secure retry patch drained on reconnect. Email identity changes and photo uploads remain online-only.
- Product/category, buyer order history, chat inbox/message pages, seller discovery/profile, and address-book data have authenticated account-scoped local snapshots for offline reads.
- Product-reference chat messages and media uploads, read-receipt writes while offline, order creation/checkout, address mutations, payment-method operations, and other server-authoritative actions remain online-only by design. A failed offline read receipt is retried on the next connected thread refresh. Plain-text chat messages can be queued locally, but payments, orders, seller approval, account roles, and registration-fee status must never be finalized from optimistic local state.
- Profile changes made on another device, seller records, and address records are not yet delta-driven. Each addition requires verified RLS/RPC contracts and deletion/conflict rules. The generic outbox must not write arbitrary tables; profile edit retries stay in secure storage because they contain personal information.
- Background sync is best-effort on mobile OSes; startup, app resume, and connectivity restoration remain the reliable sync triggers.
- Airplane-mode, expired/revoked-session, cross-account, account-switch-during-request, logout, outbox retry, and cross-device delta tests still need to pass.

Run the Flutter analysis and test suite, resolve any failures, then build and install a release APK before calling this milestone complete.
