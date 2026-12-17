# Stage 9 — Performance, accessibility and platform quality

This stage hardens the Flutter and Next.js applications without changing production website domains, enabling product-payment processing, or modifying the Supabase production data model.

## Implemented

### Offline synchronization and account isolation
- Connectivity initialization is idempotent, handles initial network state, and safely dispatches reconnect callbacks.
- Connectivity status now evaluates every reported interface instead of trusting only the first result, preventing false-offline states when Wi-Fi/mobile appears later in the list.
- The native app shell now uses an accessible live-region offline banner with a 48dp Retry target and theme-aware, higher-contrast colors. Retry performs a fresh connectivity check; restored connectivity updates the provider and removes the banner automatically.
- The sync queue applies exponential retry backoff (10 seconds, doubling to a five-minute cap) and keeps backoff-delayed operations visible in pending counts.
- Sync processing preserves queue order when operations share a timestamp.
- Domain handlers support operations such as cart writes that cannot be replayed as arbitrary HTTP paths.
- Cart writes now persist exact quantities instead of increment operations. This makes a retry safe when a request succeeded remotely but the response was lost.
- Cart queue entries are account-bound. An operation for another signed-in account is deferred without consuming retry attempts.
- Cart state is reloaded on account changes; in-flight responses are discarded when the active account changes.
- Guest cart contents are merged into the signed-in account after that account's queued cart operations have been drained.
- The scheduler starts a pending sync immediately when it initializes while connectivity is already online.

### Performance and image caching
- Image-cache initialization is awaitable instead of relying on a fixed startup delay.
- Cache filenames use a stable SHA-256 URL key and a validated extension.
- Cache-size enforcement is guarded against overlapping cleanup runs and runs after new downloads.
- Cache clearing waits for initialization and uses asynchronous filesystem operations.
- The shared image widget now applies per-image decode dimensions, avoids sending a forced `no-cache` request header, and never writes signed image URLs or raw transport errors to logs/user-facing error text.
- Meaningful image instances can provide a semantic label for screen readers.
- File existence checks are asynchronous throughout the cache manager.
- Next.js image optimization now negotiates AVIF/WebP and retains optimized remote images for 24 hours.
- The in-memory cache now honors each entry's configured expiration, refreshes access timestamps for actual LRU eviction, and keeps the five-minute memory residency cap.
- Clearing the generic cache removes only cache-envelope entries; locale, theme, privacy-consent and other SharedPreferences values are preserved.
- The daily cleanup timer can be cancelled during app shutdown.

### Analytics and crash-reporting privacy
- Disabling analytics removes locally queued analytics events and prevents further queue flushing.
- Analytics connectivity handling recognizes Wi-Fi, mobile, Ethernet and VPN connections.
- Disabling crash reporting clears queued crash reports and breadcrumbs, and prevents future remote or local report submission.
- Existing Flutter and platform-level uncaught-error handlers are preserved rather than silently replaced.
- Analytics and crash-reporting opt-outs also clear stale persisted queues during startup.
- A completed sync is not marked as failed merely because a UI success callback throws.

### Localization and accessibility
- The Next.js storefront has a keyboard-accessible skip-to-content link, a focusable main landmark for loading/error states, and anchor scroll offsets that account for its sticky header.
- The MUDAY web app shell honors reduced-motion preferences and maintains visible keyboard focus styles.
- English and Amharic can be selected from Settings; the selection is persisted, with a system-default option.
- The primary navigation dock labels and accessibility hints follow the selected language.
- Product-card semantics announce the product, currency-aware price, rating/review count and sale status.
- Product-card image navigation and action controls use larger touch targets and semantic labels.

## Automated tests added
- Retry backoff timing and retry-limit behavior.
- Multi-interface connectivity result mapping.
- Cache entry TTL, expired-entry bypass and safe cache clearing without preference loss.
- Persisted language selection.
- Crash-report opt-out clearing the offline queue.

## Platform configuration review
- Android notification, network, camera and media permissions are present; Android screenshot protection is enabled by default until the remote policy is loaded.
- iOS camera/photo-library usage descriptions and remote-notification background mode are present.
- iOS push delivery still requires the account owner to configure the APNs authentication key and the matching Apple Developer push capability/provisioning profile. No signing credentials or APNs secrets are stored in this repository.
- Production Android signing and final store artifacts belong to Stage 10; a debug-signed fallback must not be treated as a production release.

## Device-level verification still required
- Exercise add, update, remove and clear cart actions in airplane mode, then reconnect and confirm exact quantities.
- Switch between two signed-in accounts while cart operations are queued and confirm no cross-account replay.
- Verify the selected language survives a cold restart on Android and iOS.
- Complete APNs setup and test foreground/background push delivery on a physical iOS device.
- Verify VoiceOver and TalkBack on the primary navigation dock and product cards.

The comprehensive GitHub Actions verification is intentionally run once after this stage's implementation is committed, not after individual edits.
