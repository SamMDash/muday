# Stage 10 — Full integration testing and production release

## Release safety decisions

- The Flutter Android release task requires a real release keystore and all four signing properties. The Gradle build now fails closed if the keystore, properties, or referenced file is missing.
- The GitHub release workflow validates the keystore password and alias before building. It never falls back to a debug-signed APK.
- Release tags must use semantic versions such as `v1.2.3`.
- iOS output from the current workflow is an unsigned verification artifact only. It is not attached to a GitHub Release and is not suitable for TestFlight or App Store distribution.
- The web verification job runs Node checkout-input tests, typechecks and builds the Next.js application. It does not build Flutter Web or deploy to GitHub Pages. The actual web deployment remains on the separate Vercel project.
- The normal verification workflow is manual-only. Routine commits do not consume GitHub Actions minutes.

## Required GitHub Actions secrets for Android signing

Configure these under GitHub repository Settings → Secrets and variables → Actions:

| Secret | Purpose |
|---|---|
| `ANDROID_KEYSTORE` | Base64-encoded release keystore file |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_PASSWORD` | Private-key password |
| `ANDROID_KEY_ALIAS` | Alias of the release key |

The keystore must be backed up securely outside GitHub. Never commit the keystore, `android/key.properties`, or signing passwords. Do not paste signing secrets into chat.

The release workflow also uses the existing app configuration secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_ANDROID_RELEASE_CLIENT_ID`, `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET`, and `CLOUDINARY_AVATAR_PRESET`.

## iOS distribution prerequisites

Before a signed iOS archive can be produced:

1. Configure Apple Developer team, distribution certificate and provisioning profile for bundle ID `com.mudayshop.app`.
2. Enable Push Notifications and Background Modes → Remote notifications for the Runner target.
3. Add the `aps-environment` entitlement through the correct provisioning profile.
4. Upload the APNs authentication key, Key ID and Team ID to Firebase Cloud Messaging.
5. Verify the Apple Sign In capability and associated-domain entitlement against the actual production domain.
6. Build and test a signed archive on macOS, then distribute through TestFlight before App Store submission.

No Apple signing identity, provisioning profile, or APNs private key is stored in the repository.

## Integration acceptance checklist

- [ ] Run the manual verification workflow: it executes the purchase/web security tests and a fresh PostgreSQL 15 container with the RLS, payment, fulfillment and order-integrity integration suite.
- [ ] Run Flutter static analysis, unit tests, widget tests and integration tests.
- [ ] Run the Node checkout-validation test suite, Next.js typecheck and production build.
- [ ] Exercise buyer and seller web workflows in a real browser against a staging/preview environment.
- [ ] Verify Supabase migration history, RLS, admin RPC authorization and Edge Function validation/replay behavior.
- [ ] Test concurrent stock reservation, order integrity and fulfillment transitions.
- [ ] Verify membership purchase/restore in sandbox and payment webhook idempotency; product-payment processing remains disabled until explicitly approved.
- [ ] Run the environment-gated Flutter buyer sign-in integration test with a dedicated staging account using `--dart-define=MUDAY_E2E_EMAIL=...` and `--dart-define=MUDAY_E2E_PASSWORD=...`.
- [ ] Add and execute seller product-creation/moderation and buyer order-checkout integration flows against a dedicated staging database; the old no-op seller integration file was removed rather than reporting false-positive passes.
- [ ] Install signed ABI-specific Android APKs on physical devices and test clean install, upgrade, notifications, deep links, offline cart sync and account isolation.
- [ ] Complete iOS signing, TestFlight distribution and foreground/background push tests.
- [ ] Verify the Next.js preview on the Muday2 Vercel project without changing the primary Vercel project or production custom domains.
- [ ] Resolve all critical security findings and prepare the final store-submission checklist.

## Checkout retry integrity

- Flutter order requests use a persisted, SHA-256-derived request fingerprint and a stable UUID idempotency key. A retry after a lost response reuses the same key rather than creating a second order.
- Cart lines are consolidated by product ID and quantities above the per-product limit are rejected before the authoritative database RPC.
- The order provider prevents concurrent duplicate submissions.
- The Flutter payment service now rejects both payment-intent creation and payment confirmation while product payments remain disabled.
- The live orders table now normalizes buyer-supplied creation timestamps and rejects buyer changes to order IDs or creation timestamps. Existing guards continue to protect pricing, item snapshots, payment state, shipping data and fulfillment status. Migration: `20261217075811_stage10_order_identity_immutability`.
- The web checkout action uses a separately tested normalizer that canonicalizes UUIDs, aggregates duplicate product lines, rejects invalid quantities, and discards all client-supplied price/name fields.

## Current release status

A production release is not being created by this hardening change. The Android signing secrets have not been verified from their values, iOS distribution signing is not configured in this repository, and physical-device acceptance tests still require execution. The workflow now prevents an unsigned/debug artifact from being represented as a production release.


## Phase 7 release-readiness updates

The authoritative roadmap's Phase 7 record is maintained in `docs/phase7-platform-quality-release.md`. The Phase 7 implementation pass also:

- Reconciles the Flutter-packaged, Next.js and public Astro legal text with the current seller-direct physical-goods order model; Stripe/Telebirr card processing for physical goods remains disabled.
- Removes the stale fixed membership price from public terms and requires the active Apple/Google purchase screen to disclose the current price and billing period.
- Adds a public account-deletion instruction page to the Astro marketing-site branch at `/account-deletion/`, linked from the footer, sitemap and privacy policy. The URL must be deployed and checked before entering it in Play Console.
- Rewrites the store-submission checklist around the current package ID, data disclosures, membership sandbox checks, account deletion and release-signing requirements.
- Moves GitHub Actions secret values out of inline shell-script interpolation and into step environment variables. Environment files are created using quoted `printf` arguments and restrictive file permissions; signing properties are also permission-restricted.

These changes are implementation-only. They do not mean the deletion flow has been fully exercised, public URLs are live, provider credentials are configured, or release artifacts have passed device review.


The Phase 7 release workflow now produces both a signed Android App Bundle (AAB) for Google Play and ABI-specific signed APKs for direct device testing. It validates that the AAB and APK outputs exist before artifact upload. This is a pipeline implementation change only; no release workflow was dispatched and no signing secret values were inspected in this work.

The account-deletion Edge Function now fails closed if order anonymization, any configured personal-data cleanup step, or Auth identity deletion fails. Its client-facing error is generic; focused source-contract tests are included in the manual verification workflow. These tests have not been run in this implementation pass.
