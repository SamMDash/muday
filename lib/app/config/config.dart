// Configuration file for environment-specific settings
// This allows us to use different settings in development, staging, and production

import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  // API version path component
  static const String apiVersion = '/api/v1';

  // Timeout duration for API requests in seconds
  static const int timeoutSeconds = 30;

  // Set to true to enable API request/response logging
  static bool get enableLogging =>
      dotenv.env['ENABLE_API_LOGGING'] == 'true' ||
      const String.fromEnvironment('ENABLE_API_LOGGING', defaultValue: 'false') ==
          'true';

  // Legacy members kept for compatibility during migration
  // TODO: Refactor callers to use Supabase directly and remove these
  static String get baseUrl => SupabaseConfig.url;
  static String get apiUrl => '${SupabaseConfig.url}/rest/v1';
  static String get authUrl => '${SupabaseConfig.url}/auth/v1';
  static String get productsUrl => '$apiUrl/products';
  static String get ordersUrl => '$apiUrl/orders';
  static String get navigationUrl => '$apiUrl/navigation';
  static String get cartUrl => '$apiUrl/carts';
  static String get wishlistUrl => '$apiUrl/wishlist';
  
  static String getUrl(String endpoint) => '$apiUrl$endpoint';
}

// OAuth configuration for social authentication
class OAuthConfig {
  // Use the Web Client ID for native Google Sign-In as the 'serverClientId'
  static String get googleWebClientId =>
      dotenv.env['GOOGLE_WEB_CLIENT_ID'] ??
      const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID',
          defaultValue: '');

  static String get googleAndroidClientId =>
      dotenv.env['GOOGLE_ANDROID_RELEASE_CLIENT_ID'] ??
      const String.fromEnvironment('GOOGLE_ANDROID_CLIENT_ID',
          defaultValue: '');

  static String get googleAndroidDebugClientId =>
      dotenv.env['GOOGLE_ANDROID_DEBUG_CLIENT_ID'] ??
      const String.fromEnvironment('GOOGLE_ANDROID_DEBUG_CLIENT_ID',
          defaultValue: '');

  static String get googleIOSClientId =>
      dotenv.env['GOOGLE_IOS_CLIENT_ID'] ??
      const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID',
          defaultValue: '');

  // Supabase Redirect URL for Android
  static const String supabaseRedirectUrl = 'zemen://auth';

  // Validate that OAuth credentials are configured
  static bool get isConfigured =>
      googleWebClientId.isNotEmpty &&
      googleAndroidClientId.isNotEmpty &&
      googleIOSClientId.isNotEmpty;
}

class CloudinaryConfig {
  static String get cloudName =>
      dotenv.env['CLOUDINARY_CLOUD_NAME'] ??
      const String.fromEnvironment('CLOUDINARY_CLOUD_NAME',
          defaultValue: 'djqujq4oj');

  static String get productUploadPreset =>
      dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ??
      const String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET',
          defaultValue: 'zemen_products');

  static String get avatarUploadPreset =>
      dotenv.env['CLOUDINARY_AVATAR_PRESET'] ??
      const String.fromEnvironment('CLOUDINARY_AVATAR_PRESET',
          defaultValue: 'zemen_avatars');

  static String get baseUrl =>
      'https://res.cloudinary.com/$cloudName/image/upload';
}

class SupabaseConfig {
  // Supabase project configuration
  static String get url =>
      dotenv.env['SUPABASE_URL'] ??
      const String.fromEnvironment('SUPABASE_URL',
          defaultValue: 'https://rqyudnsguyrelbgznaot.supabase.co');

  // Publishable key (anon key) - safe for client use
  static String get anonKey =>
      dotenv.env['SUPABASE_ANON_KEY'] ??
      const String.fromEnvironment('SUPABASE_ANON_KEY',
          defaultValue: 'sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT');

  // Platform and package identifiers for auth callback verification
  static String get iosBundleIdentifier =>
      dotenv.env['IOS_BUNDLE_ID'] ?? 'com.hibir.zemen';

  static String get androidPackageNameRelease =>
      dotenv.env['ANDROID_RELEASE_PACKAGE_NAME'] ?? 'com.hibir.zemen';

  static String get androidPackageNameDebug =>
      dotenv.env['ANDROID_DEBUG_PACKAGE_NAME'] ?? 'com.hibir.zemen.debug';

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=${androidPackageNameRelease}';

  static String get appStoreUrl =>
      dotenv.env['APP_STORE_URL'] ??
      const String.fromEnvironment('APP_STORE_URL', defaultValue: '');

  // Web origin for OAuth redirect
  static String get webOrigin =>
      dotenv.env['GOOGLE_WEB_ORIGIN'] ?? 'https://zemen.com';

  // Auth callback URL scheme
  static const String authCallbackScheme = 'zemen';
}

class AppConfig {
  // App environment
  static String get environment =>
      dotenv.env['ENVIRONMENT'] ??
      const String.fromEnvironment('ENVIRONMENT', defaultValue: 'development');

  // Feature toggles
  static bool get enableAnalytics =>
      dotenv.env['ENABLE_ANALYTICS'] == 'true' ||
      const String.fromEnvironment('ENABLE_ANALYTICS', defaultValue: 'false') ==
          'true';
}
