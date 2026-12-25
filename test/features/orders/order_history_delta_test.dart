import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/presentation/providers/order_history_provider.dart';

void main() {
  group('Order history delta projection', () {
    test('hydrates the minimal server-owned order history payload', () {
      final order = Order.fromJson({
        'id': 'order-1',
        'date': '2026-12-25T04:30:00.000Z',
        'total': 1250.50,
        'currency': 'ETB',
        'items': [
          {
            'id': 'product-1',
            'name': 'Habesha Kemis',
            'qty': 1,
            'image': 'https://example.test/kemis.jpg',
            'price': 1250.50,
          },
        ],
        'status': 'processing',
      });

      expect(order.id, 'order-1');
      expect(order.date, '2026-12-25T04:30:00.000Z');
      expect(order.total, 1250.50);
      expect(order.currency, 'ETB');
      expect(order.status, 'processing');
      expect(order.items, hasLength(1));
      expect(order.items.single['name'], 'Habesha Kemis');
      expect(order.items.single['qty'], 1);
    });
  });
}
