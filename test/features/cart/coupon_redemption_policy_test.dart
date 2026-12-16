import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/cart/utils/coupon_redemption_policy.dart';

void main() {
  group('CouponRedemptionPolicy', () {
    test('does not advertise coupon redemption before server support exists', () {
      expect(CouponRedemptionPolicy.enabled, isFalse);
    });

    test('explains why promotional codes cannot currently be applied', () {
      expect(CouponRedemptionPolicy.unavailableMessage, contains('verified'));
      expect(CouponRedemptionPolicy.unavailableMessage, contains('order'));
    });
  });
}
