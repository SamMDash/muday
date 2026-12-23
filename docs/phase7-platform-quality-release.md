# Phase 7 — Platform quality, integration testing and production release

**Working branch:** `feat/ethiopian-luxe`
**Native app:** Flutter Android/iOS (`com.mudayshop.app`)
**Browser commerce:** Next.js (`apps/web`, intended `app.mudayshop.com`)
**Marketing website:** Astro (`SamMDash/muday-website`, intended `mudayshop.com`)
**Backend:** existing Supabase project; no project reset or production migration is authorized by this phase record.

## Purpose

Phase 7 consolidates the release-safety work across the native app, Next.js storefront, Astro marketing site and Supabase integration. It prepares repeatable acceptance checks, aligns public legal/store disclosures with actual product behavior, and records the owner-controlled steps required before deployment or store submission.

The user has requested implementation first and will arrange verification later. This record therefore distinguishes implementation from tests, external provider setup and release approval; no test/build/device check is claimed as passed unless separately recorded with evidence.

## Non-negotiable release guardrails

- Preserve the approved Muday black-and-gold Ethiopian-luxe identity and Ethiopian pattern/Tibeb artwork.
- Keep Flutter as the native Android/iOS app, Next.js as browser commerce and Astro as the public marketing site.
- Retain the existing Supabase project, data and identity configuration.
- Keep physical-product card/Stripe/Telebirr payment processing disabled. Seller-direct settlement remains the current product-order model.
- Keep Apple StoreKit / Google Play Billing membership purchases separate from physical-goods order settlement.
- Do not change production domains, DNS, Vercel project assignments, production secrets, Supabase production settings, release signing credentials, or store listings without explicit owner approval.
- Never represent an unsigned iOS artifact or debug-signed Android APK as a production release.
- Do not create a production deployment, publish a store release, or apply a production migration as part of implementation-only work.

## Implemented in this phase

### Public policy and store-disclosure alignment

- Updated the packaged Flutter privacy and terms documents and the Next.js app's source Markdown so they no longer claim that physical marketplace orders are processed through Stripe/card gateways.
- Clarified that physical product orders currently use the seller-direct arrangement and that Stripe/Telebirr product-card processing remains disabled.
- Removed the hard-coded annual membership price from the terms. The applicable membership price, period and benefits must be shown in the relevant Apple/Google purchase flow before confirmation.
- Clarified that membership purchases are distinct from physical product payments and are handled through Apple/Google store billing.
- Reworded account-deletion retention statements so they do not promise that every transaction, audit or chat record is immediately erased; legitimate legal, security, dispute and transaction-integrity retention may apply.
- Rebuilt the store-submission checklist around current package IDs, public policy URLs, accurate data-safety disclosures, membership sandbox testing, account deletion and separate product-payment rails.

### Public account-deletion instructions

- Added a public Astro page at `/account-deletion/` describing the in-app deletion path and support-assisted request path for users who cannot sign in.
- Added the page to the marketing-site footer, sitemap and privacy-policy cross-link.
- The page instructs users not to email passwords, one-time codes or payment credentials and explains that certain records may be retained where legally or operationally required.
- The published deletion instructions now match the actual Flutter Settings navigation: **Settings → Account actions → Delete account**.
- The corresponding public URL is intended for the Play Console account-deletion declaration once the page is deployed and confirmed publicly accessible.

### Account-deletion reliability

- The Supabase `delete-account` Edge Function now fails closed when order anonymization, any configured personal-data cleanup step, or Auth identity deletion fails. It no longer reports success after silently skipping a failed cleanup operation.
- The cleanup list now targets only tables present in the repository schema. Cart and wishlist line items are stored as JSONB on their parent rows; nonexistent `cart_items` and `user_addresses` table references were removed so fail-closed handling does not block valid deletions.
- Client-facing failure responses are generic and do not expose raw database/provider error details; server logs retain only the failing table and error code where available.
- Added focused source-contract tests for requester authentication, administrator-only cross-account deletion, cleanup failure handling, deletion ordering and generic error responses, and included them in the manual verification workflow.

### CI workflow secret-handling hardening

- Removed secret-value interpolation from GitHub Actions shell-script bodies in the verification and Android/iOS/web release workflows.
- Secret values are supplied through step environment variables and written to temporary environment files using fixed-format `printf` arguments, avoiding shell-source injection from interpolated values.
- Temporary environment and Android signing-property files are created with restrictive file permissions.

### Existing release-safety controls retained

- Android release builds fail closed without `android/key.properties`, all four signing values and the referenced keystore file.
- The manual Android release workflow now builds both a signed Play-ready AAB and ABI-specific signed APKs with Dart obfuscation enabled, validates that both artifact types exist, and uploads both to workflow storage / the GitHub release.
- Android obfuscation symbol maps are uploaded separately as a private workflow artifact (90-day retention) for crash deobfuscation; they are not attached to the public GitHub release.
- The release workflow validates the keystore password and alias and does not fall back to debug signing.
- Release tags are required to use semantic versioning.
- The current iOS workflow artifact is unsigned verification output only; signed TestFlight/App Store distribution requires Apple team, certificate, provisioning profile and APNs capability configuration.
- The normal repository verification workflow remains manual-dispatch only; routine pushes do not trigger it.

### Permission and store-metadata audit

- Updated the Flutter package description to identify MUDAY as the Ethiopian cultural marketplace. The internal Dart package identifier remains `zemen` because it is used by existing Dart import paths; it is not the Android application ID or iOS bundle identifier, both of which are `com.mudayshop.app`.
- Removed the unnecessary App Tracking Transparency prompt from startup: the inspected analytics implementation sends first-party events to the Muday Supabase backend, and no caller of the advertising-identifier accessor or cross-app tracking flow was found. Analytics remains governed by the in-app privacy preference; no ATT prompt is presented for this first-party analytics path.
- Removed the iOS microphone usage description and Android video-library permission: the inspected seller-registration media flow captures/selects still images, and no microphone/video-capture flow was found. Camera and photo-library permissions remain for seller image uploads.
- Kept the dormant Stripe code/dependency intact rather than risk removing a transitive platform integration mid-release. It remains disabled by default and guarded by both client and server feature flags; this is not authorization to enable product payments.
- Marked the old `app_store_readiness_report.md` as a historical snapshot because it contains findings already addressed by later phases and must not be used as the current submission checklist.

### iOS release workflow correction

- Added the missing tracked `ios/Podfile` using Flutter's standard CocoaPods integration and aligned the iOS deployment target to 15.0, matching the Xcode project settings.
- Removed the release workflow's fragile `sed`/append mutation of a nonexistent Podfile. The previous step would fail before the unsigned iOS archive could be built.
- Restricted permissions on the decoded Android release keystore, scoped the base64 keystore secret to its decode step only, and added unconditional cleanup of temporary Android signing files and app environment files before artifact-upload actions run.
- Added unconditional cleanup of the temporary iOS app environment file before the unsigned IPA artifact-upload action runs.
- These are source/configuration corrections only; no iOS or Android build has been run.

### Verified app-link association endpoints

- Added dynamic Next.js routes for `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` on the app storefront host.
- Apple association is generated from `APPLE_DEVELOPER_TEAM_ID` and binds the Team ID to `com.mudayshop.app` for product, short-product and password-reset paths.
- Android association is generated from `ANDROID_SHA256_CERT_FINGERPRINTS` and binds the release package `com.mudayshop.app` to the supplied SHA-256 signing-certificate fingerprints. Multiple fingerprints are supported for key rotation.
- Both endpoints return HTTP 503 with `Cache-Control: no-store` until valid owner-provided values exist; they never publish placeholder signing identities. Once configured, they return JSON with cache headers.
- Android fingerprint must include the Google Play App Signing certificate (not merely the upload certificate) for Play-distributed builds. Apple Team ID and certificate details remain owner-controlled release inputs.
- Documented both server-only variables in `apps/web/.env.example`; no production values were added.
- Compared the native Android manifest and Flutter GoRouter route table. Removed `/auth/callback` from Android App Links and Apple's AASA because the web callback is not a native GoRouter route. Native Supabase callbacks continue to use the explicit `muday://auth` scheme. The verified HTTPS associations now cover only native-supported product and password-reset routes.

## Cross-platform acceptance plan

### Backend and data integrity
- Verify Supabase migration history and schema state against the intended release commit.
- Run RLS and privileged RPC authorization checks with buyer, seller and administrator identities.
- Exercise Edge Function authentication, validation, replay protection and webhook idempotency.
- Test concurrent stock reservation, checkout retry, cancellation, fulfillment transitions and account isolation against a disposable/staging database.
- Verify backup retention, restore procedure, operational monitoring and incident contacts.

### Flutter Android/iOS
- Run Flutter analysis, unit/widget/integration tests and platform builds.
- Verify sign-in, account deletion, membership purchase/restore, push notifications, deep links, offline cart sync and cross-account isolation on physical devices.
- Complete Android release signing and validate the AAB, package ID, permissions and signing fingerprints.
- Complete iOS signing, entitlements, APNs setup and TestFlight review.

### Next.js browser commerce
- Run checkout/security tests, TypeScript typecheck and production build.
- Exercise authenticated buyer and seller workflows in a real browser against staging/preview.
- Check responsive layouts, keyboard navigation, screen-reader semantics, contrast, image delivery and error/empty/loading states.
- Verify order/address ownership, seller moderation, fulfillment, returns and idempotent checkout.

### Astro marketing website
- Run Astro check/build and crawl the public site.
- Verify the account-deletion, privacy, terms and contact URLs in a private browser session.
- Review mobile/desktop layouts, keyboard navigation, page metadata, sitemap and canonical URLs.
- Confirm the public support/legal mailboxes are monitored before listing them in store metadata.

## Owner-controlled release gates

- [ ] Confirm Google Play Console ownership, package registration and Play App Signing.
- [ ] Confirm Apple Developer Program membership, App Store Connect record and signing team.
- [ ] Configure and securely back up Android signing credentials.
- [ ] Configure Apple distribution signing, provisioning profiles and APNs.
- [ ] Verify Google/Apple OAuth and store membership products for the final package/bundle identifiers.
- [ ] Set `APPLE_DEVELOPER_TEAM_ID` and `ANDROID_SHA256_CERT_FINGERPRINTS` in the intended Next.js production environment, then verify the live association endpoints.
- [ ] Confirm public policy and account-deletion URLs are deployed and reachable.
- [ ] Complete store Data safety / App Privacy disclosures against actual SDK behavior.
- [ ] Review legal policy and terms with qualified counsel for launch jurisdictions.
- [ ] Complete sandbox membership purchase/restore and server notification checks.
- [ ] Obtain explicit approval before any production deployment, production migration, product-payment activation or store submission.

## Verification status

The implementation work for Phase 7 is complete on the working branches. The user has deferred verification until a later pass. Flutter analysis/tests, Android/iOS builds, Next.js tests/typecheck/build, Astro checks/build, database integration tests, browser/device checks, signing validation and store-console checks remain unclaimed and are not represented as passed.

GitHub Actions usage and Vercel deployment quotas have previously constrained verification/deployment. These infrastructure limits must not be misreported as source-code test failures or successful builds.

## Progress

- [x] Align Flutter-packaged, Next.js and Astro public legal copy with the current payment model.
- [x] Remove stale fixed membership pricing from the published terms.
- [x] Reconcile account-deletion retention language with legitimate record-retention obligations.
- [x] Modernize the store-submission checklist.
- [x] Publish public account-deletion instructions in the Astro site source and add footer/sitemap/privacy links.
- [x] Make account deletion fail closed on incomplete cleanup and add security contract coverage.
- [x] Harden GitHub Actions secret handling in verification and release workflows.
- [x] Add signed Android App Bundle generation, Dart obfuscation and artifact validation to the release workflow.
- [x] Preserve Android fail-closed release signing and unsigned-iOS-artifact guardrails.
- [x] Complete implementation-level cross-platform release configuration audit and remediation.
- [x] Align verified app-link declarations with the actual native route table.
- [x] Document owner-supplied app-link association variables without setting production secrets.
- [ ] Run the deferred automated, integration, browser and device verification pass.
- [ ] Complete owner-controlled provider, signing, store and deployment gates.

**Phase 7 implementation: complete.** **Release acceptance: pending the explicitly deferred verification and owner-controlled gates above.**
