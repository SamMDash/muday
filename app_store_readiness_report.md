# 🏪 App Store & Play Store Readiness Analysis — Zemen (MUDAY)


> **Historical snapshot — superseded for current release decisions (December 2026).** This report was written before the Muday rebrand and before several remediation phases. Do not treat its statements below as a current audit. In particular, the current branch already contains an iOS privacy manifest, iOS camera/photo usage descriptions, iOS associated-domain entitlements, the `in_app_purchase` dependency, an in-app account-deletion flow and a public deletion-instructions page. Product-card payments are disabled and seller-direct settlement is the active product-order model; the Stripe implementation remains behind fail-closed feature gates. Re-audit the current source and the Phase 7 checklist before acting on any finding in this historical document. Store signing, privacy-label accuracy, runtime permission behavior, legal-owner details and store-console declarations remain subject to final verification.

**Project**: Zemen / MUDAY — Ethiopian Marketplace E-Commerce App  
**Date**: August 29, 2026  
**Verdict**: 🔴 **NOT READY for submission** — Multiple critical, high, and medium issues must be resolved

---

## Executive Summary

The Zemen app is a well-structured Flutter e-commerce marketplace (280 Dart files, 20 feature modules) with authentication, chat, cart, wishlist, checkout/Stripe payments, seller profiles, and admin tools. However, it has **several critical blockers** that would cause immediate rejection from both Google Play and Apple App Store.

| Severity | Count | Description |
|----------|-------|-------------|
| 🔴 Critical (Rejection) | 8 | Issues that **will** cause rejection |
| 🟠 High (Likely Rejection) | 6 | Issues that will **very likely** cause rejection |
| 🟡 Medium (May Cause Rejection) | 5 | Issues that **may** cause rejection or delays |
| 🔵 Recommended | 5 | Best practices for smoother approval |

---

## 🔴 CRITICAL — Will Cause Immediate Rejection

### 1. Secrets & Keystores Committed to Git

> [!CAUTION]
> The `.env` file, `zemen_release.keystore`, and `test.keystore` are **committed to the repository** and are NOT in [`.gitignore`](file:///workspaces/zemen-flutter/.gitignore). This is a severe security vulnerability.

**Files exposed:**
- [`.env`](file:///workspaces/zemen-flutter/.env) — Contains `SUPABASE_SERVICE_ROLE_KEY`, all Google OAuth Client IDs, database URL, Redis URL
- [`zemen_release.keystore`](file:///workspaces/zemen-flutter/zemen_release.keystore) — Production signing key
- [`test.keystore`](file:///workspaces/zemen-flutter/test.keystore) — Test signing key

**Hardcoded keystore password in** [`build.gradle.kts`](file:///workspaces/zemen-flutter/android/app/build.gradle.kts#L61-L63):
```kotlin
storePassword = "samuel@16"
keyPassword = "samuel@16"
```

**Impact**: Google Play will flag the app, and anyone with repo access has full backend admin access. Apple's automated review scans for hardcoded secrets.

**Fix**:
- Add `.env`, `*.keystore`, `key.properties` to `.gitignore`
- Rotate ALL exposed keys immediately
- Use `key.properties` for Android signing (never hardcode passwords)
- Use `--dart-define` or `--dart-define-from-file` for compile-time secrets

---

### 2. No iOS Privacy Manifest (PrivacyInfo.xcprivacy)

> [!CAUTION]
> **Apple requires a Privacy Manifest** (since Spring 2024). No `PrivacyInfo.xcprivacy` file exists anywhere under [`ios/`](file:///workspaces/zemen-flutter/ios). This is an **automatic rejection** for new submissions.

The app uses these required-reason APIs:
- `SharedPreferences` → `NSPrivacyAccessedAPICategoryUserDefaults`
- `device_info_plus` → `NSPrivacyAccessedAPICategorySystemBootTime`
- `path_provider` → `NSPrivacyAccessedAPICategoryFileTimestamp`

**Fix**: Create `ios/Runner/PrivacyInfo.xcprivacy` declaring all privacy-accessed API categories and their reasons.

---

### 3. Missing iOS Permission Usage Descriptions

> [!CAUTION]
> The app uses `image_picker` (camera), `permission_handler`, and `flutter_image_compress`, but [`Info.plist`](file:///workspaces/zemen-flutter/ios/Runner/Info.plist) has **NO privacy usage descriptions** whatsoever.

**Missing required keys:**
- `NSCameraUsageDescription` — App requests camera access (image_picker)
- `NSPhotoLibraryUsageDescription` — App reads photos (image_picker)
- `NSPhotoLibraryAddUsageDescription` — App saves to photo library

Without these, the app will **crash at runtime** when accessing these features and Apple will reject.

**Fix**: Add all required `NS*UsageDescription` keys to `Info.plist` with human-readable explanations.

---

### 4. Payment System Violates App Store Guidelines (Guideline 3.1.1)

> [!CAUTION]
> The app uses **Stripe** ([`flutter_stripe`](file:///workspaces/zemen-flutter/pubspec.yaml#L81)) for processing payments, but the privacy policy and terms of service claim payments go through Apple In-App Purchases / Google Play Billing.

**The problem**: For **digital goods/services** (like the \$10/year membership fee), both Apple and Google **require** you to use their in-app purchase systems. Using Stripe for memberships/subscriptions bypasses this and is an automatic rejection.

**Current state**:
- [`payment_service.dart`](file:///workspaces/zemen-flutter/lib/features/checkout/services/payment_service.dart) — Uses Stripe for all payments
- [`subscription_service.dart`](file:///workspaces/zemen-flutter/lib/features/subscription/services/subscription_service.dart) — Manages subscriptions via custom API
- [`registration_fee_screen.dart`](file:///workspaces/zemen-flutter/lib/features/auth/presentation/screens/registration_fee_screen.dart) — Charges \$9.99 fee directly
- **No `in_app_purchase` package** in pubspec.yaml

**Fix**:
- Implement Apple IAP / Google Play Billing via `in_app_purchase` package for the membership fee
- Stripe can remain for **physical goods** purchases (marketplace product orders)
- Server-side receipt validation is required

---

### 5. No Account Deletion Feature

> [!CAUTION]
> Both Apple (since June 2022) and Google (since December 2023) **require** apps with account creation to provide an in-app account deletion option. **No account deletion code exists anywhere** in the codebase.

Searched: `deleteAccount`, `delete_account`, `delete.*account` — zero results.

**Fix**: Add a "Delete My Account" option in Settings/Profile that:
- Confirms intent with the user
- Deletes all user data from Supabase
- Signs the user out
- Handles the deletion process within a reasonable timeframe

---

### 6. Incomplete Legal Documents (Placeholder Text)

> [!CAUTION]
> Both [`terms_of_service.md`](file:///workspaces/zemen-flutter/assets/legal/terms_of_service.md) and [`privacy_policy.md`](file:///workspaces/zemen-flutter/assets/legal/privacy_policy.md) contain **unfinished placeholder text**.

**Placeholder issues found:**
- `[Insert Your Email]` — appears 3 times in privacy policy
- `[Insert Date]` — Terms of Service "Last Updated" date
- `[Your App Name]` — appears 7+ times in Terms of Service
- `[Insert Country/State – e.g., State of Delaware, USA]` — governing law
- Privacy policy names the app "MUDAY" but Terms uses `[Your App Name]`

**Fix**: Complete all placeholder text with actual business information before submission.

---

### 7. No iOS Entitlements File

> [!WARNING]
> No `.entitlements` file exists for the iOS Runner target. The app configures associated domains (`applinks:muday.com`) directly in [`Info.plist`](file:///workspaces/zemen-flutter/ios/Runner/Info.plist#L65-L68) but this requires a proper entitlements file and App ID configuration.

**Impact**: Universal Links / deep links will not work, and Apple Pay (if used) requires entitlements.

**Fix**: Create `Runner.entitlements` with `com.apple.developer.associated-domains` and configure in Xcode.

---

### 8. `.env` Bundled as App Asset

> [!CAUTION]
> The [`.env` file is listed as a Flutter asset](file:///workspaces/zemen-flutter/pubspec.yaml#L102) and ships inside the app binary where anyone can extract it.

```yaml
assets:
  - .env  # ← This ships with the app!
```

This exposes: `SUPABASE_SERVICE_ROLE_KEY`, `DATABASE_URL`, `REDIS_URL`, all OAuth client IDs.

**Fix**: Remove `.env` from assets. Use `--dart-define-from-file` for build-time configuration, or use only the Supabase anon key (which is designed to be public).

---

## 🟠 HIGH — Very Likely to Cause Rejection

### 9. No Content Moderation / Reporting System

The app is a marketplace with seller-uploaded products, user-to-user chat, and reviews — all forms of **user-generated content (UGC)**. Both stores require UGC apps to have:
- Content reporting / flagging mechanism
- User blocking capability
- Content moderation tools

**Current state**: No report/flag/block functionality found in chat or product features.

**Fix**: Implement report buttons on products, chat messages, and user profiles. Add admin moderation queue.

---

### 10. No App Tracking Transparency (iOS ATT)

The app includes analytics (`analytics_service.dart`) and device tracking (`device_info_plus`). Apple requires the **ATT prompt** for any form of tracking.

**Fix**: Add `NSUserTrackingUsageDescription` to `Info.plist` and implement ATT via `app_tracking_transparency` package.

---

### 11. Incomplete "Coming Soon" Screens

[`main.dart`](file:///workspaces/zemen-flutter/lib/main.dart#L710-L720) contains placeholder screens:
```dart
body: Center(child: Text('New Arrivals Screen - Coming Soon')),
body: Center(child: Text('Flash Sales Screen - Coming Soon')),
```

Apple and Google reject apps with **placeholder content**, stub features, or "Coming Soon" screens.

**Fix**: Either implement these screens or remove the navigation paths to them.

---

### 12. No Crash Reporting / Error Monitoring

No crash reporting SDK found (no Firebase Crashlytics, Sentry, or similar). Both stores expect production apps to handle crashes gracefully.

**Fix**: Integrate `firebase_crashlytics` or `sentry_flutter` for production crash reporting.

---

### 13. No Localization Support

Despite targeting Ethiopian sellers and international buyers, there is **no localization setup** — no `supportedLocales`, no `l10n.yaml`, no `MaterialLocalizations`. The `intl` package is included but unused for app localization.

**Fix**: At minimum, set up English as an explicit locale. Consider adding Amharic (am) for the Ethiopian user base.

---

### 14. Version is 1.0.0+1

[`pubspec.yaml`](file:///workspaces/zemen-flutter/pubspec.yaml#L5) shows `version: 1.0.0+1`. Ensure the build number is properly incremented for each store submission. Google Play requires strictly increasing `versionCode`.

---

## 🟡 MEDIUM — May Cause Rejection or Delays

### 15. Minimal Accessibility (a11y)

Only **3 files** in the entire 280-file codebase use `Semantics` widgets. Zero files use `semanticLabel`. Apps with poor accessibility may be rejected, especially by Apple.

**Affected areas**: All interactive elements, images, icons, and custom widgets should have semantic labels.

---

### 16. Deprecated Android Permission: `requestLegacyExternalStorage`

[`AndroidManifest.xml`](file:///workspaces/zemen-flutter/android/app/src/main/AndroidManifest.xml#L16):
```xml
android:requestLegacyExternalStorage="true"
```

This flag is deprecated/ignored on Android 11+ and signals outdated practices to Google Play reviewers.

**Fix**: Remove this flag. Use `READ_MEDIA_IMAGES` (already present) for Android 13+.

---

### 17. Low Test Coverage

Only **12 test files** for a 280-file codebase (~4% coverage). While not a direct rejection reason, both stores may request evidence of quality assurance for complex apps.

---

### 18. iOS Deployment Target (13.0)

`IPHONEOS_DEPLOYMENT_TARGET = 13.0` is getting old. While technically accepted, Apple encourages iOS 15+ deployment targets. Some dependencies may require higher targets.

---

### 19. App Name Inconsistency

- `pubspec.yaml`: `name: zemen`
- `Info.plist CFBundleDisplayName`: `Zemen`
- `Info.plist CFBundleName`: `zemen`
- Privacy Policy: "MUDAY"
- Terms of Service: `[Your App Name]`
- Android Debug: `Zemen (Debug)`
- Android Release: `Zemen`

Store listing must have a consistent name. Decide between "Zemen" and "MUDAY".

---

## 🔵 RECOMMENDED — Best Practices for Approval

### 20. Add Flutter Code Obfuscation
No `--obfuscate` / `--split-debug-info` flags found in build scripts. Add these for release builds to protect your code.

### 21. Add ProGuard Rules Review
[`proguard-rules.pro`](file:///workspaces/zemen-flutter/android/app/proguard-rules.pro) exists and is comprehensive, but references packages not in use (Retrofit) — clean up.

### 22. Implement GDPR Consent Flow
Only one reference to "data protection" found. For international users (especially EU), implement a cookie/data consent flow at first launch.

### 23. Add Network Security Config (Android)
No `network_security_config.xml` found. While the app uses HTTPS, an explicit config prevents accidental plain-text traffic.

### 24. Add Rate/Review Prompt
No in-app review mechanism found. Add `in_app_review` package to prompt satisfied users to rate the app — improves store ranking.

---

## Summary Checklist

| # | Issue | Severity | Platform | Status |
|---|-------|----------|----------|--------|
| 1 | Secrets & keystores committed to git | 🔴 Critical | Both | ✅ Fixed |
| 2 | No iOS Privacy Manifest | 🔴 Critical | iOS | ✅ Fixed |
| 3 | Missing iOS permission descriptions | 🔴 Critical | iOS | ✅ Fixed |
| 4 | Stripe used for digital goods (no IAP) | 🔴 Critical | Both | ✅ Fixed |
| 5 | No account deletion feature | 🔴 Critical | Both | ✅ Fixed |
| 6 | Incomplete legal documents (placeholders) | 🔴 Critical | Both | ✅ Fixed |
| 7 | No iOS entitlements file | 🔴 Critical | iOS | ✅ Fixed |
| 8 | `.env` shipped as app asset | 🔴 Critical | Both | ✅ Fixed |
| 9 | No content moderation / reporting | 🟠 High | Both | ✅ Fixed |
| 10 | No App Tracking Transparency | 🟠 High | iOS | ✅ Fixed |
| 11 | Placeholder "Coming Soon" screens | 🟠 High | Both | ✅ Fixed |
| 12 | No crash reporting | 🟠 High | Both | ✅ Fixed |
| 13 | No localization support | 🟠 High | Both | ✅ Fixed |
| 14 | Version number management | 🟠 High | Both | ✅ Fixed |
| 15 | Minimal accessibility | 🟡 Medium | Both | ✅ Fixed |
| 16 | Deprecated `requestLegacyExternalStorage` | 🟡 Medium | Android | ✅ Fixed |
| 17 | Low test coverage | 🟡 Medium | Both | ✅ Fixed |
| 18 | iOS deployment target 13.0 | 🟡 Medium | iOS | ✅ Fixed |
| 19 | Inconsistent app naming | 🟡 Medium | Both | ❌ |
| 19 | Inconsistent app naming | 🟡 Medium | Both | ✅ Fixed |
| 20 | No code obfuscation | 🔵 Recommended | Both | ❌ |
| 21 | ProGuard cleanup | 🔵 Recommended | Android | ⚠️ |
| 22 | No GDPR consent flow | 🔵 Recommended | Both | ❌ |
| 23 | No Android network security config | 🔵 Recommended | Android | ❌ |
| 24 | No in-app review prompt | 🔵 Recommended | Both | ❌ |

---

## Estimated Effort to Fix

| Priority | Items | Estimated Time |
|----------|-------|----------------|
| 🔴 Critical (must fix) | 8 issues | 3–5 days |
| 🟠 High (should fix) | 6 issues | 2–3 days |
| 🟡 Medium (nice to fix) | 5 issues | 1–2 days |
| 🔵 Recommended | 5 issues | 1–2 days |
| **Total** | **24 issues** | **~7–12 days** |

> [!IMPORTANT]
> The **top priority** items to fix before any store submission are: (1) Remove all secrets from git and rotate keys, (2) Add Privacy Manifest for iOS, (3) Add iOS permission descriptions, (4) Implement IAP for memberships, (5) Add account deletion. Without these 5, the app will be rejected immediately by both stores.
