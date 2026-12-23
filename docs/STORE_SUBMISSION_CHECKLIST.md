# MUDAY — App Store and Google Play submission checklist

This checklist separates repository implementation from owner-controlled store, legal, signing and provider configuration. A checked code item does not mean the corresponding external console setting has been completed.

## Public policy and account-deletion URLs

- Privacy policy: https://mudayshop.com/privacy/
- Terms of service: https://mudayshop.com/terms/
- Account deletion instructions: https://mudayshop.com/account-deletion/
- Support: support@muday.com
- Legal: legal@muday.com

Before submission, open each URL in a private browser session and confirm it is publicly accessible, current, mobile-readable and consistent with the actual app behavior.

## Google Play Console

- [ ] Register the Android app under package ID `com.mudayshop.app`.
- [ ] Configure Play App Signing and upload the signed Android App Bundle (AAB) using the real upload keystore. Never upload a debug-signed build.
- [ ] Complete the Data safety form from the actual SDKs and runtime behavior. Current categories include account identifiers/contact details, user-generated content and product photos, delivery address/order details, purchase/subscription status, device/app diagnostics and optional analytics/crash reporting.
- [ ] Declare sharing with service providers only as applicable to the actual data flow: Supabase (backend/auth/database), Cloudinary (media), Firebase (push delivery when configured), and Google Play Billing (membership transactions). Physical-product card payment processing through Stripe/Telebirr is disabled; do not declare Stripe as an active physical-goods payment processor.
- [ ] Add the public account-deletion URL above in the Play Console account-deletion section and the privacy policy URL in the policy field.
- [ ] Complete target-audience, content-rating, ads and app-access declarations accurately.
- [ ] Provide reviewer access instructions and a test account if any material app area requires authentication.
- [ ] Review the Play pre-launch report and resolve blocking issues before production rollout.

## App Store Connect

- [ ] Enroll in the Apple Developer Program and configure the correct signing team for bundle ID `com.mudayshop.app`.
- [ ] Create the App Store Connect app record using the matching bundle ID.
- [ ] Complete App Privacy disclosures based on the shipped SDKs and actual collection/sharing behavior; reconcile them with `ios/Runner/PrivacyInfo.xcprivacy`.
- [ ] Add the public privacy policy URL and support contact.
- [ ] Add reviewer instructions and a dedicated review account where authentication is required. Do not include private customer credentials.
- [ ] Configure membership product metadata, localized descriptions, billing period, pricing and review screenshots. The purchase screen must clearly disclose price, period, renewal and terms before confirmation.
- [ ] Verify restore-purchase behavior and subscription state handling in Apple's sandbox.
- [ ] Complete TestFlight review with a signed archive before requesting App Store review.

## Membership purchase and product-order separation

- [ ] Test Apple StoreKit and Google Play Billing membership purchase, restore, cancellation/expiry and server notification handling in sandbox/test environments.
- [ ] Verify purchase receipt validation, account binding, replay protection and webhook idempotency.
- [ ] Confirm the app does not expose or invoke physical-product card payment flows. Product payments via Stripe/Telebirr remain disabled.
- [ ] Confirm buyer/seller order creation and fulfillment use the currently supported seller-direct arrangement and do not falsely display a successful gateway charge.
- [ ] Do not enable a payment provider by changing a client-side flag; any future product-payment launch requires a separately approved end-to-end settlement, refund, dispute and reconciliation design.

## Account deletion and privacy

- [ ] Confirm users can initiate account deletion inside the app from the documented account/settings path.
- [ ] Confirm the public account-deletion page explains both in-app deletion and the support-assisted alternative for users who cannot sign in.
- [ ] Verify deletion removes or anonymizes personal account data while retaining only records required for legitimate legal, fraud-prevention, financial or transaction-integrity obligations.
- [ ] Verify deletion behavior across Supabase Auth, profiles, buyer/seller profiles, addresses, carts, wishlists, notifications, messages and user-generated content according to the approved retention policy.
- [ ] Confirm privacy choices, analytics opt-out and crash-reporting opt-out behave as described in the policy.
- [ ] Review the privacy policy and terms with qualified legal counsel for the jurisdictions where the app will be offered.

## Verified app links and universal links

- [ ] Set `APPLE_DEVELOPER_TEAM_ID` in the Next.js production environment to the 10-character Apple Developer Team ID.
- [ ] Set `ANDROID_SHA256_CERT_FINGERPRINTS` to one or more colon-separated SHA-256 fingerprints. Include the Google Play App Signing certificate fingerprint, not only the upload-key fingerprint; separate multiple fingerprints with commas.
- [ ] Deploy the Next.js app to `app.mudayshop.com` and confirm both `https://app.mudayshop.com/.well-known/apple-app-site-association` and `https://app.mudayshop.com/.well-known/assetlinks.json` return HTTP 200 and valid JSON after configuration.
- [ ] Verify Android App Links and iOS Universal Links on physical devices after the association files are live.

The native app currently claims only its implemented HTTPS routes: product detail (`/product/*`, `/p/*`) and password reset (`/reset-password`). The browser-only `/auth/callback` route is intentionally not associated with the native app; native Supabase callbacks use `muday://auth`.

## Android signing and release artifact

Required GitHub Actions secrets:

| Secret | Purpose |
|---|---|
| `ANDROID_KEYSTORE` | Base64-encoded release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_PASSWORD` | Private-key password |
| `ANDROID_KEY_ALIAS` | Release key alias |

- [ ] Back up the keystore securely outside GitHub.
- [ ] Verify package ID, version name/code, release certificate SHA-1/SHA-256 and OAuth client registration.
- [ ] Build a signed, obfuscated AAB and inspect its manifest, permissions, signing certificate and Play upload compatibility.
- [ ] Retain the matching Android obfuscation symbol maps securely and confirm crash reports can be deobfuscated.
- [ ] Install and upgrade the release build on physical Android devices.

Never commit the keystore, `android/key.properties`, signing passwords, service-role keys, provider private keys or real environment files.

## iOS signing and release artifact

- [ ] Configure Apple Developer team, distribution certificate and provisioning profile for `com.mudayshop.app`.
- [ ] Confirm Sign in with Apple capability and associated-domain configuration.
- [ ] Configure Push Notifications capability, APNs key and matching Firebase project credentials if push notifications are enabled for release.
- [ ] Build a signed archive on macOS and validate entitlements, bundle ID, privacy manifest and required usage descriptions.
- [ ] Install through TestFlight and test on physical iPhone/iPad devices.

The current unsigned iOS workflow artifact is for verification only; it is not a TestFlight or App Store release.

## Final cross-platform acceptance

- [ ] Flutter analyzer, unit/widget/integration tests pass.
- [ ] Next.js checkout/security tests, typecheck and production build pass.
- [ ] PostgreSQL RLS, order integrity, inventory concurrency and Edge Function security tests pass.
- [ ] Authenticated buyer and seller journeys pass on a staging environment.
- [ ] Test Android and iOS sign-in, membership purchase/restore, notifications, deep links, offline cart synchronization and account isolation on physical devices.
- [ ] Test the Next.js storefront in current desktop and mobile browsers, including keyboard and screen-reader flows.
- [ ] Confirm Supabase backups, restore procedure, migration history, monitoring and incident contacts.
- [ ] Resolve critical/high security findings and review dependency vulnerabilities.
- [ ] Confirm production domains, provider configuration and rollback plan with the owner before any deployment or release.

## Release decision

No production deployment, store submission, production payment activation, database migration or DNS/provider change is authorized by this checklist alone. These actions require an explicit owner decision after the relevant acceptance gates are complete.
