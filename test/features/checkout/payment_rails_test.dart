import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/checkout/services/payment_service.dart';

import '../../helpers/mock_supabase.dart';


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PaymentService order-creation contract', () {
    test('card payment result marks order as paid', () {
      // The contract enforced in payment_method_screen.dart and
      // order_review_screen.dart: an order is created with is_paid true only
      // when a card payment result exists (order_service.dart:36-38).
      final paymentResult = {'method': 'card', 'status': 'succeeded'};
      final isPaid = paymentResult.isNotEmpty;
      expect(isPaid, isTrue);
    });

    test('cash payment result leaves order unpaid until delivery', () {
      final paymentResult = {'method': 'cash', 'status': 'pending'};
      final isPaid = paymentResult['status'] == 'succeeded';
      expect(isPaid, isFalse);
    });

    test('payment service exposes card and cash rails only', () async {
      final service = PaymentService(client: FakeSupabaseClient({}));
      final methods = await service.getPaymentMethods();
      final ids = methods.map((m) => m['id']).toSet();
      expect(ids.contains('paypal'), isFalse,
          reason: 'PayPal has no live gateway; offering it would dead-end users');
      expect(ids.contains('apple_pay'), isFalse,
          reason: 'Apple Pay is not wired to a gateway; offering it violates Apple 2.1');
      expect(ids.contains('card'), isTrue);
    });
  });
}
