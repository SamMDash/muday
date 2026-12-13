import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/config/payment_config.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';

void main() {
  group('Product payment configuration', () {
    test('product payments are disabled by default', () {
      expect(PaymentConfig.productPaymentsEnabled, isFalse);
      expect(PaymentConfig.stripeEnabled, isFalse);
      expect(PaymentConfig.canOfferCardPayments, isFalse);
    });
  });

  group('Seller fulfillment payment state', () {
    OrderFulfillmentModel fulfillment({
      required String paymentMethod,
      required bool isPaid,
    }) {
      return OrderFulfillmentModel(
        id: 'fulfillment-1',
        orderId: 'order-1',
        sellerId: 'seller-1',
        status: 'pending',
        items: const [],
        subtotal: 100,
        createdAt: DateTime.utc(2026, 12, 13),
        paymentMethod: paymentMethod,
        isPaid: isPaid,
      );
    }

    test('direct orders await seller confirmation, not gateway payment', () {
      expect(
        fulfillment(paymentMethod: 'direct', isPaid: false).statusDisplay,
        'Awaiting Seller Confirmation',
      );
    });

    test('unpaid card orders remain blocked pending payment', () {
      expect(
        fulfillment(paymentMethod: 'card', isPaid: false).statusDisplay,
        'Awaiting Payment',
      );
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
