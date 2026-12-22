# Supabase Flutter Integration & Setup Guide

## 🎯 Overview

This project is fully integrated with Supabase as the primary backend, providing:
- **Authentication**: Email/password, Google, Apple, Phone/SMS
- **Database**: Postgres with Row-Level Security (RLS) policies
- **Storage**: Public buckets for product images and avatars
- **Realtime**: Subscriptions for chats and live updates
- **Edge Functions**: Custom backend logic (optional)

## 📋 Prerequisites

1. Flutter 3.7+ and Dart 3+
2. Supabase project already created at: `https://rqyudnsguyrelbgznaot.supabase.co`
3. Google OAuth credentials (web, Android debug/release, iOS)
4. Apple Sign-In configured (Teams ID, Services ID, Key ID)
5. Android keystore set up with release/debug fingerprints
6. iOS signing certificate and provisioning profile

## 🔧 Environment Setup

### 1. Configure Environment Variables

Copy `.env.example` to `.env` and fill in all values:

```bash
cp .env.example .env
```

**Required variables:**
```
# Supabase
SUPABASE_URL=https://rqyudnsguyrelbgznaot.supabase.co
SUPABASE_ANON_KEY=sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT
SUPABASE_SERVICE_ROLE_KEY=your_supabase_service_role_key_backend_only

# Google OAuth
GOOGLE_WEB_CLIENT_ID=USE_CURRENT_GOOGLE_OAUTH_CLIENT_ID_FROM_SECURE_CONFIGURATION
GOOGLE_ANDROID_DEBUG_CLIENT_ID=USE_CURRENT_GOOGLE_OAUTH_CLIENT_ID_FROM_SECURE_CONFIGURATION
GOOGLE_ANDROID_RELEASE_CLIENT_ID=USE_CURRENT_GOOGLE_OAUTH_CLIENT_ID_FROM_SECURE_CONFIGURATION
GOOGLE_IOS_CLIENT_ID=USE_CURRENT_GOOGLE_OAUTH_CLIENT_ID_FROM_SECURE_CONFIGURATION
GOOGLE_WEB_ORIGIN=https://app.mudayshop.com

# iOS
IOS_BUNDLE_ID=com.mudayshop.app

# Android
ANDROID_DEBUG_PACKAGE_NAME=com.mudayshop.app.debug
ANDROID_RELEASE_PACKAGE_NAME=com.mudayshop.app
ANDROID_DEBUG_SHA1=OBTAIN_FROM_CURRENT_DEBUG_KEYSTORE
ANDROID_DEBUG_SHA256=OBTAIN_FROM_CURRENT_DEBUG_KEYSTORE
ANDROID_RELEASE_SHA1=OBTAIN_FROM_CURRENT_RELEASE_KEYSTORE
ANDROID_RELEASE_SHA256=OBTAIN_FROM_CURRENT_RELEASE_KEYSTORE
```

### 2. Configure Supabase CLI

```bash
supabase login
supabase link --project-ref rqyudnsguyrelbgznaot
```

## 🚀 Build & Run Commands

### Android Debug Build

```bash
flutter run --debug \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=$GOOGLE_ANDROID_DEBUG_CLIENT_ID \
  -d <android-device-id>
```

### Android Release Build

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY \
  --dart-define=GOOGLE_ANDROID_CLIENT_ID=$GOOGLE_ANDROID_RELEASE_CLIENT_ID \
  --dart-define=ANDROID_RELEASE_PACKAGE_NAME=com.mudayshop.app
```

### iOS Debug Build

```bash
flutter run --debug \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY \
  --dart-define=GOOGLE_IOS_CLIENT_ID=$GOOGLE_IOS_CLIENT_ID \
  -d <ios-device-id>
```

### iOS Release Build

```bash
flutter build ipa --release \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY \
  --dart-define=GOOGLE_IOS_CLIENT_ID=$GOOGLE_IOS_CLIENT_ID
```

### Web Build

```bash
flutter build web --release \
  --dart-define=SUPABASE_URL=$SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY \
  --dart-define=GOOGLE_WEB_CLIENT_ID=$GOOGLE_WEB_CLIENT_ID \
  --base-href=/
```

## 🔐 Authentication Flows

### Email/Password Sign-In
```dart
final sessionManager = ref.read(sessionManagerProvider.notifier);
await sessionManager.login(
  email: 'user@example.com',
  password: 'securePassword123',
);
```

### Google Sign-In
Automatically handled via `SupabaseAuthProvider` using platform-specific Google Sign-In SDKs.

### Apple Sign-In
- **iOS**: Native Sign-In with Apple
- **Web**: Supabase OAuth via browser
- **Android**: Supabase OAuth via web flow

### Phone/SMS Sign-In
```dart
// Step 1: Request OTP
await sessionManager.signInWithPhone('+1234567890');

// Step 2: Verify OTP
await sessionManager.verifyPhoneOtp(
  phoneNumber: '+1234567890',
  otp: '123456',
);
```

## 📊 Database Schema

### Core Tables (Phase 3)
- **profiles**: User profiles, roles, seller info
- **products**: Product catalog with variants
- **carts** & **cart_items**: Shopping cart
- **orders** & **order_items**: Order management
- **reviews**: Product reviews & ratings
- **addresses**: User shipping/billing addresses
- **payment_methods**: Stored payment methods
- **chats** & **chat_messages**: Seller-buyer messaging
- **coupons** & **coupon_usage**: Promotional codes
- **analytics_events**: App analytics
- **notifications**: User notifications
- **wishlists**: Saved products

### RLS Policies
All tables are protected with Row-Level Security. Key policies:
- **Profiles**: Public read, user owns write
- **Products**: Public read active, seller owns write
- **Orders**: User owns read/write, admin all
- **Chats**: Participants read/write, buyer creates
- **Storage buckets**: Public read, auth upload

## 🔄 Realtime Subscriptions

```dart
// Listen to product updates (seller only)
_client
  .from('products')
  .on(RealtimeListenTypes.all, ProtectedSchema.insert, (payload) {
    print('New product added: ${payload.newRecord}');
  })
  .subscribe();

// Listen to chat messages
_client
  .from('chat_messages')
  .on(RealtimeListenTypes.all, ProtectedSchema.insert, (payload) {
    print('New message: ${payload.newRecord}');
  })
  .eq('chat_id', chatId)
  .subscribe();
```

## 🛠️ Common Tasks

### Upload Product Image

```dart
final userId = _client.auth.currentUser!.id;
await _client.storage
  .from('product-images')
  .upload('$userId/product.jpg', imageFile);

final imageUrl = _client.storage
  .from('product-images')
  .getPublicUrl('$userId/product.jpg');
```

### Create Coupon

```dart
await _client.from('coupons').insert({
  'code': 'SAVE10',
  'discount_type': 'percentage',
  'discount_value': 10,
  'valid_from': DateTime.now().toIso8601String(),
  'valid_until': DateTime.now().add(Duration(days: 30)).toIso8601String(),
  'is_active': true,
});
```

### Query with RLS

```dart
// Automatically filters based on authenticated user's RLS policies
final orders = await _client
  .from('orders')
  .select()
  .order('created_at', ascending: false)
  .limit(10);
```

## 🧪 Testing

### Unit Tests
```bash
flutter test
```

### Running All Tests
Ensure `TestWidgetsFlutterBinding.ensureInitialized()` is called in test setup.

### Manual Testing Checklist
- [ ] Email/password sign-in/sign-up works
- [ ] Google sign-in works on all platforms
- [ ] Apple sign-in works on iOS
- [ ] Phone OTP sign-in works
- [ ] Add to cart works
- [ ] Create order works
- [ ] Read/write profile works
- [ ] Upload avatar works
- [ ] Send chat message works
- [ ] RLS blocks unauthorized access (manual Supabase Studio test)

## 📱 Platform-Specific Setup

### Android
1. Package names: `com.mudayshop.app.debug` (debug), `com.mudayshop.app` (release)
2. SHA fingerprints registered in Google Cloud Console
3. Intent filter for Supabase callback in AndroidManifest.xml ✅
4. Signing configuration in android/app/build.gradle.kts ✅

### iOS
1. Bundle ID: `com.mudayshop.app`
2. URL scheme configured for Supabase callback ✅
3. Apple Sign-In capability enabled in Xcode ✅
4. Signing certificate and provisioning profile set up ✅

### Web (Vercel production)
1. Google Cloud **Authorized JavaScript origin**: `https://app.mudayshop.com`.
2. Google Cloud **Authorized redirect URI**: `https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`.
3. Supabase Auth **Site URL**: `https://app.mudayshop.com`.
4. Supabase Auth **Redirect URLs**: add `https://app.mudayshop.com` and `https://app.mudayshop.com/**`.
5. The marketing website `https://mudayshop.com` is not the OAuth return destination.
3. Google Sign-In SDK loaded in index.html ✅

## 🚨 Troubleshooting

### "Supabase initialization failed"
- Check SUPABASE_URL and SUPABASE_ANON_KEY in config
- Verify Supabase project is accessible
- Check network connectivity

### "RLS policy blocks query"
- Verify user is authenticated
- Check RLS policy in Supabase Studio
- Ensure user belongs to correct role

### "Google sign-in fails"
- Verify Client ID is correct for platform (web/iOS/Android debug/release)
- Check SHA-1 fingerprint registered for Android
- Verify bundle ID for iOS
- Check Supabase project Google OAuth provider is enabled

### "OTP not received"
- Verify phone number format (e.g., +1234567890)
- Check Supabase SMS provider is configured
- Check phone provider settings

## 📚 Resources

- [Supabase Docs](https://supabase.com/docs)
- [Flutter Supabase SDK](https://github.com/supabase/supabase-flutter)
- [RLS Security Best Practices](https://supabase.com/docs/guides/security/row-level-security)
- [Supabase Auth Providers](https://supabase.com/docs/guides/auth)

## 🔄 Future Work

- [ ] Implement Edge Functions for payment webhook handling
- [ ] Add multi-language support with i18n
- [ ] Set up CI/CD pipeline for automated builds
- [ ] Implement push notifications via Firebase Cloud Messaging
- [ ] Add offline-first caching layer
- [ ] Performance optimization for large product catalogs
