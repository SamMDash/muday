import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/checkout/services/payment_service.dart';

import '../../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Current MUDAY product-payment rails', () {
    test('offers direct seller-arranged payment by default', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));
      final methods = await service.getPaymentMethods();

      expect(methods.map((method) => method['id']).toList(), ['direct']);
      expect(methods.single['enabled'], isTrue);
      expect(methods.single['name'], 'Arrange with seller');
    });

    test('does not expose unsupported payment providers', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));
      final methods = await service.getPaymentMethods();
      final ids = methods.map((method) => method['id']).toSet();

      expect(ids.contains('paypal'), isFalse);
      expect(ids.contains('apple_pay'), isFalse);
      expect(ids.contains('google_pay'), isFalse);
      expect(ids.contains('cash'), isFalse);
    });

    test('rejects PayPal, Apple Pay and Google Pay until gateways exist', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));

      await expectLater(
        service.processPayPalPayment(100, orderId: 'order-1'),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        service.processApplePayment(100, orderId: 'order-1'),
        throwsA(isA<UnsupportedError>()),
      );
      await expectLater(
        service.processGooglePayment(100, orderId: 'order-1'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('does not create a card intent while product payments are disabled', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));

      await expectLater(
        service.createPaymentIntent(100, 'USD', 'order-1'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('does not confirm a card payment while product payments are disabled', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));

      await expectLater(
        service.confirmPayment('pi_test_disabled', 'order-1'),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });
}
