# Muday Flutter Offline-First Release Checklist

This is the release gate for the authenticated Flutter Android/iOS local-first architecture on `feat/ethiopian-luxe`. A green source-contract test is not a substitute for the device scenarios below.

## Release-blocking backend migrations

Before enabling the affected replay/feed features against production, inspect the Supabase migration history and apply the committed migrations in order through the approved database deployment process:

- `20261223090000_user_sync_change_feed.sql` — durable cart/wishlist snapshot feed.
- `20261223213700_chat_message_sync_change_feed.sql` — participant-scoped chat message feed.
- `20261225043335_chat_conversation_sync_feed.sql` — conversation feed.
- `20261225043526_chat_unread_count_sync_feed.sql` — unread-count feed.
- `20261225043645_chat_sync_deterministic_lock_order.sql` — deterministic locking for chat sync triggers.
- `20261225043955_order_history_sync_feed.sql` and `20261225044013_fix_order_history_trigger_return.sql` — safe buyer order-history feed.
- `20261225183306_add_notify_me_items_to_wishlists.sql` — notify-me snapshot persistence.
- `20261225200000_profile_seller_address_sync_feed.sql` — profile, seller-profile, and address feed.

Do not blindly replay migrations. Confirm each migration's applied state first, review the SQL diff, apply using the project's normal Supabase migration process, and verify RLS, grants, triggers, Realtime publication membership, and the expected schema. Do not apply production schema changes from a client app or background worker.

## Automated verification

From the repository root:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings
flutter test --no-pub
```

Then build both native targets:

```bash
flutter build apk --release
flutter build ios --release --no-codesign
```

The manual GitHub Actions workflow is at [Verify MUDAY](https://github.com/SamMDash/muday/actions/workflows/verify.yml). Select Flutter verification on `feat/ethiopian-luxe`. Check whether a failure is a runner/quota/environment failure before treating it as a source regression.

## Device acceptance matrix

Run with two distinct authenticated test accounts, A and B, on two physical devices where specified. Capture logs and outcomes without recording access tokens, message bodies, addresses, or other private payloads.

| Scenario | Procedure | Required result |
|---|---|---|
| Authenticated offline launch | Sign in online, allow catalogue/profile/chat data to cache, force-stop, enable Airplane mode, relaunch | Valid persisted session opens the matching cached account; no guest route or blocking connectivity check |
| Cold cache offline launch | Sign in on a fresh install, then disable network before data hydration | App stays authenticated; empty local views render safely and recover when online |
| Airplane mode | Browse cached products/categories/sellers, search, cart, wishlist, chat history, addresses, and order history | Cached content remains available; no remote request clears a working local view |
| Local-first mutations | Offline cart/wishlist changes, supported profile/address edits, plain-text/product-reference chat and read receipts | UI updates immediately; mutation and outbox record persist atomically |
| Force-stop | Queue mutations, force-stop app, relaunch offline, then reconnect | Pending mutations survive process death and resume once connectivity returns |
| Duplicate replay | Retry the same mutation ID and replay a feed page more than once | No duplicate chat messages or repeated state transitions; cursor never advances ahead of committed local page |
| Server rejection | Submit invalid data and reconnect | Permanent failure is retained with a visible domain retry path; transient failure backs off and retries |
| Account switching | Queue work as A, sign out, sign in as B | A's private cache and queued writes are purged; B never sees or replays A's data |
| Offline logout | Sign out while offline, then reopen | Protected UI locks immediately; no cached profile grants entry; private data/outbox is purged |
| Session expiry/revocation | Revoke or expire the session while app is suspended, then resume | Auth SDK transitions to signed-out; private UI locks; no queued writes are sent without a valid session |
| Two-device convergence | Sign in as same account on devices A and B; change cart/wishlist/chat/profile/address on A | B converges through durable delta feed even if Realtime was disconnected |
| Long offline pagination | Keep one device offline while many changes occur on another; reconnect | Bounded pages catch up in sequence; repeated pulls eventually reach latest state without skipped cursor ranges |
| Delete/tombstone | Delete an address or other feed-supported record on A | B removes it after applying tombstone; deleted rows are not resurrected by older snapshots |
| Default address | Change default address while offline, reconnect, then inspect from second device | Exactly one server default remains; collection-level local intent is not overwritten mid-flight |
| Background execution | Queue work, background app, wait for OS scheduling, and separately test resume/reconnect | OS may defer work; when granted, worker uses the authenticated account and lease; foreground recovery always works |
| Android reboot | Queue work, reboot device, reconnect | WorkManager's persisted schedule can resume; no duplicate mutation |
| iOS background execution | Exercise Background App Refresh and Low Power Mode on a physical iPhone | No assumption of guaranteed execution; next foreground resume reliably drains work |
| Server-authoritative boundaries | Attempt offline checkout/order creation/payment confirmation/role or seller approval change | These operations remain unavailable or pending server confirmation; never display local optimistic success as final |
| Release APK | Install signed release APK, sign in, cache data, repeat offline/reconnect and account-isolation cases | Same behavior as debug build; secure session migration and background worker initialize without crashes |

## Data/security invariants

- Only a live Supabase session grants access. Local cache never authenticates a user.
- Every private SQLite read/write, cursor, and mutation is scoped to the active Supabase UID.
- Account identity is rechecked after asynchronous boundaries before applying results or sending queued mutations.
- Logout clears the Supabase session and private cache/outbox even when remote cleanup is unavailable.
- Server deltas are RLS-protected, bounded, sequence-ordered, replay-safe, and committed atomically with their cursor.
- Realtime is a wake-up optimization, not the durable recovery source.
- Unknown outbox mutation types are not executed.
- Exhausted/failed mutations are retained for explicit retry; no cleanup job silently discards user intent.
- Card/payment metadata, order creation/payment confirmation, roles, seller approval, and registration-fee state remain server-authoritative.
- Diagnostics expose counts/timestamps only; never log session tokens or private payloads.

## Current known online-only boundaries

- New saved-address creation until a server idempotency contract accepts a client-generated stable ID.
- Chat media/attachments until persistent local-file staging, resumable upload, and server-side attachment idempotency are implemented.
- Profile-photo upload and email identity changes.
- Payment-method changes, checkout, order creation, payment authorization/confirmation.
- Seller approval, role changes, and registration-fee state.

These are intentional safety boundaries, not claims of offline support.

## Final acceptance record

Do not mark the Flutter offline-first architecture production-verified until:
1. Flutter dependency resolution, formatting, analysis, full tests, and release builds pass.
2. All required Supabase migrations are verified applied and their RLS/trigger/feed contracts are tested.
3. The device matrix is executed on a physical Android release build and a physical iOS build.
4. Two-account isolation and two-device convergence are explicitly demonstrated.
5. Any failures have a linked issue or a verified fix; no unverified scenario is reported as passed.

The separate Next.js browser storefront requires its own authenticated IndexedDB/service-worker architecture and is not covered by this Flutter release gate.
