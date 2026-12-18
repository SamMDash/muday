import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/utils/order_history_cache_key.dart';

void main() {
  group('OrderHistoryCacheKey', () {
    test('creates distinct cache keys for different accounts', () {
      expect(OrderHistoryCacheKey.forUser('buyer-a'), 'orderHistory_buyer-a');
      expect(OrderHistoryCacheKey.forUser('buyer-b'), 'orderHistory_buyer-b');
      expect(
        OrderHistoryCacheKey.forUser('buyer-a'),
        isNot(OrderHistoryCacheKey.forUser('buyer-b')),
      );
    });

    test('rejects an empty user identifier', () {
      expect(() => OrderHistoryCacheKey.forUser('  '), throwsArgumentError);
    });
  });
}
