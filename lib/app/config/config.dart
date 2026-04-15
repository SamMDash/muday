// Configuration file for environment-specific settings
// This allows us to use different settings in development, staging, and production
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  // Base URL for API requests that can be overridden at build time.
  // On web, avoid browser localhost defaults by resolving a web-safe base URL.
  static String get baseUrl {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredBaseUrl.isNotEmpty) {
      return configuredBaseUrl;
    }

    if (!kIsWeb) {
      return 'http://localhost:5000';
    }

    final webHost = Uri.base.host;
    if (webHost == 'localhost' || webHost == '127.0.0.1') {
      return 'http://localhost:5000';
    }

    final codespacesHostMatch = RegExp(
      r'^(.*)-\d+\.app\.github\.dev$',
    ).firstMatch(webHost);
    if (codespacesHostMatch != null && codespacesHostMatch.groupCount >= 1) {
      final hostPrefix = codespacesHostMatch.group(1)!;
      return '${Uri.base.scheme}://$hostPrefix-5000.app.github.dev';
    }

    return Uri.base.origin;
  }

  // API version path component
  static const String apiVersion = '/api/v1';

  // Full API URL to use for requests
  static String get apiUrl => '$baseUrl$apiVersion';

  // Optional public image CDN/storage base URL used when backend returns object keys
  static const String imageBaseUrl = String.fromEnvironment(
    'IMAGE_PUBLIC_BASE_URL',
    defaultValue: '',
  );
  // Specific endpoint URLs
  static String get productsUrl => '$apiUrl/products';
  static String get authUrl => '$apiUrl/auth';
  static String get cartUrl => '$apiUrl/cart';
  static String get wishlistUrl => '$apiUrl/wishlist';
  static String get ordersUrl => '$apiUrl/orders';
  static String get paymentsUrl => '$apiUrl/payment';
  static String get navigationUrl => '$apiUrl/navigation';
  static String get catalogUrl => '$apiUrl/catalog';
  // Timeout duration for API requests in seconds
  static const int timeoutSeconds = 30;

  // Set to true to enable API request/response logging
  static const bool enableLogging = true;

  // Helper method to construct URLs for endpoints not defined above
  static String getUrl(String endpoint) => '$apiUrl$endpoint';
}

// OAuth configuration for social authentication
// SECURITY: OAuth credentials MUST be provided via environment variables
// Never commit actual credentials to version control
class OAuthConfig {
  // Google OAuth client IDs for different platforms
  // Set these via --dart-define or .env file (for development only)
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '', // SECURITY: No default - must be provided at build time
  );

  static const String googleAndroidClientId = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
    defaultValue: '', // SECURITY: No default - must be provided at build time
  );

  static const String googleIOSClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '', // SECURITY: No default - must be provided at build time
  );

  // Validate that OAuth credentials are configured
  static bool get isConfigured =>
      googleWebClientId.isNotEmpty &&
      googleAndroidClientId.isNotEmpty &&
      googleIOSClientId.isNotEmpty;
}

// Additional environment-specific configuration sections can be added here
class AppConfig {
  // App environment - can be overridden at build time
  static const String environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'development',
  );

  // Feature toggles
  static const bool enableAnalytics =
      String.fromEnvironment('ENABLE_ANALYTICS', defaultValue: 'false') ==
      'true';
}
