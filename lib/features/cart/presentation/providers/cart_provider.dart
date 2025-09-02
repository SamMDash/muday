import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import '../../../auth/utils/token_storage.dart';
import '../../../../app/config/config.dart';
import '../../utils/cart_storage.dart';
import '../../services/cart_validation_service.dart';

/// CartState holds the current state of the cart, including items, loading, and error info
class CartState {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartState &&
          runtimeType == other.runtimeType &&
          items == other.items &&
          isLoading == other.isLoading &&
          error == other.error &&
          validationWarnings == other.validationWarnings;

  @override
  int get hashCode => Object.hash(items, isLoading, error, validationWarnings);

  final List<CartItem> items;
  final bool isLoading;
  final String? error;
  final List<String> validationWarnings;

  CartState({
    this.items = const [],
    this.isLoading = false,
    this.error,
    this.validationWarnings = const [],
  });

  CartState copyWith({
    List<CartItem>? items,
    bool? isLoading,
    String? error,
    List<String>? validationWarnings,
  }) {
    return CartState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      validationWarnings: validationWarnings ?? this.validationWarnings,
    );
  }

  double get total =>
      items.fold(0, (sum, item) => sum + (item.price * item.quantity));

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
}

// Creating the provider
final cartProviderNotifier = StateNotifierProvider<CartNotifier, CartState>((
  ref,
) {
  return CartNotifier();
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState()) {
    _loadInitialCart();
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

  // UUID for generating unique cart item IDs
  final _uuid = Uuid();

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
        state = CartState(items: localItems, isLoading: false);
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

          // Merge server items with local items
          final mergedItems = await CartStorage.mergeWithServerCart(
            serverItems,
          );

          state = CartState(items: mergedItems);

          // Update local storage with merged items
          await CartStorage.saveLocalCart(mergedItems);
        } else {
          // No server items, just use local items
          final localItems = await CartStorage.getLocalCart();
          state = CartState(items: localItems);
        }
      } else if (response.statusCode == 401) {
        // Handle unauthorized - likely token expired
        await TokenStorage.deleteTokens();

        // Fall back to local storage
        final localItems = await CartStorage.getLocalCart();
        state = CartState(items: localItems, isLoading: false);
      } else {
        // Keep existing items if we have them, or fall back to local
        final localItems = await CartStorage.getLocalCart();
        state = CartState(
          error: 'Failed to refresh cart',
          items: state.items.isNotEmpty ? state.items : localItems,
        );
      }
    } catch (e) {
      // Keep existing items if we have them, or fall back to local
      final localItems = await CartStorage.getLocalCart();
      state = CartState(
        error: 'Connection error',
        items: state.items.isNotEmpty ? state.items : localItems,
      );
    }
  }

  // Add item to cart with CartItem directly
  Future<void> addToCart(CartItem item) async {
    try {
      // Validate the item before adding
      final validationResult = CartValidationService.validateAddToCart(
        item: item,
        currentCart: state.items,
        stockCount: item.countInStock,
      );

      if (!validationResult.isValid) {
        state = state.copyWith(
          error: validationResult.firstError,
          validationWarnings: [],
        );
        return;
      }

      final token = await TokenStorage.getToken();

      // Always add to local storage first for immediate UI feedback
      await CartStorage.addToLocalCart(item);

      // Update state with local items and any warnings
      final localItems = await CartStorage.getLocalCart();
      state = CartState(
        items: localItems,
        validationWarnings: validationResult.warnings,
      );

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
          // Successfully added to server, refresh to get updated data
          fetchCart();
        } else {
          // Server failed but local storage succeeded, that's okay
          // User will see the item locally and it will sync later
        }
      }
      // If not signed in, item is saved locally and will sync when they sign in
    } catch (e) {
      state = state.copyWith(error: e.toString(), validationWarnings: []);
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
              material: '',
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
          // Successfully removed from server
          fetchCart();
        } else {
          // Server failed but local storage succeeded, that's okay
          // The item is removed locally and will sync later
        }
      }
      // If not signed in, item is removed locally
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // Add item to cart
  Future<void> addItem(Product product, int quantity) async {
    final cartItem = CartItem(
      id: _uuid.v4(),
      productId: product.id,
      name: product.name,
      price: product.price,
      imageUrl: product.imageUrl,
      quantity: quantity,
      description: product.description,
      category: product.category,
      color: product.colors,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );

    await addToCart(cartItem);
  }

  // Update item quantity
  Future<void> updateQuantity(String productId, int quantity) async {
    try {
      // Find the item to get stock count
      final existingItem = state.items.firstWhere(
        (item) => item.productId == productId,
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

      // Validate the quantity update
      if (existingItem.productId.isNotEmpty) {
        final validationResult = CartValidationService.validateQuantityUpdate(
          productId: productId,
          newQuantity: quantity,
          currentCart: state.items,
          stockCount: existingItem.countInStock,
        );

        if (!validationResult.isValid) {
          state = state.copyWith(
            error: validationResult.firstError,
            validationWarnings: [],
          );
          return;
        }

        // Update state with warnings if any
        if (validationResult.hasWarnings) {
          state = state.copyWith(validationWarnings: validationResult.warnings);
        }
      }

      // Always update local storage first for immediate UI feedback
      await CartStorage.updateLocalCartQuantity(productId, quantity);

      // Update state with local items
      final localItems = await CartStorage.getLocalCart();
      state = state.copyWith(items: localItems);

      final token = await TokenStorage.getToken();

      if (token != null) {
        // If user is signed in, also update on server
        final requestBody = {'productId': productId, 'qty': quantity};

        final response = await http.put(
          Uri.parse(ApiConfig.cartUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );

        if (response.statusCode == 200) {
          // Successfully updated on server
          fetchCart();
        } else {
          // Server failed but local storage succeeded, that's okay
          // The item is updated locally and will sync later
        }
      }
      // If not signed in, item is updated locally
    } catch (e) {
      state = state.copyWith(error: e.toString(), validationWarnings: []);
    }
  }

  // Remove item from cart
  Future<void> removeItem(String productId) async {
    await removeFromCart(productId);
  }

  // Clear cart
  Future<void> clearCart() async {
    await CartStorage.clearLocalCart();
    state = CartState(items: []);

    final token = await TokenStorage.getToken();
    if (token != null) {
      // Also clear server cart if signed in
      try {
        await http.delete(
          Uri.parse(ApiConfig.cartUrl),
          headers: {'Authorization': 'Bearer $token'},
        );
      } catch (e) {
        // Server clear failed, but local is cleared
      }
    }
  }

  // Increase item quantity by 1
  Future<void> increaseQuantity(String itemId) async {
    final item = state.items.firstWhere((item) => item.id == itemId);
    await updateQuantity(item.productId, item.quantity + 1);
  }

  // Decrease item quantity by 1
  Future<void> decreaseQuantity(String itemId) async {
    final item = state.items.firstWhere((item) => item.id == itemId);
    final newQuantity = item.quantity - 1;

    if (newQuantity <= 0) {
      await removeFromCart(itemId);
    } else {
      await updateQuantity(item.productId, newQuantity);
    }
  }

  /// Sync local cart items to server when user signs in
  Future<void> syncLocalCartToServer() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return;

      final localItems = await CartStorage.getLocalCart();

      // Add each local item to server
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

  /// Validate cart for checkout
  ValidationResult validateCartForCheckout() {
    return CartValidationService.validateCartForCheckout(state.items);
  }

  /// Get cart item count (total number of items, not unique products)
  int get totalItemCount => state.itemCount;

  /// Check if cart has any validation warnings
  bool get hasWarnings => state.validationWarnings.isNotEmpty;

  /// Get current validation warnings
  List<String> get warnings => state.validationWarnings;

  /// Clear validation warnings
  void clearWarnings() {
    state = state.copyWith(validationWarnings: []);
  }
}
