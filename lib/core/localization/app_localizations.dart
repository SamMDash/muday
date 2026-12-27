import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocalization {
  final Locale locale;

  AppLocalization(this.locale);

  static AppLocalization? of(BuildContext context) {
    return Localizations.of<AppLocalization>(context, AppLocalization);
  }

  static const LocalizationsDelegate<AppLocalization> delegate = _AppLocalizationDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  // MUDAY currently ships English only. Add Amharic here after translations
  // have been completed and verified across every screen.
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'),
  ];

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'appTitle': 'MUDAY',
      'home': 'Home',
      'shop': 'Shop',
      'cart': 'Cart',
      'wishlist': 'Wishlist',
      'profile': 'Profile',
      'settings': 'Settings',
      'newArrivals': 'New Arrivals',
      'flashSales': 'Flash Sales',
      'recommended': 'Recommended',
      'trending': 'Trending',
      'search': 'Search products, artisans, crafts...',
      'addToCart': 'Add to Cart',
      'buyNow': 'Buy Now',
      'deleteAccount': 'Delete Account',
      'termsOfService': 'Terms of Service',
      'privacyPolicy': 'Privacy Policy',
      'reportContent': 'Report Content',
      'blockUser': 'Block User',
      'membershipFee': 'Yearly Membership',
      'restorePurchases': 'Restore Purchases',
      'tab': 'tab',
      'items': 'items',
      'openTabHint': 'Double tap to open',
      'systemLanguage': 'System default',
      'language': 'Language',
      'price': 'Price',
      'onSale': 'On sale',
      'openProductHint': 'Double tap to open product details',
      'removeFromWishlist': 'Remove from wishlist',
      'previousImage': 'Previous product image',
      'nextImage': 'Next product image',
      'rating': 'Rating',
      'reviews': 'reviews',
    },
    'am': {
      'appTitle': 'ሙዳይ',
      'home': 'ዋና ገጽ',
      'shop': 'ሱቅ',
      'cart': 'ጋሪ',
      'wishlist': 'የተወደዱ',
      'profile': 'መገለጫ',
      'settings': 'ቅንብሮች',
      'newArrivals': 'አዳዲስ ዕቃዎች',
      'flashSales': 'ልዩ ቅናሾች',
      'recommended': 'የተመረጡ',
      'trending': 'ተወዳጅ',
      'search': 'ዕቃዎችን፣ ጥበቦችን ይፈልጉ...',
      'addToCart': 'ወደ ጋሪ ጨምር',
      'buyNow': 'አሁን ይግዙ',
      'deleteAccount': 'መለያ ሰርዝ',
      'termsOfService': 'የአገልግሎት ውል',
      'privacyPolicy': 'የግላዊነት ፖሊሲ',
      'reportContent': 'ይዘት ሪፖርት ያድርጉ',
      'blockUser': 'ተጠቃሚ አግድ',
      'membershipFee': 'ዓመታዊ የአባልነት ክፍያ',
      'restorePurchases': 'ግዢዎችን መልስ',
      'tab': 'ትር',
      'items': 'ዕቃዎች',
      'openTabHint': 'ለመክፈት ሁለት ጊዜ ይንኩ',
      'systemLanguage': 'የስርዓት ቋንቋ',
      'language': 'ቋንቋ',
      'price': 'ዋጋ',
      'onSale': 'በቅናሽ',
      'openProductHint': 'የዕቃውን ዝርዝር ለማየት ሁለት ጊዜ ይንኩ',
      'removeFromWishlist': 'ከተወዳጆች አስወግድ',
      'previousImage': 'ያለፈው የዕቃ ምስል',
      'nextImage': 'ቀጣዩ የዕቃ ምስል',
      'rating': 'ደረጃ',
      'reviews': 'ግምገማዎች',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  String get appTitle => translate('appTitle');
  String get home => translate('home');
  String get shop => translate('shop');
  String get cart => translate('cart');
  String get wishlist => translate('wishlist');
  String get profile => translate('profile');
  String get settings => translate('settings');
  String get newArrivals => translate('newArrivals');
  String get flashSales => translate('flashSales');
  String get recommended => translate('recommended');
  String get trending => translate('trending');
  String get search => translate('search');
  String get addToCart => translate('addToCart');
  String get buyNow => translate('buyNow');
  String get deleteAccount => translate('deleteAccount');
  String get termsOfService => translate('termsOfService');
  String get privacyPolicy => translate('privacyPolicy');
  String get reportContent => translate('reportContent');
  String get blockUser => translate('blockUser');
  String get membershipFee => translate('membershipFee');
  String get restorePurchases => translate('restorePurchases');
  String get tab => translate('tab');
  String get items => translate('items');
  String get openTabHint => translate('openTabHint');
  String get systemLanguage => translate('systemLanguage');
  String get language => translate('language');
  String get price => translate('price');
  String get onSale => translate('onSale');
  String get openProductHint => translate('openProductHint');
  String get removeFromWishlist => translate('removeFromWishlist');
  String get previousImage => translate('previousImage');
  String get nextImage => translate('nextImage');
  String get rating => translate('rating');
  String get reviews => translate('reviews');
}

final appLocaleProvider =
    StateNotifierProvider<AppLocaleNotifier, Locale?>((ref) {
  return AppLocaleNotifier();
});

class AppLocaleNotifier extends StateNotifier<Locale?> {
  AppLocaleNotifier() : super(null) {
    _loadSavedLocale();
  }

  static const _preferenceKey = 'app_locale';
  bool _hasUserSelectedLocale = false;

  Future<void> _loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_preferenceKey);
      if (_hasUserSelectedLocale) return;
      if (saved == null || saved == 'system') {
        state = null;
        return;
      }
      final parts = saved.split('_');
      if (parts.isEmpty || !['en'].contains(parts.first)) {
        state = null;
        return;
      }
      state = Locale(
        parts.first,
        parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null,
      );
    } catch (_) {
      state = null;
    }
  }

  Future<void> setLocale(Locale? locale) async {
    if (locale != null && !['en'].contains(locale.languageCode)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported MUDAY locale.');
    }
    _hasUserSelectedLocale = true;
    state = locale;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = locale == null
          ? 'system'
          : '${locale.languageCode}_${locale.countryCode ?? ''}';
      await prefs.setString(_preferenceKey, value);
    } catch (_) {
      // Keep the in-memory locale even if local persistence is unavailable.
    }
  }
}

class _AppLocalizationDelegate extends LocalizationsDelegate<AppLocalization> {
  const _AppLocalizationDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<AppLocalization> load(Locale locale) async {
    return AppLocalization(locale);
  }

  @override
  bool shouldReload(_AppLocalizationDelegate old) => false;
}

