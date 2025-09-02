import '../data/models/cart_item.dart';

/// Service for validating cart operations and items
class CartValidationService {
  /// Validation result for cart operations
  static const int maxQuantityPerItem = 99;
  static const int maxItemsInCart = 100;
  static const double maxCartValue = 10000.0;

  /// Validates if an item can be added to cart
  static ValidationResult validateAddToCart({
    required CartItem item,
    required List<CartItem> currentCart,
    required int stockCount,
  }) {
    final errors = <String>[];

    // Check stock availability
    if (stockCount <= 0) {
      errors.add('This item is out of stock');
    }

    // Check if item already exists and would exceed max quantity
    final existingItem = currentCart.firstWhere(
      (cartItem) => cartItem.productId == item.productId,
      orElse:
          () => CartItem(
            id: '',
            productId: '',
            name: '',
            price: 0,
            quantity: 0,
            imageUrl: '',
            description: '',
            category: '',
            color: [],
            images: [],
            brand: '',
            countInStock: 0,
            numReviews: 0,
            rating: 0,
            material: '',
          ),
    );

    final totalQuantity =
        existingItem.productId.isNotEmpty
            ? existingItem.quantity + item.quantity
            : item.quantity;

    if (totalQuantity > maxQuantityPerItem) {
      errors.add('Maximum quantity per item is $maxQuantityPerItem');
    }

    if (totalQuantity > stockCount) {
      errors.add('Only $stockCount items available in stock');
    }

    // Check cart size limit
    if (currentCart.length >= maxItemsInCart &&
        existingItem.productId.isEmpty) {
      errors.add('Maximum $maxItemsInCart items allowed in cart');
    }

    // Check cart value limit
    final cartValue =
        _calculateCartValue(currentCart) + (item.price * item.quantity);
    if (cartValue > maxCartValue) {
      errors.add(
        'Cart value cannot exceed \$${maxCartValue.toStringAsFixed(2)}',
      );
    }

    // Validate item details
    if (item.name.trim().isEmpty) {
      errors.add('Product name is required');
    }

    if (item.price <= 0) {
      errors.add('Product price must be greater than zero');
    }

    if (item.quantity <= 0) {
      errors.add('Quantity must be at least 1');
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: _generateWarnings(item, currentCart, stockCount),
    );
  }

  /// Validates quantity update for an item
  static ValidationResult validateQuantityUpdate({
    required String productId,
    required int newQuantity,
    required List<CartItem> currentCart,
    required int stockCount,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    if (newQuantity < 0) {
      errors.add('Quantity cannot be negative');
    }

    if (newQuantity > maxQuantityPerItem) {
      errors.add('Maximum quantity per item is $maxQuantityPerItem');
    }

    if (newQuantity > stockCount) {
      errors.add('Only $stockCount items available in stock');
    }

    // Check if this would exceed cart value limit
    final updatedCart =
        currentCart.map((item) {
          if (item.productId == productId) {
            return item.copyWith(quantity: newQuantity);
          }
          return item;
        }).toList();

    final cartValue = _calculateCartValue(updatedCart);
    if (cartValue > maxCartValue) {
      errors.add(
        'Cart value cannot exceed \$${maxCartValue.toStringAsFixed(2)}',
      );
    }

    // Generate warnings
    if (newQuantity > (stockCount * 0.8)) {
      warnings.add('Low stock: Only $stockCount items remaining');
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Validates the entire cart for checkout
  static ValidationResult validateCartForCheckout(List<CartItem> cartItems) {
    final errors = <String>[];
    final warnings = <String>[];

    if (cartItems.isEmpty) {
      errors.add('Cart is empty');
      return ValidationResult(
        isValid: false,
        errors: errors,
        warnings: warnings,
      );
    }

    // Check each item
    for (final item in cartItems) {
      if (item.quantity <= 0) {
        errors.add('${item.name} has invalid quantity');
      }

      if (item.price <= 0) {
        errors.add('${item.name} has invalid price');
      }

      if (item.countInStock < item.quantity) {
        errors.add(
          '${item.name} is out of stock (requested: ${item.quantity}, available: ${item.countInStock})',
        );
      }

      if (item.countInStock > 0 &&
          item.countInStock < 5 &&
          item.quantity <= item.countInStock) {
        warnings.add(
          '${item.name} has low stock (${item.countInStock} remaining)',
        );
      }
    }

    final cartValue = _calculateCartValue(cartItems);
    if (cartValue <= 0) {
      errors.add('Cart value must be greater than zero');
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Private helper to calculate cart value
  static double _calculateCartValue(List<CartItem> items) {
    return items.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  }

  /// Private helper to generate warnings
  static List<String> _generateWarnings(
    CartItem item,
    List<CartItem> currentCart,
    int stockCount,
  ) {
    final warnings = <String>[];

    // Low stock warning
    if (stockCount > 0 && stockCount <= 5) {
      warnings.add('Low stock: Only $stockCount items remaining');
    }

    // High quantity warning
    if (item.quantity >= 10) {
      warnings.add('Large quantity selected');
    }

    // Similar items in cart warning
    final similarItems =
        currentCart
            .where(
              (cartItem) =>
                  cartItem.category == item.category &&
                  cartItem.productId != item.productId,
            )
            .length;

    if (similarItems >= 3) {
      warnings.add('You have similar items in your cart');
    }

    return warnings;
  }
}

/// Result of cart validation operations
class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;

  const ValidationResult({
    required this.isValid,
    required this.errors,
    required this.warnings,
  });

  bool get hasWarnings => warnings.isNotEmpty;

  String get firstError => errors.isNotEmpty ? errors.first : '';
  String get allErrors => errors.join('\n');
  String get allWarnings => warnings.join('\n');
}
