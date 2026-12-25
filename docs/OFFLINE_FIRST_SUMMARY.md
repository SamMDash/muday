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
- Text and product-reference chat messages with client-generated UUID idempotency keys and validated product snapshots.
- Recipient-authorized chat read receipts with durable local optimistic state and outbox replay.
- Restock-alert/notify-me snapshots with atomic SQLite snapshot plus coalesced outbox mutation.
- Account-owned address updates, deletes, and default-address changes; updates/defaults replay through existing owner-checked atomic RPCs, and deletes replay through an owner-filtered idempotent delete.
- Own-profile patches through a separate per-account secure retry mechanism.

The typed SQLite outbox has explicit handlers for approved mutation types only. It must never become an arbitrary-table write mechanism.

The durable RLS-protected server change feed currently covers cart/wishlist snapshots, participant-scoped chat messages and conversation/unread projections, and safe buyer order-history projections. Delta pages are bounded and applied atomically with their cursors.

The following remain online-only or require a later phase:
- New address creation: the existing server RPC generates the address ID, so an offline retry could create duplicates without a server-supported client idempotency key. Existing address updates, deletes, and default changes are queued safely.
- Chat media and attachments: the current database contract accepts text and product-reference messages only, and there is no persistent local-file upload contract yet.
- Profile-photo uploads and email identity changes.
- Payment-method operations.
- Order creation, checkout, payment authorization, and payment confirmation.
- Seller approval, account roles, and registration-fee status.
- Payment-method operations.
- Order creation, checkout, payment authorization, and payment confirmation.
- Email identity changes and profile-photo uploads.
- Seller approval, account roles, and registration-fee status.

Profile, seller-profile, and saved-address records now have dedicated owner-scoped durable delta-feed contracts. Payments, orders, seller approval, account roles, and registration-fee status remain server-authoritative and are never finalized from optimistic local state.

## Phase 5 implementation

- Rebuilt the outbox processor into one valid, non-duplicated processing loop and restored strict UUID, authenticated-session, and owner checks across chat, address, cart, wishlist, and notify-me handlers.
- Added explicit, owner-checked outbox handlers for chat read receipts, address updates, address deletion, default-address RPC replay, and notify-me snapshot writes.
- Product-reference chat sends now support offline queueing with a client-generated UUID and validated product snapshot; media/attachments remain unsupported by the current backend contract.
- Address mutations use the existing atomic save_user_address and set_user_default_address RPCs; no optimistic client-side bypass of the server's one-default-per-user invariant was introduced.
- The local entity store now protects pending/failed writes and tombstones from remote snapshot/page overwrites. Collection-level default-address changes retain the entire optimistic address snapshot until the RPC is acknowledged.
- Notify-me additions/removals atomically replace the account-scoped local collection and enqueue a coalesced server snapshot. Server hydration does not restore an item removed by an unacknowledged local mutation. Cache read errors now propagate rather than being mistaken for an empty list.
- Added a migration to persist `wishlists.notify_me_items` as an owner-protected JSON array. The connected production database was inspected and does not yet have this column; apply the committed migration before enabling this replay path against that database.
- Superseded failed snapshot mutations are coalesced with pending mutations to avoid stale retry rows.
- Added focused chat model tests for queued product-reference messages and optimistic read receipts, plus notify-me snapshot serialization tests.
- New address creation remains online-only until a backend idempotency contract can safely preserve the same client-generated address ID across retries.

## Remaining phases

- **Phase 5:** Flutter source implementation is committed; Flutter analysis, targeted tests, full test suite, and offline device validation still need to pass before this phase is considered verified.
- **Phase 6:** Source implementation is committed: profile, seller-profile, and address change feeds use private SECURITY DEFINER triggers, explicit safe-field projections, owner-scoped RLS, transaction-ordered per-user sequences, and delete tombstones. Profile role and seller approval/verification values are included only as server-authored read projections; clients cannot mutate or finalize them optimistically. Flutter validates feed ownership/projections, applies pages with atomic cursors, protects pending/failed local writes, updates authenticated profile state, and exposes reactive seller/address snapshots. Realtime inserts wake the durable cursor pull; startup/reconnect/resume/periodic pulls remain the recovery path. Migration `20261225200000_profile_seller_address_sync_feed.sql` is committed but not yet applied to the connected Supabase database; Flutter tests and cross-device device validation remain pending.
- **Phase 7:** Source implementation committed: Workmanager schedules Android/iOS best-effort background drains; the worker restores the encrypted Supabase session, checks connectivity and account ownership, drains the legacy and typed outboxes, then pulls durable deltas. A shared expiring SQLite lease prevents foreground/background overlap and self-recovers after process death. Android work is network-constrained, battery-aware, periodic (30-minute cadence) and uses exponential retry. iOS BGTaskScheduler periodic execution is enabled with a registered task identifier and plugin registration for the background engine. Startup, foreground connectivity restoration, and app resume remain the correctness/recovery path. Flutter analysis, package resolution, CI, and real-device/background lifecycle verification are still required.
- **Phase 8 (final Flutter phase):** Added the release contract suite and physical-device acceptance matrix; fixed legacy outbox exhaustion so failed operations remain durable and explicitly retryable; scoped failed-operation metrics to the active account; added privacy-safe typed-outbox health counts; and documented backend migration gates, online-only boundaries, and release build checks. Automated/device verification is still pending. The Flutter mobile architecture has no additional implementation phase after this gate; the Next.js browser storefront remains a separate architecture, not a hidden dependency of Flutter completion.
- **Phase 9:** Build a separate Next.js browser local-first implementation using authenticated account-scoped IndexedDB, browser outbox/delta synchronization, and service-worker asset caching. Flutter SQLite does not cover the browser storefront.

## Phase 7 implementation files\n\n- `lib/core/sync/background_sync_service.dart`\n- `lib/core/sync/sync_execution_lock.dart`\n- `test/security/phase7_background_sync_contract_test.dart`\n- `ios/Runner/AppDelegate.swift` and `ios/Runner/Info.plist`\n\n## Verification note

Phase 4 was confirmed passing by the user. Phase 5 source changes and the notify-me schema migration are committed to `feat/ethiopian-luxe`, but Flutter analysis, targeted tests, the full test suite, and airplane-mode/device behavior remain unverified. The new `notify_me_items` migration has not been applied to the connected production database. Phase 6 source and contract tests are committed; its Supabase migration is also pending application, and the Flutter suite has not yet run. The Verify MUDAY workflow is manual-dispatch only, and its Flutter, Next.js, and backend jobs can be selected independently to avoid spending Actions minutes on unrelated jobs.
\n## Phase 8 finalization files\n\n- `test/offline_first/phase8_release_contract_test.dart`\n- `docs/OFFLINE_FIRST_RELEASE_CHECKLIST.md`\n- `lib/core/database/local_entity_store.dart` — privacy-safe typed outbox health and explicit retry\n- `lib/core/sync/sync_manager.dart` — retain exhausted legacy mutations and account-scoped failed counts\n- `lib/core/sync/sync_scheduler.dart` — unified account-scoped sync health\n\nPhase 8 source changes are committed. The final release checklist is intentionally a gate, not a claim that physical-device or production database verification has already passed.\n