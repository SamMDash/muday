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
- Buyer order history now hydrates from SQLite first, reconciles from Supabase, and imports the matching legacy order-history snapshot once.
- Chat conversation summaries and message pages are cached in SQLite per authenticated account and are used when the network request fails.
- Seller category lists, featured sellers, and seller detail snapshots use account-scoped SQLite read-through caches with offline fallback only for the matching authenticated user.
- Seller discovery and seller actions reject unauthenticated callers; the static business-category taxonomy remains available to the registration/onboarding flow.
- SyncScheduler now silently drains the existing authenticated feature outbox when the app resumes, in addition to its connectivity-restoration trigger.

## Not yet complete

This branch is not yet a full SQLite single-source-of-truth implementation. Remaining feature migrations: seller and profile repositories. Product, category taxonomy, cart, wishlist, buyer order history, chat inbox, and chat message pages now have account-scoped SQLite snapshots. Remote reconciliation and mutation handling still use feature-specific paths; order creation and chat sending remain online-only. The client cursor and typed outbox primitives exist, but the Supabase delta feed, remote mutation processor, domain conflict resolution, and OS background scheduling are not yet implemented.

Do not describe the app as fully offline-first until those remaining items and airplane-mode/account-isolation tests pass.
