import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/cart/services/cart_validation_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';

void main() {
  group('Cart Validation Service Tests', () {
    // Test data
    final testCartItem = CartItem(
      id: 'test-item-1',
      productId: 'product-1',
      name: 'Test Product',
      price: 29.99,
      quantity: 2,
      imageUrl: 'test-image.jpg',
      description: 'Test description',
      category: 'Test Category',
      color: ['Red', 'Blue'],
      images: ['image1.jpg', 'image2.jpg'],
      brand: 'Test Brand',
      countInStock: 10,
      numReviews: 5,
      rating: 4.5,
      material: 'Cotton',
    );

    test('should allow valid item to be added to cart', () {
      final result = CartValidationService.validateAddToCart(
        item: testCartItem,
        currentCart: [],
        stockCount: 10,
      );

      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
    });

    test('should reject item with no stock', () {
      final result = CartValidationService.validateAddToCart(
        item: testCartItem,
        currentCart: [],
        stockCount: 0,
      );

      expect(result.isValid, isFalse);
      expect(result.errors, contains('This item is out of stock'));
    });

    test('should reject quantity exceeding stock', () {
      final highQuantityItem = testCartItem.copyWith(quantity: 15);

      final result = CartValidationService.validateAddToCart(
        item: highQuantityItem,
        currentCart: [],
        stockCount: 10,
      );

      expect(result.isValid, isFalse);
      expect(result.errors, contains('Only 10 items available in stock'));
    });

    test('should reject quantity exceeding maximum per item', () {
      final highQuantityItem = testCartItem.copyWith(quantity: 150);

      final result = CartValidationService.validateAddToCart(
        item: highQuantityItem,
        currentCart: [],
        stockCount: 200,
      );

      expect(result.isValid, isFalse);
      expect(result.errors, contains('Maximum quantity per item is 99'));
    });

    test('should warn for low stock items', () {
      final result = CartValidationService.validateAddToCart(
        item: testCartItem,
        currentCart: [],
        stockCount: 3,
      );

      expect(result.isValid, isTrue);
      expect(result.warnings, contains('Low stock: Only 3 items remaining'));
    });

    test('should validate quantity update correctly', () {
      final result = CartValidationService.validateQuantityUpdate(
        productId: 'product-1',
        newQuantity: 5,
        currentCart: [testCartItem],
        stockCount: 10,
      );

      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
    });

    test('should reject negative quantity update', () {
      final result = CartValidationService.validateQuantityUpdate(
        productId: 'product-1',
        newQuantity: -1,
        currentCart: [testCartItem],
        stockCount: 10,
      );

      expect(result.isValid, isFalse);
      expect(result.errors, contains('Quantity cannot be negative'));
    });

    test('should validate empty cart for checkout', () {
      final result = CartValidationService.validateCartForCheckout([]);

      expect(result.isValid, isFalse);
      expect(result.errors, contains('Cart is empty'));
    });

    test('should validate valid cart for checkout', () {
      final result = CartValidationService.validateCartForCheckout([
        testCartItem,
      ]);

      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
    });

    test('should detect out of stock items during checkout validation', () {
      final outOfStockItem = testCartItem.copyWith(
        quantity: 5,
        countInStock: 2,
      );

      final result = CartValidationService.validateCartForCheckout([
        outOfStockItem,
      ]);

      expect(result.isValid, isFalse);
      expect(result.errors.first, contains('out of stock'));
    });
  });
}
