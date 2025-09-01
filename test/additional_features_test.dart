import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/services/localization_service.dart';
import 'package:zemen/core/services/currency_service.dart';
import 'package:zemen/core/services/coupon_service.dart';
import 'package:zemen/core/models/coupon.dart';

void main() {
  group('Additional Features Tests', () {
    group('LocalizationService', () {
      test('should return correct translations for supported languages', () {
        // Test English (default)
        expect(LocalizationService.translate('welcome', 'en'), 'Welcome');
        expect(LocalizationService.translate('cart', 'en'), 'Cart');
        
        // Test Spanish
        expect(LocalizationService.translate('welcome', 'es'), 'Bienvenido');
        expect(LocalizationService.translate('cart', 'es'), 'Carrito');
        
        // Test French
        expect(LocalizationService.translate('welcome', 'fr'), 'Bienvenue');
        expect(LocalizationService.translate('cart', 'fr'), 'Panier');
      });

      test('should fallback to English for unsupported languages', () {
        expect(LocalizationService.translate('welcome', 'de'), 'Welcome');
        expect(LocalizationService.translate('cart', 'zh'), 'Cart');
      });

      test('should return key if translation not found', () {
        expect(LocalizationService.translate('nonexistent_key', 'en'), 'nonexistent_key');
      });

      test('should have correct supported locales', () {
        expect(LocalizationService.supportedLanguageCodes, ['en', 'es', 'fr']);
        expect(LocalizationService.languageNames['en'], 'English');
        expect(LocalizationService.languageNames['es'], 'Español');
        expect(LocalizationService.languageNames['fr'], 'Français');
      });
    });

    group('CurrencyService', () {
      late CurrencyService currencyService;

      setUp(() {
        currencyService = CurrencyService();
      });

      test('should have correct default currency', () {
        expect(currencyService.currentCurrency, 'USD');
      });

      test('should convert USD to other currencies correctly', () {
        final converted = currencyService.convertFromUSD(100.0);
        expect(converted, 100.0); // USD to USD should be 1:1
        
        // Test conversion logic (rates might vary)
        expect(currencyService.convert(100.0, 'USD', 'EUR'), lessThan(100.0));
        expect(currencyService.convert(100.0, 'USD', 'JPY'), greaterThan(100.0));
      });

      test('should format prices correctly', () {
        expect(currencyService.formatPrice(99.99, currencyCode: 'USD'), contains('\$'));
        expect(currencyService.formatPrice(99.99, currencyCode: 'EUR'), contains('€'));
        expect(currencyService.formatPrice(99.99, currencyCode: 'JPY'), contains('¥'));
      });

      test('should have popular currencies list', () {
        final popular = currencyService.getPopularCurrencies();
        expect(popular.contains('USD'), true);
        expect(popular.contains('EUR'), true);
        expect(popular.contains('GBP'), true);
      });
    });

    group('CouponService', () {
      late CouponService couponService;

      setUp(() {
        couponService = CouponService();
      });

      test('should initialize with sample coupons', () {
        couponService.initialize();
        expect(couponService.availableCoupons.isNotEmpty, true);
      });

      test('should validate coupons correctly', () {
        couponService.initialize();
        
        // Test valid coupon
        final result1 = couponService.validateCoupon(
          'WELCOME10', 
          50.0, 
          ['clothing'], 
          isFirstTimeUser: true,
        );
        expect(result1.isValid, true);
        expect(result1.discountAmount, greaterThan(0));

        // Test invalid coupon code
        final result2 = couponService.validateCoupon(
          'INVALID', 
          50.0, 
          ['clothing'],
        );
        expect(result2.isValid, false);

        // Test minimum order amount not met
        final result3 = couponService.validateCoupon(
          'WELCOME10', 
          10.0, // Less than minimum $25
          ['clothing'],
          isFirstTimeUser: true,
        );
        expect(result3.isValid, false);
      });

      test('should handle expired coupons', () {
        couponService.initialize();
        
        final result = couponService.validateCoupon(
          'EXPIRED', 
          100.0, 
          ['clothing'],
        );
        expect(result.isValid, false);
        expect(result.message.toLowerCase(), contains('expired'));
      });
    });

    group('Coupon Model', () {
      test('should calculate discount correctly for percentage coupon', () {
        final coupon = Coupon(
          id: '1',
          code: 'TEST10',
          title: 'Test Coupon',
          description: '10% off',
          type: CouponType.percentage,
          value: 10,
          createdAt: DateTime.now(),
        );

        final discount = coupon.calculateDiscount(100.0, ['clothing']);
        expect(discount, 10.0);
      });

      test('should calculate discount correctly for fixed amount coupon', () {
        final coupon = Coupon(
          id: '2',
          code: 'SAVE20',
          title: 'Save $20',
          description: '$20 off',
          type: CouponType.fixedAmount,
          value: 20,
          createdAt: DateTime.now(),
        );

        final discount = coupon.calculateDiscount(100.0, ['clothing']);
        expect(discount, 20.0);
      });

      test('should respect maximum discount limit', () {
        final coupon = Coupon(
          id: '3',
          code: 'BIG50',
          title: 'Big Discount',
          description: '50% off up to $30',
          type: CouponType.percentage,
          value: 50,
          maximumDiscount: 30.0,
          createdAt: DateTime.now(),
        );

        final discount = coupon.calculateDiscount(100.0, ['clothing']);
        expect(discount, 30.0); // Should be capped at $30
      });

      test('should validate expiry correctly', () {
        final validCoupon = Coupon(
          id: '4',
          code: 'VALID',
          title: 'Valid Coupon',
          description: 'Valid coupon',
          type: CouponType.percentage,
          value: 10,
          expiryDate: DateTime.now().add(Duration(days: 1)),
          createdAt: DateTime.now(),
        );

        final expiredCoupon = Coupon(
          id: '5',
          code: 'EXPIRED',
          title: 'Expired Coupon',
          description: 'Expired coupon',
          type: CouponType.percentage,
          value: 10,
          expiryDate: DateTime.now().subtract(Duration(days: 1)),
          createdAt: DateTime.now(),
        );

        expect(validCoupon.isValid, true);
        expect(expiredCoupon.isValid, false);
      });

      test('should generate correct discount text', () {
        final percentageCoupon = Coupon(
          id: '1',
          code: 'TEST',
          title: 'Test',
          description: 'Test',
          type: CouponType.percentage,
          value: 15,
          createdAt: DateTime.now(),
        );

        final fixedCoupon = Coupon(
          id: '2',
          code: 'TEST2',
          title: 'Test',
          description: 'Test',
          type: CouponType.fixedAmount,
          value: 25.50,
          createdAt: DateTime.now(),
        );

        final freeShippingCoupon = Coupon(
          id: '3',
          code: 'TEST3',
          title: 'Test',
          description: 'Test',
          type: CouponType.freeShipping,
          value: 0,
          createdAt: DateTime.now(),
        );

        expect(percentageCoupon.discountText, '15% OFF');
        expect(fixedCoupon.discountText, '\$25.50 OFF');
        expect(freeShippingCoupon.discountText, 'FREE SHIPPING');
      });
    });
  });
}