import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/localization/app_localizations.dart';

void main() {
  group('AppLocalization Tests', () {
    test('English translations return valid non-empty strings', () {
      final l10n = AppLocalization(const Locale('en', 'US'));

      expect(l10n.appTitle, equals('Zemen (MUDAY)'));
      expect(l10n.home, equals('Home'));
      expect(l10n.deleteAccount, equals('Delete Account'));
      expect(l10n.reportContent, equals('Report Content'));
      expect(l10n.blockUser, equals('Block User'));
      expect(l10n.termsOfService, equals('Terms of Service'));
      expect(l10n.privacyPolicy, equals('Privacy Policy'));
    });

    test('Amharic translations return valid Amharic strings', () {
      final l10n = AppLocalization(const Locale('am', 'ET'));

      expect(l10n.appTitle, equals('ዘመን (ሙዳይ)'));
      expect(l10n.home, equals('ዋና ገጽ'));
      expect(l10n.deleteAccount, equals('መለያ ሰርዝ'));
      expect(l10n.reportContent, equals('ይዘት ሪፖርት ያድርጉ'));
      expect(l10n.blockUser, equals('ተጠቃሚ አግድ'));
      expect(l10n.termsOfService, equals('የአገልግሎት ውል'));
    });

    test('Falls back to English for unsupported locale or missing keys', () {
      final l10n = AppLocalization(const Locale('fr', 'FR'));
      expect(l10n.translate('home'), equals('Home'));
    });
  });
}

