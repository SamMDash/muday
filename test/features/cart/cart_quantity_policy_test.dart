import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/cart/utils/cart_quantity_policy.dart';

void main() {
  group('CartQuantityPolicy', () {
    test('accepts a positive quantity within available stock', () {
      expect(
        CartQuantityPolicy.validate(quantity: 3, availableStock: 5),
        isNull,
      );
    });

    test('rejects zero and negative add quantities', () {
      expect(
        CartQuantityPolicy.validate(quantity: 0, availableStock: 5),
        isNotNull,
      );
      expect(
        CartQuantityPolicy.validate(quantity: -1, availableStock: 5),
        isNotNull,
      );
    });

    test('rejects quantities above available stock', () {
      expect(
        CartQuantityPolicy.validate(quantity: 6, availableStock: 5),
        'Only 5 item(s) are currently available.',
      );
    });

    test('rejects products with no available stock', () {
      expect(
        CartQuantityPolicy.validate(quantity: 1, availableStock: 0),
        'This product is currently out of stock.',
      );
    });

    test('enforces the per-product quantity ceiling', () {
      expect(
        CartQuantityPolicy.validate(quantity: 100, availableStock: 150),
        'You can add at most 99 of one product.',
      );
    });

    test('allows zero only for quantity updates that remove an item', () {
      expect(
        CartQuantityPolicy.validate(
          quantity: 0,
          availableStock: 5,
          allowZero: true,
        ),
        isNull,
      );
    });

    test('still rejects negative quantities when zero is allowed', () {
      expect(
        CartQuantityPolicy.validate(
          quantity: -1,
          availableStock: 5,
          allowZero: true,
        ),
        'Quantity cannot be negative.',
      );
    });
  });
}
