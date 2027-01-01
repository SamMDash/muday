import 'package:flutter/foundation.dart';

/// Client-side guardrails for cart quantities.
///
/// Inventory is checked against the latest listing data when available. Since
/// MUDAY does not process orders, sellers confirm final availability directly.
@immutable
class CartQuantityPolicy {
  const CartQuantityPolicy._();

  static const int maximumPerProduct = 99;

  static String? validate({
    required int quantity,
    required int availableStock,
    bool allowZero = false,
  }) {
    if (quantity < (allowZero ? 0 : 1)) {
      return allowZero
          ? 'Quantity cannot be negative.'
          : 'Choose at least one item.';
    }
    if (quantity > maximumPerProduct) {
      return 'You can add at most $maximumPerProduct of one product.';
    }
    if (quantity == 0) return null;
    if (availableStock == 0) {
      return 'This product is currently out of stock.';
    }
    // Negative stock means the seller has not declared an exact quantity.
    if (availableStock > 0 && quantity > availableStock) {
      return 'Only $availableStock item(s) are currently available.';
    }
    return null;
  }
}
