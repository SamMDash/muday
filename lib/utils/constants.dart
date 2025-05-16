class ApiConstants {
  // Base URL for API calls
  static const String baseUrl = 'https://api.zemen.com'; // Replace with your actual API base URL
  
  // API endpoints
  static const String loginEndpoint = '/api/users/login';
  static const String registerEndpoint = '/api/users/register';
  static const String productsEndpoint = '/api/products';
  static const String ordersEndpoint = '/api/orders';
  static const String profileEndpoint = '/api/users/profile';
  
  // Timeout durations
  static const int connectionTimeout = 30000; // milliseconds
  static const int receiveTimeout = 30000; // milliseconds
  
  // Pagination defaults
  static const int defaultPageSize = 10;
  
  // Cache durations
  static const int productCacheDuration = 3600; // seconds (1 hour)
}

class AppConstants {
  // App-wide constants
  static const String appName = 'Zemen';
  static const String appVersion = '1.0.0';
  
  // Local storage keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String themeKey = 'app_theme';
  static const String localeKey = 'app_locale';
  static const String cartKey = 'shopping_cart';
  static const String wishlistKey = 'wishlist_items';
  static const String recentSearchesKey = 'recent_searches';
  
  // Default values
  static const String defaultCurrency = 'USD';
  static const String currencySymbol = '\$';
  
  // Order constants
  static const double taxRate = 0.05; // 5% tax rate
  static const double shippingCost = 5.0; // $5 shipping fee
  static const double freeShippingThreshold = 50.0; // Free shipping for orders over $50
}

class UiConstants {
  // Padding and margin values
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;
  
  // Border radius values
  static const double radiusXS = 4.0;
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  
  // Animation durations
  static const int animFast = 200;
  static const int animNormal = 300;
  static const int animSlow = 500;
}