import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/localization/app_localizations.dart';

void main() {
  group('AppLocalization Tests', () {
    test('English translations return valid non-empty strings', () {
      final l10n = AppLocalization(const Locale('en', 'US'));

      expect(l10n.appTitle, equals('MUDAY'));
      expect(l10n.home, equals('Home'));
      expect(l10n.deleteAccount, equals('Delete Account'));
      expect(l10n.reportContent, equals('Report Content'));
      expect(l10n.blockUser, equals('Block User'));
      expect(l10n.termsOfService, equals('Terms of Service'));
      expect(l10n.privacyPolicy, equals('Privacy Policy'));
      expect(l10n.tab, equals('tab'));
      expect(l10n.systemLanguage, equals('System default'));
      expect(l10n.price, equals('Price'));
      expect(l10n.openProductHint, equals('Double tap to open product details'));
    });

    test('Amharic translations return valid Amharic strings', () {
      final l10n = AppLocalization(const Locale('am', 'ET'));

      expect(l10n.appTitle, equals('ሙዳይ'));
      expect(l10n.home, equals('ዋና ገጽ'));
      expect(l10n.deleteAccount, equals('መለያ ሰርዝ'));
      expect(l10n.reportContent, equals('ይዘት ሪፖርት ያድርጉ'));
      expect(l10n.blockUser, equals('ተጠቃሚ አግድ'));
      expect(l10n.termsOfService, equals('የአገልግሎት ውል'));
      expect(l10n.tab, equals('ትር'));
      expect(l10n.systemLanguage, equals('የስርዓት ቋንቋ'));
      expect(l10n.price, equals('ዋጋ'));
      expect(l10n.openProductHint, equals('የዕቃውን ዝርዝር ለማየት ሁለት ጊዜ ይንኩ'));
    });


  test('Persists the selected app locale', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(appLocaleProvider.notifier)
        .setLocale(const Locale('am', 'ET'));

    expect(container.read(appLocaleProvider), const Locale('am', 'ET'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'am_ET');
  });

    test('Falls back to English for unsupported locale or missing keys', () {
      final l10n = AppLocalization(const Locale('fr', 'FR'));
      expect(l10n.translate('home'), equals('Home'));
    });
  });
}

