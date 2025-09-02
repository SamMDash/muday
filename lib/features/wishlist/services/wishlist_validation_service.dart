import '../../cart/data/models/cart_item.dart';

/// Service for validating wishlist operations
class WishlistValidationService {
  /// Validation result for wishlist operations
  static const int maxItemsInWishlist = 200; // More generous limit for wishlist

  /// Validates if an item can be added to wishlist
  static ValidationResult validateAddToWishlist({
    required CartItem item,
    required List<CartItem> currentWishlist,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    // Check wishlist size limit
    if (currentWishlist.length >= maxItemsInWishlist) {
      errors.add('Maximum $maxItemsInWishlist items allowed in wishlist');
    }

    // Check if item already exists
    final existingItemIndex = currentWishlist.indexWhere(
      (wishlistItem) => wishlistItem.productId == item.productId,
    );

    if (existingItemIndex != -1) {
      errors.add('Item is already in your wishlist');
    }

    // Validate item details
    if (item.name.trim().isEmpty) {
      errors.add('Product name is required');
    }

    if (item.price <= 0) {
      errors.add('Product price must be greater than zero');
    }

    // Generate warnings for low stock
    if (item.countInStock <= 0) {
      warnings.add('This item is currently out of stock');
    } else if (item.countInStock <= 5) {
      warnings.add('Low stock: Only ${item.countInStock} items remaining');
    }

    // Warning for high price items
    if (item.price > 500) {
      warnings.add('High-value item - consider price alerts');
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Validates moving items to cart
  static ValidationResult validateMoveToCart({
    required List<CartItem> selectedItems,
    required List<CartItem> currentCart,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    if (selectedItems.isEmpty) {
      errors.add('No items selected to move to cart');
    }

    // Check if any items would exceed cart limits when moved
    for (final item in selectedItems) {
      final existingInCartIndex = currentCart.indexWhere(
        (cartItem) => cartItem.productId == item.productId,
      );

      // Check stock availability
      if (item.countInStock <= 0) {
        errors.add('${item.name} is out of stock');
      } else if (existingInCartIndex != -1) {
        warnings.add('${item.name} is already in your cart');
      }
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }

  /// Validates bulk operations (select all, remove all, etc.)
  static ValidationResult validateBulkOperation({
    required String operation,
    required List<CartItem> selectedItems,
    required List<CartItem> allItems,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    if (selectedItems.isEmpty && operation != 'select_all') {
      errors.add('No items selected');
    }

    switch (operation) {
      case 'remove_all':
        if (selectedItems.length == allItems.length) {
          warnings.add('This will clear your entire wishlist');
        }
        break;
      case 'move_all_to_cart':
        if (selectedItems.length > 10) {
          warnings.add('Moving ${selectedItems.length} items to cart');
        }
        break;
    }

    return ValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
    );
  }
}

/// Result of wishlist validation operations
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
