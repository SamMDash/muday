# Supabase & MUDAY Build Guide

This document provides detailed build instructions for the MUDAY Flutter app with full Supabase integration across Android (debug/release), iOS, and web.

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Configuration](#configuration)
3. [Development Builds](#development-builds)
4. [Release Builds](#release-builds)
5. [Platform-Specific Setup](#platform-specific-setup)
6. [Testing & Validation](#testing--validation)
7. [Troubleshooting](#troubleshooting)

---

## Prerequisites

- Flutter 3.7.0+ (`flutter --version`)
- Dart 3.7.0+ (included with Flutter)
- Android SDK 34+ (for Android builds)
- Xcode 15+ (for iOS builds)
- CocoaPods (for iOS dependencies)
- Valid Supabase project with auth configured (https://rqyudnsguyrelbgznaot.supabase.co)
- Google OAuth credentials for all platforms

### Flutter Environment Setup

```bash
flutter doctor -v
flutter pub upgrade --major-versions
```

---

## Configuration

### 1. Environment Variables

Copy and save your credentials in `.env` (local development only):

```bash
cp .env.example .env
```

**NEVER commit `.env` to version control.** The file should already be in `.gitignore`.

### 2. Supabase Credentials

All Supabase values are baked into the app defaults in [lib/app/config/config.dart](lib/app/config/config.dart):

- **Project URL:** `https://rqyudnsguyrelbgznaot.supabase.co`
- **Anon Key:** `sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT`
- **Service Role Key:** Set this only in backend secret storage; never commit it.

### 3. Google OAuth Client IDs

- **Web:** `22249591320-emkoltn6jo8ivusiqrg0q2dkmv53h1at.apps.googleusercontent.com`
- **Android Release:** `22249591320-capv7ni4ki6om0sj8diijs3pt7ilddd5.apps.googleusercontent.com`
- **Android Debug:** `22249591320-cuoovv6jh9nbp6kcjueeoj0lslnao93n.apps.googleusercontent.com`
- **iOS:** `22249591320-df06btbk9lu74t7ens46kj2qtoca4r0c.apps.googleusercontent.com`

---

## Development Builds

### Android Debug

```bash
# Clean and run on connected device or emulator
flutter clean
flutter pub get
flutter run -d <device-id>

# Or specify Android debug build:
flutter run --debug -d <device-id> \
  --dart-define=GOOGLE_ANDROID_DEBUG_CLIENT_ID=22249591320-cuoovv6jh9nbp6kcjueeoj0lslnao93n.apps.googleusercontent.com
```

**Debug Package Name:** `com.hibir.zemen.debug`

### iOS Debug

```bash
# Ensure pod dependencies are installed
cd ios
pod install --repo-update
cd ..

# Run on simulator or device
flutter run -d <device-id>

# Or with explicit iOS configuration:
flutter run -d <device-id> --verbose
```

**Bundle ID:** `com.hibir.zemen`

### Web Debug

```bash
# Chrome is default; can specify others
flutter run -d chrome --dart-define=GOOGLE_WEB_CLIENT_ID=22249591320-emkoltn6jo8ivusiqrg0q2dkmv53h1at.apps.googleusercontent.com
```

---

## Release Builds

### Android Release APK

```bash
flutter build apk --release \
  --dart-define=ENVIRONMENT=production \
  --dart-define=SUPABASE_URL=https://rqyudnsguyrelbgznaot.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=22249591320-capv7ni4ki6om0sj8diijs3pt7ilddd5.apps.googleusercontent.com
```

**Output:** `build/app/outputs/flutter-apk/app-release.apk`

**Release Package Name:** `com.hibir.zemen`

**Signing Verification:**
```bash
cd android
./gradlew signingReport
# Expected SHA-1: 0B:3B:55:9D:E6:F3:06:92:2A:48:D9:EB:B1:62:08:8B:07:0E:A3:F5
# Expected SHA-256: DC:CA:BF:ED:03:34:2A:20:77:68:40:75:98:73:11:0F:41:74:74:4C:55:2B:EA:0A:8D:D0:BC:E3:1E:B7:06:A6
```

### Android Release App Bundle (Google Play)

```bash
flutter build appbundle --release \
  --dart-define=ENVIRONMENT=production \
  --dart-define=SUPABASE_URL=https://rqyudnsguyrelbgznaot.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=22249591320-capv7ni4ki6om0sj8diijs3pt7ilddd5.apps.googleusercontent.com
```

**Output:** `build/app/outputs/bundle/release/app-release.aab`

### iOS Release

```bash
flutter build ios --release \
  --dart-define=ENVIRONMENT=production \
  --dart-define=SUPABASE_URL=https://rqyudnsguyrelbgznaot.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT \
  --dart-define=GOOGLE_IOS_CLIENT_ID=22249591320-df06btbk9lu74t7ens46kj2qtoca4r0c.apps.googleusercontent.com
```

**Output:** `build/ios/iphoneos/Runner.app`

**For App Store:**
```bash
cd ios
xcodebuild -workspace Runner.xcworkspace -scheme Runner -configuration Release -derivedDataPath build
cd build/Release-iphoneos
xcrun altool --upload-app --type ios --file Runner.ipa --signer-identity "Apple Distribution: ..." [API credentials]
```

### Web Release

```bash
flutter build web --release --web-renderer=skwasm \
  --dart-define=ENVIRONMENT=production \
  --dart-define=SUPABASE_URL=https://rqyudnsguyrelbgznaot.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT \
  --dart-define=GOOGLE_WEB_CLIENT_ID=22249591320-emkoltn6jo8ivusiqrg0q2dkmv53h1at.apps.googleusercontent.com \
  --base-href=/
```

**Output:** `build/web/`

**Deploy to static hosting (Netlify, Vercel, Firebase, etc.):**
```bash
# Example: Netlify
netlify deploy --prod --dir=build/web
# Example: Firebase
firebase deploy --only hosting
```

---

## Platform-Specific Setup

### Android

#### Debug & Release Package Names
- **Debug:** `com.hibir.zemen.debug`
- **Release:** `com.hibir.zemen`

#### Signing Configuration
Located in `android/app/build.gradle.kts`:
```kotlin
signingConfigs {
    release {
        keyAlias = "zemen_release"
        keyPassword = "..."
        storeFile = file("...")
        storePassword = "..."
    }
}
```

#### AndroidManifest.xml Updates
Add intent filter for Supabase OAuth callback in `android/app/src/main/AndroidManifest.xml`:
```xml
<intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="zemen" android:host="auth" />
</intent-filter>
```

### iOS

#### Bundle Identifier & Team ID
Located in `ios/Runner.xcodeproj/project.pbxproj`:
- **Bundle ID:** `com.hibir.zemen`
- **Team ID:** [Your Apple Team ID]

#### Info.plist Configuration
Add to `ios/Runner/Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>zemen</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>zemen</string>
        </array>
    </dict>
</array>
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>https</string>
</array>
```

#### Universal Links (Optional)
For Apple app site association, host `.well-known/apple-app-site-association` at https://app.mudayshop.com

### Web

#### index.html Configuration
Ensure `web/index.html` includes:
```html
<base href="/">
<meta name="description" content="Zemen - E-commerce platform">
<script src="https://accounts.google.com/gsi/client" async defer></script>
```

#### CORS & Security Headers
Configure on your hosting platform (Netlify, Firebase, etc.):
```
# Example (Netlify netlify.toml):
[[headers]]
  for = "/*"
  [headers.values]
    Content-Security-Policy = "default-src 'self' https://rqyudnsguyrelbgznaot.supabase.co; script-src 'self' 'unsafe-inline' https://accounts.google.com"
```

---

## Testing & Validation

### 1. Static Analysis

```bash
flutter analyze lib/shared/ --fatal-infos
```

### 2. Unit & Widget Tests

```bash
flutter test
```

### 3. Auth Flow Validation

**Test Scenario: Email/Password Login**
1. Launch app
2. Navigate to login screen
3. Enter test email: `test@example.com`
4. Enter password: `password123`
5. Verify successful auth and home screen load

**Test Scenario: Google Sign-In**
1. Launch app
2. Tap "Sign in with Google"
3. Complete Google OAuth flow
4. Verify user profile is populated
5. Verify session persists after restart

**Test Scenario: Deep Link / OAuth Callback**
- Android: `adb shell am start -a android.intent.action.VIEW -d "zemen://auth/callback?code=..."`
- iOS: Open from Xcode console or use custom scheme
- Web: Browser automatically handles redirect

### 4. Integration Tests

```bash
flutter drive --target=integration_test/user_flow_test.dart
```

### 5. Manual Testing on All Platforms

| Platform | Build | Command | Device |
|----------|-------|---------|--------|
| Android Debug | Debug | `flutter run -d <device-id>` | Phone/Emulator |
| Android Release | APK | `flutter install build/app/outputs/flutter-apk/app-release.apk` | Phone |
| iOS Debug | Debug | `flutter run -d <device-id>` | Simulator/Device |
| iOS Release | Archive | Xcode → Product → Archive | Device |
| Web Debug | Debug | `flutter run -d chrome` | Browser |
| Web Release | Prod | Run from `build/web` | Browser |

---

## Troubleshooting

### Common Issues

#### 1. "Google Sign-In failed: StatusCode=DEVELOPER_ERROR"
- **Cause:** Client ID mismatch or wrong package name for debug build
- **Fix:** Verify `com.hibir.zemen.debug` is used for debug builds and check Google Cloud Console for registered package + SHA-1
- **Check:** `./gradlew signingReport` to view current app SHA-1

#### 2. "Supabase initialization failed"
- **Cause:** Invalid Supabase URL or anon key
- **Fix:** Verify values in [lib/app/config/config.dart](lib/app/config/config.dart) or pass via `--dart-define`
- **Check:** `curl https://rqyudnsguyrelbgznaot.supabase.co/rest/v1/` should return 401 (expected)

#### 3. iOS: "CocoaPods dependency error"
- **Fix:**
  ```bash
  cd ios
  rm -rf Pods
  pod install --repo-update
  cd ..
  ```

#### 4. Web: "OAuth redirect URL mismatch"
- **Google JavaScript origin:** `https://app.mudayshop.com`
- **Google authorized redirect URI:** `https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`
- **Supabase Site URL:** `https://app.mudayshop.com`
- **Supabase Redirect URLs:** `https://app.mudayshop.com` and `https://app.mudayshop.com/**`

#### 5. Android: "Keystore not found" or signing error
- **Fix:** Ensure `android/app/key.properties` has correct paths or regenerate key
  ```bash
  keytool -genkey -v -keystore ~/keystore/zemen_release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias zemen_release
  ```

---

## Additional Resources

- **Supabase Docs:** https://supabase.com/docs
- **Flutter Build:** https://docs.flutter.dev/deployment/android, https://docs.flutter.dev/deployment/ios
- **Google OAuth:** https://developers.google.com/identity/protocols/oauth2
- **App Signing:** https://developer.android.com/studio/publish/app-signing

---

## Notes

- **One Supabase Project:** All builds (debug/release) use the same Supabase project
- **Separate Google Client IDs:** Debug and release Android use different Google OAuth client IDs due to package name + SHA-1 uniqueness
- **Environment Flag:** Use `--dart-define=ENVIRONMENT=production` for release builds to enable production-specific features
- **Secrets Security:** Service role key is never exposed in client code; backend-only operations should use it via Edge Functions or separate server

---

**Last Updated:** May 9, 2026
