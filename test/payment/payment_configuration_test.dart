import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/config/payment_config.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';

void main() {
  group('Product payment configuration', () {
    test('product payments are disabled by default', () {
      expect(PaymentConfig.productPaymentsEnabled, isFalse);
      expect(PaymentConfig.stripeEnabled, isFalse);
      expect(PaymentConfig.canOfferCardPayments, isFalse);
    });
  });

  group('Order currency', () {
    test('reads and serializes the authoritative order currency', () {
      final order = OrderModel.fromJson({
        'id': 'order-123',
        'order_items': const [],
        'payment_method': 'direct',
        'tax_price': 0,
        'total_price': 125.50,
        'currency': 'USD',
        'is_paid': false,
        'is_delivered': false,
        'created_at': '2026-12-13T10:00:00.000Z',
        'status': 'pending',
      });

      expect(order.currency, 'USD');
      expect(order.toJson()['currency'], 'USD');
      expect(order.isPaid, isFalse);
    });

    test('keeps ETB as the compatibility default for legacy orders', () {
      final order = OrderModel.fromJson({
        'id': 'legacy-order',
        'order_items': const [],
        'payment_method': 'direct',
        'tax_price': 0,
        'total_price': 100,
        'is_paid': false,
        'is_delivered': false,
        'created_at': '2026-12-13T10:00:00.000Z',
        'status': 'pending',
      });

      expect(order.currency, 'ETB');
    });
  });
}
