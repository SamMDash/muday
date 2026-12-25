# Muday Telegram-Style Local-First Architecture

## Product contract

Muday is an authenticated application, not a public catalogue with an offline mode.

1. A Supabase session is the only authority for entering the app.
2. A cached profile or cached record never grants authentication.
3. With a valid persisted session, the app restores the matching local account profile and opens without waiting for a profile API request or connectivity probe.
4. Without a session, show the appropriate authentication flow. Do not render home, shop, product, chat, cart, wishlist, order, or profile content.
5. Local private records are account-scoped. Logout immediately locks the UI, removes the Supabase session, and purges private local data and queued writes.
6. There is no offline banner, offline-mode page, cache-management page, or user-facing cache status.
7. Connectivity only controls synchronization. It never decides whether a signed-in user can view already-synchronized local data.

## Existing Muday stack

- Flutter Android/iOS application
- Riverpod for application state
- Supabase Auth, Postgres, RLS, Realtime, Storage, and Edge Functions
- SQLite through sqflite
- flutter_secure_storage for mobile session/profile secrets
- connectivity_plus for connectivity events
- Dio for existing HTTP operations

The browser storefront is Next.js and is not part of this Flutter data layer.

## Target architecture

Widgets
  -> Riverpod providers (StreamProvider / AsyncNotifier)
    -> Feature repositories
      -> Local SQLite datasource (read/write authority)
      -> Supabase datasource (remote reconciliation only)
      -> Persistent outbox
        -> Sync coordinator
          -> connectivity / app-resume triggers
          -> delta pull by server change sequence
          -> idempotent mutation push

The UI observes SQLite-backed repository streams. Remote responses are never rendered directly; they are validated and committed to SQLite first. SQLite commits then notify Riverpod and update the UI.

## Authentication and account isolation

- Supabase's persisted session is restored by the SDK from platform secure storage on mobile.
- The session is migrated from the existing project-scoped SharedPreferences key to secure storage during upgrade.
- The locally persisted profile is keyed by Supabase user ID and stored in secure storage.
- On startup, only a profile whose ID matches currentSession.user.id may hydrate the UI.
- Profile refresh is a background reconciliation. A transient network error must not turn a valid session into a signed-out state.
- Token refresh and revocation are owned by Supabase Auth. If Supabase emits signedOut, the app locks and purges local private data.
- Switching accounts purges the previous account's local records before hydrating the new account.
- Product, category, search, and product-detail service entry points require a valid Supabase session; public database policies do not grant guest UI access.
- Preloaded catalogue and seller snapshots use user-specific cache keys, and an in-flight preload cannot publish one account's response into another account's cache.
- A local profile without a Supabase session is ignored and purged.

## SQLite data model target

Every private row must include an owner:

| Field | Purpose |
|---|---|
| user_id | Supabase Auth UID; required on private data |
| id | Stable server or client-generated entity ID |
| payload | Normalized entity payload |
| server_version | Server sequence/version last applied |
| updated_at | Last local mutation time |
| sync_state | synced, pending, failed, or conflict |
| deleted_at | Tombstone for offline deletes |

Required infrastructure tables:

- local_entities: account-scoped entity snapshots
- sync_cursors: last applied server change sequence per account and entity type
- sync_outbox: account-scoped pending mutations with idempotency keys, retry state, and timestamps

Do not use a timestamp alone as a cursor: two updates can share the same timestamp. The server should expose a monotonically increasing change sequence and return changes after that sequence. A cursor is advanced in the same local transaction that applies the corresponding page of changes.

## Read and write rules

### Reads

1. Subscribe to local SQLite records for the active user.
2. Render the local result immediately, including an empty local result.
3. Trigger background reconciliation when a valid session and network are available.
4. Upsert server deltas transactionally.
5. Never clear a working local view just because a request failed.

### Writes

1. Generate a stable mutation UUID.
2. In one SQLite transaction, apply the optimistic entity change and insert an outbox row.
3. Notify the local stream immediately.
4. When online, push queued mutations with the same idempotency key on every retry.
5. Mark success and reconcile the server result in one local transaction.
6. Retry transient errors with exponential backoff and jitter. Do not retry permanent validation/authorization failures indefinitely.
7. Preserve failed mutations for an explicit domain-level resolution; do not silently discard them.

## Delta synchronization

The Supabase backend must expose a stable change feed, ideally backed by a sync_changes table with a monotonic sequence. The feed must:
- derive user_id from the authenticated JWT, never from a client-supplied owner ID;
- enforce RLS / authorization for every entity;
- include inserts, updates, and delete tombstones;
- return a bounded page ordered by sequence;
- support idempotent replay;
- retain changes long enough for inactive devices to catch up.

The client requests changes_after=last_sequence, applies a page in one SQLite transaction, then commits the new cursor. Realtime is a low-latency wake-up signal; the durable change feed remains the recovery mechanism.

## Background behavior

- On app start: restore local session/profile, render, then reconcile.
- On connectivity restoration: drain the authenticated typed outbox, then pull bounded durable server deltas for the active account.
- On app resume: silently trigger the same authenticated outbox drain and delta pull without blocking the resumed frame.
- The typed SQLite outbox has authenticated processors for cart/wishlist snapshot upserts and plain-text chat sends. Chat messages use a client-generated UUID as an idempotency key and `ON CONFLICT DO NOTHING` replay; local messages render immediately, show a sending state, become delivered after acknowledgement, and expose tap-to-retry after permanent rejection. New snapshots/messages and their outbox records commit atomically. The scheduler drains the typed outbox on connectivity, periodic sync, and app resume.
- Background execution is best-effort on mobile OSes; correctness must not depend on a timer running while the OS has suspended the app. Android uses WorkManager with a 30-minute periodic request, connected-network and battery-not-low constraints, plus exponential retry. iOS uses a registered Workmanager BGTaskScheduler periodic task (with the fetch background mode enabled) and plugin registration in the background engine; iOS decides when (or whether) to grant execution.\n- The OS worker restores Supabase from the same platform secure-storage adapter, checks the active session and connectivity, drains the legacy HTTP queue and typed mutation outbox, then pulls durable delta pages. It never treats cached data as authentication and never replays queued writes without a valid session.\n- Foreground and background drains share a singleton SQLite lease with an expiring token. A killed process leaves a lease that expires automatically; a worker that cannot acquire the lease exits without duplicating mutations.\n- App startup, network restoration, and app resume continue to trigger foreground synchronization; reconnect/resume also enqueue a unique one-off OS task. OS scheduling is an optimization, not the sole recovery mechanism.
- No connectivity check or sync spinner blocks the dashboard.

## Conflict policy

Use server versions and domain-specific rules. A generic server-wins policy is unsafe for every entity:
- cart quantities can use a documented merge rule;
- wishlist operations can be set-based and idempotent;
- chat messages are append-only with client UUIDs;
- orders and payment state are server-authoritative;
- profile fields use field-level or explicit last-write-wins rules.

Payments, orders, account roles, seller approval, and registration-fee status must never be finalized from optimistic local state.

## Logout and revocation

Logout is a security boundary:
1. lock protected UI immediately;
2. unregister push token best-effort;
3. clear the local Supabase session even if the device is offline;
4. delete the account profile, private entity rows, cursors, outbox, legacy cached catalogue, and account-specific media metadata;
5. navigate to login.

A failed remote push-token unregister must not keep the user inside the app. A queued mutation from one account must never be replayed under another account.

## Implementation status on this branch

Completed foundation:
- account-matched local profile restoration before remote profile refresh;
- mobile Supabase session storage moved to platform secure storage with migration from the existing preferences key;
- account profile stored in secure storage;
- logout locks the UI before cleanup and clears both legacy databases and cache envelopes;
- account switching clears the previous account's local data;
- guest cart/wishlist reads and writes are disabled, and legacy guest keys are purged on logout;
- cart and wishlist snapshots are persisted locally first and queued atomically under the active account for remote reconciliation;
- outbox rows now carry an authenticated userId, and legacy anonymous outbox rows are discarded during schema migration;
- added SQLite schema v4 with account-scoped `local_entities`, monotonic per-entity `sync_cursors`, and a UUID-keyed `sync_outbox`;
- added `LocalEntityStore` with authenticated reads, optimistic entity + outbox transactions, delete tombstones, retry metadata, atomic delta-page/cursor commits, and account-switch guards;
- added Riverpod `localEntitiesProvider` streams that emit an empty view on sign-out/account changes and then hydrate from the newly active account;
- seller category lists, featured sellers, and seller detail snapshots now use account-scoped SQLite read-through caches with authenticated offline fallback;
- migrated cart and wishlist snapshots from SharedPreferences to account-scoped SQLite records, including one-time migration of each matching account's legacy snapshot;
- migrated the product catalogue repository to account-scoped SQLite upserts, preserving paginated records and requiring an active session for product-cache and catalogue reads;\n- product listing providers hydrate the active account's filtered first page from SQLite before remote reconciliation, initialize on restored authentication, and subscribe to the local catalogue stream; remote pages are committed to SQLite before being exposed; SQLite write failures are surfaced rather than silently ignored; remote pages are committed to SQLite before being exposed;\n- product search hydrates the full locally cached approved catalogue first, keeps a reactive SQLite subscription, and retains local results when remote refresh fails; search suggestions fall back to locally cached approved products;\n- offline catalogue filtering applies status, category, brand, seller, tags, text, price, rating, stock, sale, sorting, and pagination constraints rather than returning an unfiltered full cache;\n- product detail reads return an account-matched cached product immediately when present and refresh it in the background; cold-cache detail reads fall back to the local product if the remote request fails;\n- saved-address screens hydrate the account-scoped SQLite address snapshot before attempting the remote reconciliation;\n- recently viewed products are persisted in the authenticated account's SQLite namespace; the legacy global preference key is discarded because its owner cannot be safely determined;\n- recent search history is stored under the active Supabase user ID and cleared with private preferences on logout;\n- restock-alert/notify-me requests use account-scoped SQLite snapshots, require an active session, and are invalidated on account changes; the legacy unscoped preference key is purged;\n- wishlist snapshot/outbox persistence errors are propagated to the caller instead of being swallowed, so the UI cannot report a successful offline mutation when SQLite did not commit;
- migrated main/subcategory taxonomy snapshots into account-scoped SQLite;
- migrated buyer order-history snapshots from SharedPreferences to SQLite, including one-time legacy import and account-change invalidation;
- added account-scoped SQLite caching for chat inbox summaries and conversation message pages, with cached reads as the network-failure fallback;
- cached authenticated address-book snapshots in SQLite for offline reads; existing address edits, deletes, and default-address changes are now queued durably and replayed through the existing owner-checked atomic RPCs, while new address creation remains online-only until a stable client-generated ID contract exists;
- kept payment methods server-only rather than placing card/bank metadata in the general-purpose SQLite cache, and scoped every payment-method read/write/delete to the authenticated owner;
- cached the complete chat unread count separately from paginated inbox summaries, so the offline badge does not undercount conversations outside the visible inbox page;
- refreshes the cached inbox snapshot on page one, removing conversations that are no longer present instead of retaining stale rows.
- sync scheduler refuses to process an outbox without an active Supabase session;
- deployed an RLS-protected `user_sync_changes` feed for cart/wishlist snapshots and participant-scoped chat messages; only the authenticated owner/participant can read their feed rows, while writes are emitted by private `SECURITY DEFINER` trigger functions with an empty search path and no client execute grant;
- source-table triggers capture inserts, updates, and deletes in the same database transaction as the cart/wishlist/chat write, preserving delete tombstones; chat message changes produce one feed row per participant, protected by the feed's `user_id = auth.uid()` RLS policy;
- feed sequence allocation is serialized per user with a transaction-scoped advisory lock, preventing a later committed change from making an earlier same-user sequence invisible to a client cursor;
- added bounded delta pulls (100 rows per page, at most five pages per entity type per run) that resume from per-account/per-entity SQLite cursors;
- extended the chat feed with complete per-participant conversation snapshots: each message insert/update/delete recomputes the conversation's latest message and unread count server-side, then emits an upsert or tombstone under a participant-owned conversation key; the Flutter delta processor applies these snapshots into the local inbox cache;
- each chat message change also emits the participant's aggregate unread-message count, allowing the existing `chat_unread_count` SQLite snapshot and inbox badge to advance through the same durable cursor-based feed;
- order changes now emit a user-scoped order-history projection containing only order ID, creation date, total, currency, line items, and status; payment results and shipping addresses are deliberately excluded, and deletions emit tombstones;
- the buyer order-history provider watches its account-scoped SQLite entity stream, so order status and history deltas update visible state without requiring a manual refresh;
- delta pages update cart/wishlist snapshots, participant-owned chat-message/conversation/unread records, and safe order-history projections with their cursors in one SQLite transaction; a pending local snapshot blocks the remote page rather than overwriting unsynced user intent;
- the typed outbox now replays recipient-only chat read receipts using the existing database read-receipt policy; a receipt for a message deleted before replay is acknowledged as a no-op;
- product-reference chat messages retain a validated immutable product snapshot and replay with the original client-generated message UUID;
- notify-me/restock-alert add/remove operations commit their complete account-scoped SQLite snapshot and a coalesced outbox mutation atomically; remote hydration cannot restore a removed item while a local snapshot is pending;
- address updates and default selection replay through the existing owner-checked atomic RPCs; address deletion replays as an owner-filtered idempotent delete; new address creation stays online-only until the backend supports client-supplied idempotency;
- remote entity pages and collection snapshots preserve pending/failed local mutations and tombstones rather than overwriting them; collection-level default-address mutations protect the full local address snapshot until acknowledged;

- chat-message delta rows are merged into the exact conversation's offline message view when its network read fails, so messages missed during realtime downtime can still appear from the durable feed;
- sync scheduler now drains local cart/wishlist writes before pulling remote deltas, and silently retries any blocked page on a later sync trigger;
- removed offline banner, cache-management screen/route, offline settings section, and unused offline providers;
- removed legacy TTL persistence manager from runtime initialization;
- disabled catalog preloading while signed out and clear preloaded entries on logout;
- removed the artificial two-second splash delay.

Remaining implementation work (subsequent phases):

1. Phase 5 — safe offline mutation implementation is complete in the Flutter source. Durable replay covers cart/wishlist snapshots, text and product-reference chat messages, recipient-authorized chat read receipts, restock-alert/notify-me snapshots, secure profile patches, and account-owned address updates/deletes/default changes. The `notify_me_items` column migration is committed but must be applied to the connected Supabase database before this replay path is used there; Flutter analysis, test execution, and device validation remain verification gates. Address creation remains online-only because the current RPC generates the server ID; retrying an offline create without a server-supported idempotency key could create duplicates. Chat media/attachments remain online-only because the current chat schema accepts only text and product-reference messages and there is no persistent attachment upload contract. Keep order creation, checkout, payment-method operations, email identity changes, and profile-photo uploads online-only. Payments, orders, account roles, seller approval, and registration-fee status remain server-authoritative.
2. Phase 6 — source implementation is committed. The new `20261225200000_profile_seller_address_sync_feed.sql` migration adds private SECURITY DEFINER capture triggers for profile, seller-profile, and address inserts/updates/deletes. Feed rows use explicit allow-listed projections, authenticated-owner RLS, per-user transaction advisory locks, monotonically ordered sequence IDs, and deletion tombstones. Role and seller approval/verification values are included only as server-authored projections; clients never mutate or finalize those fields optimistically. Profile identity changes also refresh the seller-profile projection. The Flutter delta processor validates sequence order, owner IDs, and each projection's allowed fields before atomically applying pages and advancing cursors. The local entity store preserves pending and failed local intent, seller deltas retain the cached product list, AuthService applies profile/seller deltas while preserving secure pending profile edits, and the address provider reacts to SQLite changes. The feed table is added to Supabase Realtime as a wake-up signal; the durable cursor pull remains the recovery mechanism. The migration is committed but has not been applied to the connected Supabase database, and Flutter analysis/tests plus cross-device device validation remain pending.
3. Phase 7 — add best-effort native background scheduling and recovery from process termination. Correctness must continue to rely on startup, connectivity restoration, and app resume because mobile operating systems may suspend background work.
4. Phase 8 — complete automated and real-device validation: offline product/search/address reads, airplane mode, token expiry/revocation, account switching during reads and writes, logout, outbox retry, chat recovery, cursor pagination, cross-device changes, and release-build validation. Run Flutter analysis/tests and install a release APK before declaring the Flutter milestone production-ready.
5. Phase 9 — implement a separate Next.js browser local-first architecture using authenticated account-scoped IndexedDB, browser outbox/delta sync, and service-worker asset caching. Flutter SQLite is not shared with the browser storefront.

Phases 4 and 5 improve Flutter read-path completeness and the explicitly supported offline mutation set; Phase 6 adds authenticated cross-device reconciliation for profile, seller-profile, and saved-address records. These phases do not claim every mutation is offline-capable or that the Next.js storefront is covered.
\n## Final Flutter release gate (Phase 8)\n\nPhase 8 is the final implementation/verification phase for the Flutter Android/iOS local-first architecture. It adds release-contract tests, a device acceptance matrix, account-scoped sync health diagnostics, and explicit recovery for exhausted legacy mutations. Exhausted legacy queue rows are retained rather than silently deleted; explicit retry is scoped to the authenticated owner. Typed outbox health reports only aggregate counts and the oldest pending timestamp, never mutation payloads.\n\nProduction readiness is not declared until `docs/OFFLINE_FIRST_RELEASE_CHECKLIST.md` is completed: Flutter dependency resolution, formatting, analysis, all tests, Android/iOS release builds, required Supabase migrations, two-account isolation, two-device convergence, and physical-device offline/background tests. Backend migrations remain a separately reviewed deployment step and are not applied by the app.\n\nThis closes the Flutter mobile roadmap. The Next.js browser storefront is a separate future architecture and is not covered by Flutter SQLite or this completion claim.\n