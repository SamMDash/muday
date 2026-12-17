import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/services/order_idempotency.dart';

void main() {
  const address = {
    'full_name': 'Test Buyer',
    'phone_number': '+251911000000',
    'address_line1': 'Test Street',
    'city': 'Addis Ababa',
    'state': 'Addis Ababa',
    'country': 'Ethiopia',
    'delivery_zone': 'addis',
  };

  test('fingerprint is stable when cart lines arrive in a different order', () {
    final first = orderRequestFingerprint(
      userId: 'buyer-1',
      lines: const [
        {'id': 'product-b', 'quantity': 2},
        {'id': 'product-a', 'quantity': 1},
      ],
      shippingAddress: address,
      deliveryZone: 'addis',
      paymentMethod: 'direct',
    );
    final second = orderRequestFingerprint(
      userId: 'buyer-1',
      lines: const [
        {'id': 'product-a', 'quantity': 1},
        {'id': 'product-b', 'quantity': 2},
      ],
      shippingAddress: address,
      deliveryZone: 'addis',
      paymentMethod: 'direct',
    );
    expect(first, second);
  });

  test('fingerprint changes when user, quantity or destination changes', () {
    String fingerprint({
      String userId = 'buyer-1',
      int quantity = 1,
      String city = 'Addis Ababa',
    }) {
      return orderRequestFingerprint(
        userId: userId,
        lines: [{'id': 'product-a', 'quantity': quantity}],
        shippingAddress: {...address, 'city': city},
        deliveryZone: 'addis',
        paymentMethod: 'direct',
      );
    }

    final baseline = fingerprint();
    expect(fingerprint(userId: 'buyer-2'), isNot(baseline));
    expect(fingerprint(quantity: 2), isNot(baseline));
    expect(fingerprint(city: 'Gondar'), isNot(baseline));
  });
}
