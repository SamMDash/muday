# Stage 8 — Messaging, notifications and analytics

## Messaging and read receipts

- The database enforces recipient-only, one-way read-receipt updates; message content and conversation identity are immutable to clients.
- Flutter product conversations use Realtime refresh with a fallback refresh and immediately update local read receipts after a successful server update.
- The chat inbox now subscribes to authenticated chat-message changes, debounces refreshes, merges updated conversation previews with older paginated conversations, and refreshes unread counts.
- Inbox requests and Realtime subscriptions are isolated by signed-in user. Account changes cancel the old channel and stale requests cannot populate the new account's inbox.

## Notifications and push delivery

- Notification Realtime subscribes before the initial snapshot; server snapshots preserve new Realtime-only inserts and deduplicate by notification ID.
- Fetch, pagination, read, delete, preference and push-token operations check the initiating account before applying asynchronous results.
- Sign-out resets notification state and the active subscription.
- Android FCM delivery has been verified end-to-end on the user's physical Android device. iOS remote push remains dependent on APNs configuration in Firebase.
- The database dispatch trigger reads its shared secret from Supabase Vault. Verification confirms the trigger arguments no longer contain the secret and the Vault entry and Vault-backed function are present.

## Blocking and content reporting

- User blocking is persisted in Supabase and scoped by RLS to the blocker.
- The database prevents messaging in either direction after a block.
- Restrictive authenticated RLS policies hide the blocker's blocked seller's catalogue items and seller profile. A live rollback test returned zero visible products and zero visible seller-profile rows for the blocked seller; the test block was rolled back.
- Added a Blocked accounts screen, Settings entry and route so users can inspect their list and unblock accounts.
- The chat block action now targets the other participant, including when the current user is the seller. Self-profile block/report controls are hidden.
- Product, seller, chat-message and review reports use the same content_reports pipeline. Review reporting no longer writes only to the legacy review_reports table.
- Reporting remains available to signed-in users with limited marketplace access; it is not incorrectly blocked by the registration-fee gate.
- The report submission dialog requires an authenticated user and does not promise an unsupported 24-hour review SLA.
- Admin report filtering now supersedes in-flight requests safely when the filter changes; stale responses cannot overwrite the newly selected queue.

## Administration and analytics

- B7 admin metrics, audit trail, crash-report console, user/seller management, product moderation, content-report review and screenshot policy were completed as part of the preceding seller/admin stage.
- Currency-aware seller analytics and the Next.js aggregated admin analytics are in place.

## Database migration

- 20261217035648_stage8_hide_blocked_seller_content

## Verification boundary

Database RLS behavior and the Vault-backed push-secret arrangement were checked against the live Supabase project. Android FCM delivery was previously confirmed on a physical device. Flutter changes in this increment still require the single comprehensive Stage 8 verification run; the previous GitHub Actions attempt had no runner assigned and executed no tests.
