// DEPRECATED: Use ../../core/constants/app_constants.dart instead
// This file is kept for backward compatibility during migration

import '../../core/constants/app_constants.dart' as core_constants;

/// Legacy application constants - Use AppConstants from core instead
/// This class is deprecated and will be removed in future versions
@Deprecated('Use AppConstants from core/constants/app_constants.dart instead')
class AppConstants {
  // App-wide constants - Forward to core
  static const String appName = core_constants.AppConstants.appName;
  static const String appVersion = core_constants.AppConstants.appVersion;
  // Local storage keys - Forward to core (mapping to new key names)
  static const String tokenKey = core_constants.AppConstants.accessTokenKey;
  static const String userKey = core_constants.AppConstants.userDataKey;
  static const String themeKey = core_constants.AppConstants.themeKey;
  static const String localeKey = core_constants.AppConstants.localeKey;
  static const String cartKey = core_constants.AppConstants.cartKey;
  static const String wishlistKey = core_constants.AppConstants.wishlistKey;
  static const String recentSearchesKey =
      core_constants.AppConstants.searchHistoryKey;

  // Default values - Forward to core
  static const String defaultCurrency =
      core_constants.AppConstants.defaultCurrency;
  static const String currencySymbol =
      core_constants.AppConstants.currencySymbol;

  // Order constants - Forward to core
  static const double taxRate = core_constants.AppConstants.taxRate;
  static const double shippingCost = core_constants.AppConstants.shippingCost;
  static const double freeShippingThreshold =
      core_constants.AppConstants.freeShippingThreshold;
}
