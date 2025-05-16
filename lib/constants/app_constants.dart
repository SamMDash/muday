/// Application-wide constants and default values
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