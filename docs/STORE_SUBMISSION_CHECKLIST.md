# Zemen — Store Submission Checklist

Code-side compliance is implemented. Items below need the owner's accounts, credentials, or business decisions.

## Google Play Console
- [ ] Upload the release AAB (built with a real upload keystore; `key.properties` must exist at build time — debug signing is the local fallback only).
- [ ] Play App Signing: opt in, keep the upload key safe.
- [ ] Data safety form: answers below.
- [ ] Account deletion: add a web deletion URL in the designated Console field (the in-app flow exists; Apple/Play both require an out-of-app path too — host the profile-deletion page on the website).
- [ ] Privacy policy URL: host `assets/legal/*` content on a public page and paste the link.
- [ ] Content rating questionnaire, target audience, ads declaration.
- [ ] Pre-launch report review after first internal-test upload.

## App Store Connect
- [ ] Apple Developer Program membership + signing team set in Xcode (`CODE_SIGN_DEVELOPMENT_TEAM`).
- [ ] App Privacy labels: match `PrivacyInfo.xcprivacy` (purchase history — app functionality, linked, not tracking).
- [ ] Privacy policy URL in App Store metadata.
- [ ] Reviewer demo account with a funded test card noted in App Review notes; `delete-account` function must be reachable from that account.
- [ ] Subscription metadata: price, auto-renew disclosure (already shown in-app at `registration_fee_screen.dart:438`), terms links.

## Data safety answers (Play)
- Collected: name, email, address (order fulfillment), purchase history.
- Shared: Stripe (payment processing), Supabase (backend hosting).
- Not tracking, no ads, no data sale. Account deletion removes rows + auth record via edge function.

## Manual verification after release build (CI)
- Sign in → add to cart → checkout with test card `4242 4242 4242 4242` → order created only after `processCardPayment` succeeds.
- Delete account from Settings → confirm rows + auth user removed in Supabase.
