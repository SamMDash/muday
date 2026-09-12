import 'package:zemen/app/config/config.dart';

/// Comprehensive API Constants for the application
class ApiConstants {
  /// Base URL for API requests
  static String get baseUrl => ApiConfig.apiUrl;
  static const String baseUrlFallback =
      'https://api.zemen.com'; // Fallback URL if config is missing

  // Timeout durations
  static const int connectionTimeout = 30000; // milliseconds
  static const int receiveTimeout = 30000; // milliseconds

  // Pagination defaults
  static const int defaultPageSize = 10;

  // Cache durations
  static const int productCacheDuration = 3600; // seconds (1 hour)

  /// Authentication endpoints
  static const String login = '/auth/login';
  static const String loginEndpoint = '/api/users/login'; // Legacy endpoint
  static const String register = '/auth/register';
  static const String registerEndpoint =
      '/api/users/register'; // Legacy endpoint
  static const String refreshToken = '/auth/refresh';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  /// User endpoints
  static const String users = '/users';
  static const String profile = '/users/profile';
  static const String profileEndpoint = '/api/users/profile'; // Legacy endpoint

  /// Product endpoints
  static const String products = '/products';
  static const String productsEndpoint = '/api/products'; // Legacy endpoint
  static const String productDetails = '/products/{id}';
  static const String productReviews = '/reviews/product/{id}';
  static const String productSearch = '/products/search';

  /// Cart endpoints
  static const String cart = '/cart';
  static const String cartItems = '/cart/items';

  /// Wishlist endpoints
  static const String wishlist = '/wishlist';

  /// Order endpoints
  static const String orders = '/orders';
  static const String ordersEndpoint = '/api/orders'; // Legacy endpoint
  static const String orderDetails = '/orders/{id}';

  /// Payment endpoints
  static const String paymentIntent = '/payment/create-payment-intent';
  static const String paymentMethods = '/payment/methods';
}

/// Application-wide constants
class AppConstants {
  // App-wide constants
  static const String appName = 'Zemen';
  static const String appVersion = '1.0.0';
  // Local storage keys (new unified naming convention)
  static const String accessTokenKey = 'access_token';
  static const String userDataKey = 'user_data';
  static const String themeKey = 'app_theme';
  static const String localeKey = 'app_locale';
  static const String cartKey = 'shopping_cart';
  static const String wishlistKey = 'wishlist_items';
  static const String searchHistoryKey = 'search_history';

  // Default values
  static const String defaultCurrency = 'USD';
  static const String currencySymbol = '\$';

  // Order constants
  static const double taxRate = 0.05; // 5% tax rate
  static const double shippingCost = 5.0; // $5 shipping fee
  static const double freeShippingThreshold =
      50.0; // Free shipping for orders over $50

  // Backward compatibility - deprecated key names (for legacy code)
  @Deprecated('Use accessTokenKey instead')
  static const String tokenKey = accessTokenKey;
  @Deprecated('Use userDataKey instead')
  static const String userKey = userDataKey;
  @Deprecated('Use searchHistoryKey instead')
  static const String recentSearchesKey = searchHistoryKey;
}
