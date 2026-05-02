import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/cart/data/models/discount.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import '../../../auth/services/auth_service.dart';
import '../../../auth/utils/token_storage.dart';
import '../../../../app/config/config.dart';
import '../../../../core/sync/sync_manager.dart';
import '../../utils/cart_storage.dart';

/// CartState holds the current state of the cart, including items, loading, and error info
class CartState {
  final List<CartItem> items;
  final AppliedDiscount? appliedDiscount;
  final bool isLoading;
  final String? error;

  CartState({
    this.items = const [],
    this.appliedDiscount,
    this.isLoading = false,
    this.error,
  });

  CartState copyWith({
    List<CartItem>? items,
    AppliedDiscount? appliedDiscount,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      appliedDiscount: appliedDiscount ?? this.appliedDiscount,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  double get subtotal =>
      items.fold(0, (sum, item) => sum + (item.price * item.quantity));

  double get discountAmount => appliedDiscount?.discountAmount ?? 0;

  double get total => subtotal - discountAmount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartState &&
          runtimeType == other.runtimeType &&
          items == other.items &&
          appliedDiscount == other.appliedDiscount &&
          isLoading == other.isLoading &&
          error == other.error;

  @override
  int get hashCode => Object.hash(items, appliedDiscount, isLoading, error);
}

// Creating the provider
final cartProviderNotifier = StateNotifierProvider<CartNotifier, CartState>((
  ref,
) {
  return CartNotifier(ref);
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._ref) : super(CartState()) {
    _loadInitialCart();
  }

  final Ref _ref;
  final SyncManager _syncManager = SyncManager.instance;

  // UUID for generating unique cart item IDs
  final _uuid = Uuid();

  Future<void> _queueCartWrite({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    String? entityId,
  }) async {
    try {
      await _syncManager.queueOperation(
        endpoint: endpoint,
        method: method,
        data: data,
        entityType: 'cart',
        entityId: entityId,
        priority: 1,
      );
    } catch (_) {
      // Keep cart UX resilient even if queueing fails.
    }
  }

  /// Load cart on initialization - starts with local storage
  Future<void> _loadInitialCart() async {
    try {
      final localItems = await CartStorage.getLocalCart();
      if (localItems.isNotEmpty) {
        state = CartState(items: localItems);
      }
      // Then try to fetch from server to sync
      await fetchCart();
    } catch (e) {
      state = state.copyWith(error: 'Failed to load cart: $e');
    }
  }

  // Get cart items
  List<CartItem> get cartItems => state.items;

  // Get cart total
  double get cartTotal => state.total;

  // Fetch cart data from server or local storage
  Future<void> fetchCart() async {
    // Don't set isLoading if we already have items to prevent UI flicker
    if (state.items.isEmpty) {
      state = state.copyWith(isLoading: true);
    }

    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        // User not signed in - just use local storage
        final localItems = await CartStorage.getLocalCart();
        final cleanItems = _filterCorruptedItems(localItems);
        state = CartState(items: cleanItems, isLoading: false);
        return;
      }

      final response = await http
          .get(
            Uri.parse(ApiConfig.cartUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Check the structure of the response
        if (data['cartItems'] != null) {
          final cartItems = data['cartItems'] as List;

          final serverItems =
              cartItems
                  .map((json) {
                    try {
                      return CartItem.fromJson(json);
                    } catch (e) {
                      return null;
                    }
                  })
                  .whereType<CartItem>()
                  .toList();

          // Filter out corrupted server items
          final cleanServerItems = _filterCorruptedItems(serverItems);

          // Merge server items with local items
          final mergedItems = await CartStorage.mergeWithServerCart(
            cleanServerItems,
          );

          state = CartState(items: mergedItems);

          // Update local storage with merged items
          await CartStorage.saveLocalCart(mergedItems);
        } else {
          // No server items, just use local items
          final localItems = await CartStorage.getLocalCart();
          final cleanItems = _filterCorruptedItems(localItems);
          state = CartState(items: cleanItems);
        }
      } else if (response.statusCode == 401) {
        // Handle unauthorized - likely token expired
        state = CartState(
          items: state.items,
          isLoading: false,
          error: 'Session expired temporarily. Retrying automatically.',
        );

        // Fall back to local storage
        final localItems = await CartStorage.getLocalCart();
        final cleanItems = _filterCorruptedItems(localItems);
        state = CartState(items: cleanItems, isLoading: false);
      } else {
        // Keep existing items if we have them, or fall back to local
        final localItems = await CartStorage.getLocalCart();
        final cleanItems = _filterCorruptedItems([
          ...state.items,
          ...localItems,
        ]);
        state = CartState(error: 'Failed to refresh cart', items: cleanItems);
      }
    } catch (e) {
      // Keep existing items if we have them, or fall back to local
      final localItems = await CartStorage.getLocalCart();
      final cleanItems = _filterCorruptedItems([...state.items, ...localItems]);
      state = CartState(error: 'Connection error', items: cleanItems);
    }
  }

  // Filter out obviously corrupted cart items
  List<CartItem> _filterCorruptedItems(List<CartItem> items) {
    return items.where((item) {
      // Remove items with corrupted data
      if (item.quantity > 99 ||
          item.quantity <= 0 ||
          item.productId.isEmpty ||
          item.name.isEmpty ||
          item.price <= 0) {
        return false;
      }
      return true;
    }).toList();
  }

  // Add item to cart with CartItem directly
  Future<void> addToCart(CartItem item) async {
    try {
      final authState = _ref.read(authServiceProvider);
      if (!authState.isAuthenticated || authState.hasLimitedAccess || authState.pendingRegistrationFee) {
        state = state.copyWith(
          error: 'Registration payment is required before adding items to cart.',
        );
        return;
      }

      final token = await TokenStorage.getToken();

      // Always add to local storage first for immediate UI feedback
      await CartStorage.addToLocalCart(item);

      // Update state with local items
      final localItems = await CartStorage.getLocalCart();
      state = CartState(items: localItems);

      if (token != null) {
        // If user is signed in, also add to server
        final requestBody = {'productId': item.productId, 'qty': item.quantity};

        final response = await http.post(
          Uri.parse(ApiConfig.cartUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );

        if (response.statusCode == 201 || response.statusCode == 200) {
          // Successfully added to server - no need to fetch since local is already updated
          // The server will be synced on next fetchCart call
        } else {
          // Server failed but local storage succeeded, that's okay
          // User will see the item locally and it will sync later
          await _queueCartWrite(
            endpoint: ApiConfig.cartUrl,
            method: 'POST',
            data: requestBody,
            entityId: item.productId,
          );
        }
      }
      // If not signed in, item is saved locally and will sync when they sign in
    } catch (e) {
      final token = await TokenStorage.getToken();
      if (token != null) {
        await _queueCartWrite(
          endpoint: ApiConfig.cartUrl,
          method: 'POST',
          data: {'productId': item.productId, 'qty': item.quantity},
          entityId: item.productId,
        );
      }
      state = state.copyWith(error: e.toString());
    }
  }

  // Remove item from cart by id
  Future<void> removeFromCart(String id) async {
    try {
      // Find the item to get productId
      final item = state.items.firstWhere(
        (item) => item.id == id || item.productId == id,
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
              rating: 0.0,
              manufacturer: '',
            ),
      );

      String productId = item.productId.isNotEmpty ? item.productId : id;

      // Always remove from local storage first for immediate UI feedback
      await CartStorage.removeFromLocalCart(productId);

      // Update state with local items
      final localItems = await CartStorage.getLocalCart();
      state = CartState(items: localItems);

      final token = await TokenStorage.getToken();

      if (token != null) {
        // If user is signed in, also remove from server
        final response = await http.delete(
          Uri.parse('${ApiConfig.cartUrl}/$productId'),
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          // Successfully removed from server - no need to fetch since local is already updated
          // The server will be synced on next fetchCart call
        } else {
          // Server failed but local storage succeeded, that's okay
          // The item is removed locally and will sync later
          await _queueCartWrite(
            endpoint: '${ApiConfig.cartUrl}/$productId',
            method: 'DELETE',
            entityId: productId,
          );
        }
      }
      // If not signed in, item is removed locally
    } catch (e) {
      final token = await TokenStorage.getToken();
      if (token != null) {
        await _queueCartWrite(
          endpoint: '${ApiConfig.cartUrl}/$id',
          method: 'DELETE',
          entityId: id,
        );
      }
      state = state.copyWith(error: e.toString());
    }
  }

  // Add item to cart
  Future<void> addItem(Product product, int quantity) async {
    final authState = _ref.read(authServiceProvider);
    if (!authState.isAuthenticated || authState.hasLimitedAccess || authState.pendingRegistrationFee) {
      state = state.copyWith(
        error: 'Registration payment is required before adding items to cart.',
      );
      return;
    }

    final cartItem = CartItem(
      id: _uuid.v4(),
      productId: product.id,
      name: product.name,
      price: product.price,
      imageUrl: product.imageUrl,
      quantity: quantity,
      description: product.description,
      category: product.category,
      color: const <String>[],
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      manufacturer: product.manufacturer,
    );

    await addToCart(cartItem);
  }

  // Clear entire cart
  Future<void> clearCart() async {
    try {
      // Clear local storage first
      await CartStorage.clearLocalCart();

      // Update state immediately
      state = CartState(items: []);

      final token = await TokenStorage.getToken();

      if (token != null) {
        // If user is signed in, also clear server cart
        final response = await http.delete(
          Uri.parse(ApiConfig.cartUrl),
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          // Successfully cleared server cart
        } else {
          // Server failed - try alternative clear method
          await _forceClearServerCart(token);
          await _queueCartWrite(
            endpoint: ApiConfig.cartUrl,
            method: 'DELETE',
            entityId: 'all',
          );
        }
      }
    } catch (e) {
      final token = await TokenStorage.getToken();
      if (token != null) {
        await _queueCartWrite(
          endpoint: ApiConfig.cartUrl,
          method: 'DELETE',
          entityId: 'all',
        );
      }
      state = state.copyWith(error: e.toString());
    }
  }

  // Force clear server cart using alternative method
  Future<void> _forceClearServerCart(String token) async {
    try {
      // Try to fetch current cart and remove items one by one
      final response = await http.get(
        Uri.parse(ApiConfig.cartUrl),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['cartItems'] != null) {
          final cartItems = data['cartItems'] as List;
          for (final item in cartItems) {
            final productId = item['product']?['_id'] ?? item['productId'];
            if (productId != null) {
              await http.delete(
                Uri.parse('${ApiConfig.cartUrl}/$productId'),
                headers: {'Authorization': 'Bearer $token'},
              );
            }
          }
        }
      }
    } catch (e) {
      // Ignore errors in fallback method
    }
  }

  // Increase quantity of an item
  Future<void> increaseQuantity(String productId) async {
    final item = state.items.firstWhere(
      (item) => item.productId == productId,
      orElse: () => throw Exception('Item not found'),
    );

    final updatedItem = item.copyWith(quantity: item.quantity + 1);
    await updateCartItem(updatedItem);
  }

  // Decrease quantity of an item
  Future<void> decreaseQuantity(String productId) async {
    final item = state.items.firstWhere(
      (item) => item.productId == productId,
      orElse: () => throw Exception('Item not found'),
    );

    if (item.quantity > 1) {
      final updatedItem = item.copyWith(quantity: item.quantity - 1);
      await updateCartItem(updatedItem);
    } else {
      await removeFromCart(productId);
    }
  }

  // Update cart item (for quantity changes)
  Future<void> updateCartItem(CartItem updatedItem) async {
    try {
      // Update local storage first
      await CartStorage.updateLocalCartQuantity(
        updatedItem.productId,
        updatedItem.quantity,
      );

      // Update state with local items
      final localItems = await CartStorage.getLocalCart();
      state = CartState(items: localItems);

      final token = await TokenStorage.getToken();

      if (token != null) {
        // If user is signed in, also update server
        final requestBody = {
          'productId': updatedItem.productId,
          'qty': updatedItem.quantity,
        };

        final response = await http.put(
          Uri.parse('${ApiConfig.cartUrl}/${updatedItem.productId}'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );

        if (response.statusCode == 200) {
          // Successfully updated on server - no need to fetch since local is already updated
          // The server will be synced on next fetchCart call
        } else {
          // Server failed but local storage succeeded, that's okay
          await _queueCartWrite(
            endpoint: '${ApiConfig.cartUrl}/${updatedItem.productId}',
            method: 'PUT',
            data: requestBody,
            entityId: updatedItem.productId,
          );
        }
      }
    } catch (e) {
      final token = await TokenStorage.getToken();
      if (token != null) {
        await _queueCartWrite(
          endpoint: '${ApiConfig.cartUrl}/${updatedItem.productId}',
          method: 'PUT',
          data: {'productId': updatedItem.productId, 'qty': updatedItem.quantity},
          entityId: updatedItem.productId,
        );
      }
      state = state.copyWith(error: e.toString());
    }
  }

  // Sync local cart to server when user signs in
  Future<void> syncLocalCartToServer() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return;

      final localItems = await CartStorage.getLocalCart();
      if (localItems.isEmpty) return;

      // Sync each item to server
      for (final item in localItems) {
        final requestBody = {'productId': item.productId, 'qty': item.quantity};

        await http.post(
          Uri.parse(ApiConfig.cartUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );
      }

      // After syncing, fetch fresh data from server
      fetchCart();
    } catch (e) {
      // Sync failed, but that's okay - items are still stored locally
    }
  }

  /// Apply a discount coupon to the cart
  Future<DiscountValidationResult> applyDiscount(String couponCode) async {
    if (couponCode.trim().isEmpty) {
      return DiscountValidationResult.error('Please enter a coupon code');
    }

    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return DiscountValidationResult.error(
          'Please sign in to apply coupons',
        );
      }

      final subtotal = state.subtotal;
      if (subtotal <= 0) {
        return DiscountValidationResult.error(
          'Add items to cart before applying coupon',
        );
      }

      // Call discount validation API
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/discounts/validate'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'code': couponCode.toUpperCase(),
              'subtotal': subtotal,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final discount = Discount.fromJson(data['discount']);
        final discountAmount = (data['discountAmount'] ?? 0).toDouble();

        // Apply the discount
        final appliedDiscount = AppliedDiscount(
          discount: discount,
          discountAmount: discountAmount,
        );

        state = state.copyWith(appliedDiscount: appliedDiscount);
        return DiscountValidationResult.success(discount, discountAmount);
      } else {
        final errorData = json.decode(response.body);
        return DiscountValidationResult.error(
          errorData['message'] ?? 'Invalid coupon code',
        );
      }
    } catch (e) {
      return DiscountValidationResult.error(
        'Failed to validate coupon. Please try again.',
      );
    }
  }

  /// Remove applied discount from cart
  void removeDiscount() {
    state = state.copyWith(appliedDiscount: null);
  }

  /// Get current discount code if applied
  String? get appliedDiscountCode => state.appliedDiscount?.discount.code;

  /// Check if a discount is currently applied
  bool get hasDiscount => state.appliedDiscount != null;
}
