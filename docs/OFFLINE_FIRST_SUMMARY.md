# Muday Local-First Migration Status

The Flutter application is migrating from disconnected cache utilities to an authenticated Telegram-style local-first architecture. The detailed product contract and implementation design live in [OFFLINE_FIRST_ARCHITECTURE.md](OFFLINE_FIRST_ARCHITECTURE.md).

## Security and persistence foundation

- Supabase session persistence uses platform secure storage on mobile, with migration from the prior project-scoped preferences session.
- User profiles are stored securely and keyed by Supabase user ID.
- Startup restores only the local profile whose UID matches the active Supabase session.
- A cached profile or private record never grants authentication.
- Missing/revoked sessions lock protected UI and trigger private local-data cleanup.
- Logout locks the UI before cleanup and clears the local Supabase session, private SQLite data, cache envelopes, and preloaded catalogue data.
- Account switching purges the previous account's local data and invalidates in-flight results.
- Guest access to catalogue, products, search, cart, wishlist, seller discovery, and private features is disabled.
- Product, chat, address, order, seller, and payment-method state is guarded against stale account responses.

## Shared local-first infrastructure

- SQLite schema v4 contains account-scoped `local_entities`, per-entity `sync_cursors`, and UUID-keyed `sync_outbox`.
- `LocalEntityStore` provides owner-checked reads, optimistic writes with atomic outbox insertion, tombstones, retry metadata, atomic delta-page/cursor commits, and reactive streams invalidated on auth changes.
- `localEntitiesProvider` exposes generic account-scoped SQLite streams through Riverpod.
- Cart and wishlist snapshots use SQLite, including one-time migration of matching account-scoped legacy preferences.
- Product catalogue pages and category taxonomy use account-scoped SQLite.
- Buyer order history hydrates from SQLite, imports the matching legacy snapshot once, and observes order delta updates.
- Chat inbox summaries, message pages, conversation unread counts, and aggregate unread badge use account-scoped SQLite streams and durable delta recovery.
- Seller category lists, featured sellers, and seller detail snapshots use account-scoped SQLite read-through caches.
- Address-book snapshots use account-scoped SQLite.
- Payment methods remain server-only by design; card/bank metadata is not copied into the general-purpose local entity cache.

## Completed read-path behavior (Phase 4)

- Product listing providers hydrate filtered catalogue pages from SQLite before remote reconciliation, initialize automatically for restored sessions, and subscribe to the local catalogue stream.
- Remote product pages are committed to SQLite before being returned to feature providers; SQLite write failures are surfaced instead of silently pretending the cache commit succeeded.
- Offline product filtering supports status, category, brand, seller, tags, text search, price, rating, stock, sale, sorting, and pagination.
- Product search hydrates the full cached approved catalogue first, observes local catalogue changes, and retains local results when the remote refresh fails.
- Search suggestions fall back to cached approved products.
- Main and subcategory taxonomy reads use cached snapshots first and refresh them in the background.
- Product detail returns a matching account-scoped cached product immediately and refreshes it in the background; a cold-cache request can still fall back to SQLite after a remote failure.
- Saved-address screens automatically hydrate the active account's SQLite snapshot on restored/new authentication before remote reconciliation, and recheck that the session remains live after the asynchronous local read.
- Recently viewed products are persisted in the authenticated account's SQLite namespace; the legacy global key is discarded because its owner cannot be safely determined.
- Recent search history is keyed by the active Supabase user ID and cleared with private preferences on logout.
- Restock-alert/notify-me requests use account-scoped SQLite snapshots, require a valid session, and reset on account changes.
- Wishlist persistence failures now propagate to the feature caller instead of being swallowed, preventing false success when the durable SQLite write/outbox transaction fails.
- Cart and wishlist screens load local state first and reconcile with Supabase without discarding pending local intent.
- Chat inbox and conversation screens observe cached inbox/message streams.
- Seller discovery and seller profile screens use cached snapshots and local reactive state.
- Order history observes SQLite and reconciles with safe server-owned order projections.

## Mutation and synchronization boundaries

Durable offline mutation replay currently covers:
- Cart snapshot changes.
- Wishlist snapshot changes.
- Plain-text chat sends with client-generated UUID idempotency keys.
- Own-profile patches through a separate per-account secure retry mechanism.

The typed SQLite outbox has explicit handlers for approved mutation types only. It must never become an arbitrary-table write mechanism.

The durable RLS-protected server change feed currently covers cart/wishlist snapshots, participant-scoped chat messages and conversation/unread projections, and safe buyer order-history projections. Delta pages are bounded and applied atomically with their cursors.

The following remain online-only or require a later phase:
- Product-reference chat messages and media uploads.
- Durable offline read-receipt writes (failed receipts retry on a later connected thread refresh).
- Address creation, editing, deletion, and default-address changes.
- Restock-alert/notify-me additions and removals are stored in the account-scoped local snapshot, but they do not yet have durable outbox replay; reconnect reconciliation belongs to Phase 5.
- Payment-method operations.
- Order creation, checkout, payment authorization, and payment confirmation.
- Email identity changes and profile-photo uploads.
- Seller approval, account roles, and registration-fee status.

Profile changes made on another device, seller records, and address records are not yet covered by dedicated durable delta-feed contracts. Payments, orders, seller approval, account roles, and registration-fee status must never be finalized from optimistic local state.

## Remaining phases

- **Phase 5:** Expand safe offline mutations with explicit domain handlers, idempotency, validation, and verified RLS/RPC contracts.
- **Phase 6:** Add profile, seller, and address change-feed contracts with conflict and deletion rules.
- **Phase 7:** Add best-effort native background scheduling and process-death recovery. Correctness must still rely on startup, connectivity restoration, and app resume.
- **Phase 8:** Complete automated airplane-mode, session-expiry/revocation, account-switch, logout, outbox retry, chat recovery, cursor pagination, cross-device, and real-device release validation.
- **Phase 9:** Build a separate Next.js browser local-first implementation using authenticated account-scoped IndexedDB, browser outbox/delta synchronization, and service-worker asset caching. Flutter SQLite does not cover the browser storefront.

## Phase 4 verification note

Phase 4 source changes and focused offline product-query tests have been committed to `feat/ethiopian-luxe`. The repository's Verify MUDAY workflow is manual-dispatch only. Its Flutter, Next.js, and backend verification jobs can now be selected independently; the Flutter-only run avoids spending Actions minutes on unrelated web/backend jobs. Flutter analysis, the full Flutter test suite, and release APK installation have not yet been executed for these latest Phase 4 commits; run Flutter verification from GitHub Actions before treating the milestone as release-verified.
