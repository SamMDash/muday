// Configuration file for environment-specific settings
// This allows us to use different settings in development, staging, and production

class ApiConfig {
  // Base URL for API requests that can be overridden at build time
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://zemen.up.railway.app',
    // defaultValue: 'http://localhost:5000',
  );
  
  // API version path component
  static const String apiVersion = '/api/v1';
  
  // Full API URL to use for requests
  static String get apiUrl => '$baseUrl$apiVersion';
  
  // Specific endpoint URLs
  static String get productsUrl => '$apiUrl/products';
  static String get authUrl => '$apiUrl/auth';
  static String get cartUrl => '$apiUrl/cart';
  static String get wishlistUrl => '$apiUrl/wishlist';
  static String get ordersUrl => '$apiUrl/orders';
  static String get paymentsUrl => '$apiUrl/payment';
  
  // Timeout duration for API requests in seconds
  static const int timeoutSeconds = 30;
  
  // Set to true to enable API request/response logging
  static const bool enableLogging = true;
}

// OAuth configuration for social authentication
class OAuthConfig {
  // Google OAuth client IDs for different platforms
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: 'YOUR_WEB_CLIENT_ID_HERE.apps.googleusercontent.com',
  );
  
  static const String googleAndroidClientId = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
    defaultValue: 'YOUR_ANDROID_CLIENT_ID_HERE.apps.googleusercontent.com',
  );
  
  static const String googleIOSClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: 'YOUR_IOS_CLIENT_ID_HERE.apps.googleusercontent.com',
  );
  
  // Facebook App ID
  static const String facebookAppId = String.fromEnvironment(
    'FACEBOOK_APP_ID',
    defaultValue: 'YOUR_FACEBOOK_APP_ID',
  );
}

// Additional environment-specific configuration sections can be added here
class AppConfig {
  // App environment - can be overridden at build time
  static const String environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'development',
  );
  
  // Feature toggles
  static const bool enableAnalytics = String.fromEnvironment(
    'ENABLE_ANALYTICS',
    defaultValue: 'false',
  ) == 'true';
}