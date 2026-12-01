// Configuration file for environment-specific settings
// This allows us to use different settings in development, staging, and production

import 'package:flutter_dotenv/flutter_dotenv.dart';

String? _dotenvValue(String key) {
    try {
        return dotenv.env[key];
    } catch (_) {
        return null;
    }
}

class ApiConfig {
  // API version path component
  static const String apiVersion = '/api/v1';

  // Timeout duration for API requests in seconds
  static const int timeoutSeconds = 30;

  // Set to true to enable API request/response logging
  static bool get enableLogging =>
      _dotenvValue('ENABLE_API_LOGGING') == 'true' ||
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
    // OAuth client IDs are public identifiers and are safe to embed in the app.
    // Environment values still take precedence for other Firebase/Supabase projects.
    static const String _defaultGoogleWebClientId =
            '1081265455818-4uf4jkd5klvdleivfhohmtj9tq7p43en.apps.googleusercontent.com';

  // Use the Web Client ID for native Google Sign-In as the 'serverClientId'
  static String get googleWebClientId =>
      _dotenvValue('GOOGLE_WEB_CLIENT_ID') ??
      const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID',
                    defaultValue: _defaultGoogleWebClientId);

  static String get googleAndroidClientId =>
      _dotenvValue('GOOGLE_ANDROID_RELEASE_CLIENT_ID') ??
      const String.fromEnvironment('GOOGLE_ANDROID_CLIENT_ID',
          defaultValue: '');

  static String get googleAndroidDebugClientId =>
      _dotenvValue('GOOGLE_ANDROID_DEBUG_CLIENT_ID') ??
      const String.fromEnvironment('GOOGLE_ANDROID_DEBUG_CLIENT_ID',
          defaultValue: '');

  static String get googleIOSClientId =>
      _dotenvValue('GOOGLE_IOS_CLIENT_ID') ??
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
      _dotenvValue('CLOUDINARY_CLOUD_NAME') ??
      const String.fromEnvironment('CLOUDINARY_CLOUD_NAME',
          defaultValue: 'djqujq4oj');

  static String get productUploadPreset =>
      _dotenvValue('CLOUDINARY_UPLOAD_PRESET') ??
      const String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET',
          defaultValue: 'zemen_products');

  static String get avatarUploadPreset =>
      _dotenvValue('CLOUDINARY_AVATAR_PRESET') ??
      const String.fromEnvironment('CLOUDINARY_AVATAR_PRESET',
          defaultValue: 'zemen_avatars');

  static String get baseUrl =>
      'https://res.cloudinary.com/$cloudName/image/upload';
}

class SupabaseConfig {
  // Supabase project configuration
  static String get url =>
      _dotenvValue('SUPABASE_URL') ??
      const String.fromEnvironment('SUPABASE_URL',
          defaultValue: 'https://rqyudnsguyrelbgznaot.supabase.co');

  // Publishable key (anon key) - safe for client use
  static String get anonKey =>
      _dotenvValue('SUPABASE_ANON_KEY') ??
      const String.fromEnvironment('SUPABASE_ANON_KEY',
          defaultValue: 'sb_publishable_LzzWqLkrEHdcKyMg0OHbTg_DdNELAmT');

  // Platform and package identifiers for auth callback verification
  static String get iosBundleIdentifier =>
      _dotenvValue('IOS_BUNDLE_ID') ?? 'com.hibir.zemen';

  static String get androidPackageNameRelease =>
      _dotenvValue('ANDROID_RELEASE_PACKAGE_NAME') ?? 'com.hibir.zemen';

  static String get androidPackageNameDebug =>
      _dotenvValue('ANDROID_DEBUG_PACKAGE_NAME') ?? 'com.hibir.zemen.debug';

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$androidPackageNameRelease';

  static String get appStoreUrl =>
      _dotenvValue('APP_STORE_URL') ??
      const String.fromEnvironment('APP_STORE_URL', defaultValue: '');

  // Web-app URL used as the OAuth redirect destination.
  static String get webOrigin =>
      _dotenvValue('GOOGLE_WEB_ORIGIN') ??
      const String.fromEnvironment(
        'GOOGLE_WEB_ORIGIN',
        defaultValue: 'https://app.mudayshop.com',
      );

  // Auth callback URL scheme
  static const String authCallbackScheme = 'zemen';
}

class AppConfig {
  // App environment
  static String get environment =>
      _dotenvValue('ENVIRONMENT') ??
      const String.fromEnvironment('ENVIRONMENT', defaultValue: 'development');

  // Feature toggles
  static bool get enableAnalytics =>
      _dotenvValue('ENABLE_ANALYTICS') == 'true' ||
      const String.fromEnvironment('ENABLE_ANALYTICS', defaultValue: 'false') ==
          'true';
}
