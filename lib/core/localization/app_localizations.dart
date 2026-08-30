import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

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

  static const List<Locale> supportedLocales = [
    Locale('en', 'US'),
    Locale('am', 'ET'),
  ];

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'appTitle': 'Zemen (MUDAY)',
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
    },
    'am': {
      'appTitle': 'ዘመን (ሙዳይ)',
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
}

class _AppLocalizationDelegate extends LocalizationsDelegate<AppLocalization> {
  const _AppLocalizationDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'am'].contains(locale.languageCode);

  @override
  Future<AppLocalization> load(Locale locale) async {
    return AppLocalization(locale);
  }

  @override
  bool shouldReload(_AppLocalizationDelegate old) => false;
}

