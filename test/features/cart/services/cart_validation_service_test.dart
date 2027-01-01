import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/services/cart_validation_service.dart';
import '../../../helpers/mock_supabase.dart';

void main() {
  group('CartValidationService Unit Tests', () {
    // Standard mock items for testing
    final itemSufficient = CartItem(
      id: 'item-1',
      productId: 'prod-1',
      name: 'Dress 1',
      price: 1500,
      quantity: 2,
      imageUrl: '',
      description: '',
      category: '',
      color: const [],
      images: const [],
      brand: '',
      countInStock: 10,
      numReviews: 0,
      rating: 0,
    );

    final itemExceeded = CartItem(
      id: 'item-2',
      productId: 'prod-2',
      name: 'Shoes 2',
      price: 2500,
      quantity: 5,
      imageUrl: '',
      description: '',
      category: '',
      color: const [],
      images: const [],
      brand: '',
      countInStock: 2,
      numReviews: 0,
      rating: 0,
    );

    final itemOutOfStock = CartItem(
      id: 'item-3',
      productId: 'prod-3',
      name: 'Scarf 3',
      price: 500,
      quantity: 1,
      imageUrl: '',
      description: '',
      category: '',
      color: const [],
      images: const [],
      brand: '',
      countInStock: 0,
      numReviews: 0,
      rating: 0,
    );

    test('Empty cart validation is always valid', () async {
      final mockClient = FakeSupabaseClient({});
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([]);
      expect(result.isValid, isTrue);
      expect(result.itemResults, isEmpty);
      expect(result.invalidItems, isEmpty);
    });

    test('Sufficient stock validation', () async {
      // Mock db returns 10 items in stock for prod-1
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-1', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10}
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([itemSufficient]);
      expect(result.isValid, isTrue);
      expect(result.itemResults.length, 1);
      
      final first = result.itemResults.first;
      expect(first.isValid, isTrue);
      expect(first.isOutOfStock, isFalse);
      expect(first.exceedsStock, isFalse);
      expect(first.availableStock, 10);
    });

    test('Exceeded stock validation', () async {
      // Mock db returns 3 items in stock for prod-2
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-2', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3}
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([itemExceeded]);
      expect(result.isValid, isFalse);
      expect(result.exceededStockItems.length, 1);
      expect(result.outOfStockItems, isEmpty);
      
      final first = result.itemResults.first;
      expect(first.isValid, isFalse);
      expect(first.isOutOfStock, isFalse);
      expect(first.exceedsStock, isTrue);
      expect(first.availableStock, 3);
      expect(first.suggestedQuantity, 3);
    });

    test('allows a listing with available status and unspecified quantity', () async {
      final item = CartItem(
        id: 'item-4',
        productId: 'prod-4',
        name: 'Handmade basket',
        price: 500,
        quantity: 3,
        imageUrl: '',
        description: '',
        category: '',
        color: const [],
        images: const [],
        brand: '',
        countInStock: -1,
        numReviews: 0,
        rating: 0,
      );
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-4', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': null, 'availability_status': 'available'}
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([item]);
      expect(result.isValid, isTrue);
      expect(result.itemResults.single.availableStock, -1);
    });

    test('Out of stock validation', () async {
      // Mock db returns 0 items in stock for prod-3
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-3', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 0}
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([itemOutOfStock]);
      expect(result.isValid, isFalse);
      expect(result.outOfStockItems.length, 1);
      expect(result.exceededStockItems, isEmpty);
      
      final first = result.itemResults.first;
      expect(first.isValid, isFalse);
      expect(first.isOutOfStock, isTrue);
      expect(first.exceedsStock, isFalse);
      expect(first.availableStock, 0);
      expect(first.suggestedQuantity, 0);
    });

    test('Combined validation with multiple items', () async {
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-1', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10},
          {'id': 'prod-2', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3},
          {'id': 'prod-3', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 0},
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateCart([
        itemSufficient,
        itemExceeded,
        itemOutOfStock,
      ]);

      expect(result.isValid, isFalse);
      expect(result.invalidItems.length, 2);
      expect(result.outOfStockItems.length, 1);
      expect(result.exceededStockItems.length, 1);
    });

    test('marks paused or moderated listings as unavailable', () async {
      final mockClient = FakeSupabaseClient({
        'products': [
          {
            'id': 'prod-1',
            'status': 'approved',
            'listing_state': 'paused',
            'count_in_stock': 10,
          },
        ],
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateItem(itemSufficient);
      expect(result.isListingUnavailable, isTrue);
      expect(result.isValid, isFalse);
      expect(result.isUnavailable, isTrue);
    });

    test('treats a product hidden by public RLS or deleted as unavailable', () async {
      final mockClient = FakeSupabaseClient({'products': <Map<String, dynamic>>[]});
      final service = CartValidationService(client: mockClient);

      final result = await service.validateItem(itemSufficient);
      expect(result.isListingUnavailable, isTrue);
      expect(result.isValid, isFalse);
    });

    test('Graceful fallback to cached countInStock on network/db error', () async {
      // Create a mock client that throws when calling from()
      final mockClient = ErrorFakeSupabaseClient();
      final service = CartValidationService(client: mockClient);

      // Validate cart containing items with cached counts:
      // itemSufficient (cache = 10), itemExceeded (cache = 2, but requested = 5)
      final result = await service.validateCart([itemSufficient, itemExceeded]);

      // Since database failed, it uses cached countInStock:
      // For prod-1: requested=2, cached=10 -> valid
      // For prod-2: requested=5, cached=2 -> exceedsStock
      expect(result.isValid, isFalse);
      expect(result.exceededStockItems.length, 1);
      
      final prod1Result = result.itemResults.firstWhere((r) => r.item.productId == 'prod-1');
      expect(prod1Result.isVerified, isFalse);
      expect(prod1Result.isValid, isFalse);
      expect(prod1Result.availableStock, 10);

      final prod2Result = result.itemResults.firstWhere((r) => r.item.productId == 'prod-2');
      expect(prod2Result.isVerified, isFalse);
      expect(prod2Result.isValid, isFalse);
      expect(prod2Result.exceedsStock, isTrue);
      expect(prod2Result.availableStock, 2);
    });

    test('validateItem helper method', () async {
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-1', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10}
        ]
      });
      final service = CartValidationService(client: mockClient);

      final result = await service.validateItem(itemSufficient);
      expect(result.isValid, isTrue);
      expect(result.availableStock, 10);
    });

    test('canCheckout helper method returns true only when all items are valid', () async {
      final mockClient = FakeSupabaseClient({
        'products': [
          {'id': 'prod-1', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10},
          {'id': 'prod-2', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3},
        ]
      });
      final service = CartValidationService(client: mockClient);

      // prod-1 requested 2, stock 10 (valid)
      // prod-2 requested 5, stock 3 (invalid)
      final canCheckoutInvalid = await service.canCheckout([itemSufficient, itemExceeded]);
      expect(canCheckoutInvalid, isFalse);

      final canCheckoutValid = await service.canCheckout([itemSufficient]);
      expect(canCheckoutValid, isTrue);
    });
  });
}

class ErrorFakeSupabaseClient extends Fake implements SupabaseClient {
  @override
  SupabaseQueryBuilder from(String table) {
    throw Exception('Database connection failed');
  }
}
