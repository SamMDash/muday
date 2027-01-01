import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/marketing/data/models/coupon_models.dart';
import 'package:uuid/uuid.dart';
import '../../../auth/services/auth_service.dart';
import '../../../../core/sync/sync_manager.dart';
import '../../../../core/sync/local_outbox_processor.dart';
import '../../utils/cart_storage.dart';
import '../../services/cart_service.dart';
import '../../services/cart_validation_service.dart';
import '../../utils/cart_quantity_policy.dart';
import '../../utils/coupon_redemption_policy.dart';

/// CartState holds the current state of the cart, including items, loading, and error info
class CartState {
  final List<CartItem> items;
  final CouponApplication? appliedCoupon;
  final bool isLoading;
  final String? error;

  CartState({
    this.items = const [],
    this.appliedCoupon,
    this.isLoading = false,
    this.error,
  });

  CartState copyWith({
    List<CartItem>? items,
    CouponApplication? appliedCoupon,
    bool clearAppliedCoupon = false,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      appliedCoupon: clearAppliedCoupon ? null : appliedCoupon ?? this.appliedCoupon,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  double get subtotal =>
      items.fold(0, (sum, item) => sum + (item.price * item.quantity));

  double get discountAmount => appliedCoupon?.discountAmount ?? 0;

  double get total => subtotal - discountAmount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartState &&
          runtimeType == other.runtimeType &&
          items == other.items &&
          appliedCoupon == other.appliedCoupon &&
          isLoading == other.isLoading &&
          error == other.error;

  @override
  int get hashCode => Object.hash(items, appliedCoupon, isLoading, error);
}

// Provider for CartService
final cartServiceProvider = Provider<CartService>((ref) {
  return CartService();
});

// Creating the provider
final cartProviderNotifier = StateNotifierProvider<CartNotifier, CartState>((
  ref,
) {
  final cartService = ref.watch(cartServiceProvider);
  return CartNotifier(ref, cartService);
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._ref, this._cartService) : super(CartState()) {
    _syncManager.registerOperationHandler('cart', _processQueuedCartOperation);
    _ref.listen<AuthState>(authServiceProvider, (previous, next) {
      if (previous?.user?.id != next.user?.id) {
        unawaited(_handleAccountChange(next.user?.id));
      }
    });
    _loadInitialCart();
  }

  final Ref _ref;
  final CartService _cartService;
  final CartValidationService _validationService = CartValidationService();
  String? get _currentUserId => Supabase.instance.client.auth.currentUser?.id;

  String? _requireAuthenticatedOwner() {
    final authState = _ref.read(authServiceProvider);
    final ownerUserId = authState.isAuthenticated ? authState.user?.id : null;
    if (ownerUserId == null || ownerUserId != _currentUserId) {
      state = CartState(error: 'Please sign in to use your cart.');
      return null;
    }
    return ownerUserId;
  }
  final SyncManager _syncManager = SyncManager.instance;

  // UUID for generating unique cart item IDs
  final _uuid = Uuid();


  Future<void> _processQueuedCartOperation(SyncOperation operation) async {
    final data = operation.data ?? const <String, dynamic>{};
    final ownerUserId = data['ownerUserId']?.toString() ?? '';
    if (ownerUserId.isEmpty ||
        Supabase.instance.client.auth.currentUser?.id != ownerUserId) {
      throw const SyncOperationDeferred(
        'Waiting for the account that created this cart change.',
      );
    }
    if (operation.endpoint == 'cart/clear') {
      await _cartService.clearCartForUser(ownerUserId);
      return;
    }
    final productId = data['productId']?.toString() ?? '';
    final quantity = int.tryParse(data['quantity']?.toString() ?? '');
    if (productId.isEmpty || quantity == null) {
      throw FormatException('Invalid queued cart operation.');
    }
    await _cartService.setQuantityForUser(
      expectedUserId: ownerUserId,
      productId: productId,
      quantity: quantity,
    );
  }

  Future<void> _handleAccountChange(String? userId) async {
    if (userId == null) {
      state = CartState();
      return;
    }
    state = CartState();
    try {
      final localItems = await CartStorage.getLocalCart(userId: userId);
      if (_currentUserId != userId) return;
      state = CartState(items: _filterCorruptedItems(localItems));
      await fetchCart();
    } catch (_) {
      if (_currentUserId != userId) return;
      state = CartState(items: const [], error: 'Unable to load this account cart.');
    }
  }

  @override
  void dispose() {
    _syncManager.unregisterOperationHandler('cart');
    super.dispose();
  }

  /// Load cart on initialization - starts with local storage
  Future<void> _loadInitialCart() async {
    final ownerUserId = _currentUserId;
    if (ownerUserId == null) {
      state = CartState();
      return;
    }
    try {
      final localItems = await CartStorage.getLocalCart(userId: ownerUserId);
      if (_currentUserId != ownerUserId) return;
      state = CartState(items: _filterCorruptedItems(localItems));
      unawaited(fetchCart());
    } catch (e) {
      if (_currentUserId != ownerUserId) return;
      state = state.copyWith(error: 'Failed to load cart: $e');
    }
  }

  // Get cart items
  List<CartItem> get cartItems => state.items;

  // Get cart total
  double get cartTotal => state.total;

  // Fetch cart data from Supabase or local storage
  Future<void> fetchCart() async {
    final requestUserId = _currentUserId;
    try {
      final authState = _ref.read(authServiceProvider);

      if (requestUserId == null || !authState.isAuthenticated) {
        state = CartState();
        return;
      }

      await LocalOutboxProcessor.instance.processPending();
      if (_currentUserId != requestUserId) return;
      if (await LocalOutboxProcessor.instance.hasPendingCartSync(requestUserId)) return;
      final cartData = await _cartService.getCart();
      if (_currentUserId != requestUserId) return;

      if (cartData != null && cartData['cart_items'] != null) {
        final cartItems = cartData['cart_items'] as List;

        final serverItems =
            cartItems
                .map((json) {
                  try {
                    // Map Supabase fields to CartItem
                    return CartItem.fromJson({
                      ...json,
                      '_id': json['_id'] ?? json['id'] ?? _uuid.v4(),
                      'product': json['product'] ??
                          json['product_id'] ?? json['productId'],
                      'qty': json['qty'] ?? json['quantity'],
                    });
                  } catch (e) {
                    return null;
                  }
                })
                .whereType<CartItem>()
                .toList();

        // Filter out corrupted server items
        final cleanServerItems = _filterCorruptedItems(serverItems);

        // Merge server items with local items
        final mergedItems = await _mergeWithServerCart(
          cleanServerItems,
        );

        if (_currentUserId != requestUserId) return;
        state = CartState(items: mergedItems);
        await CartStorage.saveLocalCart(mergedItems, userId: requestUserId);
      } else {
        // No server items, just use local items
        final localItems = await CartStorage.getLocalCart(userId: requestUserId);
        if (_currentUserId != requestUserId) return;
        final List<CartItem> cleanItems = _filterCorruptedItems(localItems);
        state = CartState(items: cleanItems);
      }
    } catch (e) {
      if (_currentUserId != requestUserId) return;
      final localItems = await CartStorage.getLocalCart(userId: requestUserId);
      if (_currentUserId != requestUserId) return;
      final List<CartItem> cleanItems = _filterCorruptedItems(localItems);
      state = state.copyWith(items: cleanItems, isLoading: false);
    }
  }

  /// Add item to cart
  Future<void> addItem(Product product, {int quantity = 1}) async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return;
    if (product.status.toLowerCase() != 'approved' ||
        product.listingState.toLowerCase() != 'active') {
      state = state.copyWith(error: 'This listing is not currently available.');
      return;
    }

    final candidate = CartItem(
      id: _uuid.v4(),
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: quantity,
      imageUrl: product.imageUrl,
      description: product.description,
      category: product.category,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      manufacturer: product.manufacturer,
      discount: product.discountPercentage,
      isNew: product.isNew,
      color: const [],
      images: product.images,
    );
    final live = await _validationService.validateItem(candidate);
    if (!live.isVerified) {
      state = state.copyWith(error: 'Reconnect to verify this listing before adding it to your selection.');
      return;
    }
    if (live.isListingUnavailable || live.isOutOfStock) {
      state = state.copyWith(error: 'This listing is no longer available.');
      return;
    }

    final existingIndex = state.items.indexWhere((item) => item.productId == product.id);
    final existingQuantity = existingIndex < 0 ? 0 : state.items[existingIndex].quantity;
    final incrementError = CartQuantityPolicy.validate(
      quantity: quantity,
      availableStock: live.availableStock,
    );
    final validationError = incrementError ?? CartQuantityPolicy.validate(
      quantity: existingQuantity + quantity,
      availableStock: live.availableStock,
    );
    if (validationError != null) {
      state = state.copyWith(error: validationError);
      return;
    }

    final updatedItems = List<CartItem>.from(state.items);
    if (existingIndex != -1) {
      final existingItem = updatedItems[existingIndex];
      updatedItems[existingIndex] = existingItem.copyWith(
        quantity: existingItem.quantity + quantity,
        countInStock: live.availableStock,
      );
    } else {
      updatedItems.add(candidate.copyWith(countInStock: live.availableStock));
    }

    state = state.copyWith(items: updatedItems);
    await CartStorage.saveLocalCart(updatedItems, userId: ownerUserId, queueSync: true);
  }

  /// Remove item from cart
  Future<void> removeItem(String productId) async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return;
    final updatedItems = state.items.where(
      (item) => item.productId != productId,
    ).toList();

    state = state.copyWith(items: updatedItems);
    await CartStorage.saveLocalCart(updatedItems, userId: ownerUserId, queueSync: true);
  }

  /// Update item quantity
  Future<void> updateQuantity(String productId, int quantity) async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return;
    final currentIndex = state.items.indexWhere((item) => item.productId == productId);
    if (currentIndex < 0) return;
    final currentItem = state.items[currentIndex];
    var availableStock = currentItem.countInStock;
    if (quantity > currentItem.quantity) {
      final live = await _validationService.validateItem(currentItem);
      if (!live.isVerified) {
        state = state.copyWith(error: 'Reconnect to verify this listing before increasing its quantity.');
        return;
      }
      if (live.isListingUnavailable || live.isOutOfStock) {
        state = state.copyWith(error: 'This listing is no longer available. You can keep or remove it from your selection.');
        return;
      }
      availableStock = live.availableStock;
    }
    final validationError = CartQuantityPolicy.validate(
      quantity: quantity,
      availableStock: availableStock,
      allowZero: true,
    );
    if (validationError != null) {
      state = state.copyWith(error: validationError);
      return;
    }

    final updatedItems = state.items.map((item) {
      if (item.productId == productId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).where((item) => item.quantity > 0).toList();

    state = state.copyWith(items: updatedItems);
    await CartStorage.saveLocalCart(updatedItems, userId: ownerUserId, queueSync: true);
  }

  /// Increase quantity by 1
  Future<void> increaseQuantity(String productId) async {
    final item = state.items.firstWhere((item) => item.productId == productId);
    await updateQuantity(productId, item.quantity + 1);
  }

  /// Decrease quantity by 1
  Future<void> decreaseQuantity(String productId) async {
    final item = state.items.firstWhere((item) => item.productId == productId);
    if (item.quantity > 1) {
      await updateQuantity(productId, item.quantity - 1);
    } else {
      await removeItem(productId);
    }
  }

  /// Remove item from cart (alias for compatibility)
  Future<void> removeFromCart(String productId) async {
    await removeItem(productId);
  }

  /// Add item to cart (compatibility alias for CartItem)
  Future<bool> addToCart(CartItem item) async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return false;
    final live = await _validationService.validateItem(item);
    if (!live.isVerified) {
      state = state.copyWith(error: 'Reconnect to verify this listing before adding it to your selection.');
      return false;
    }
    if (live.isListingUnavailable || live.isOutOfStock) {
      state = state.copyWith(error: 'This saved listing is no longer available and cannot be added to your cart selection.');
      return false;
    }
    final existingIndex = state.items.indexWhere((i) => i.productId == item.productId);
    final existingQuantity = existingIndex < 0 ? 0 : state.items[existingIndex].quantity;
    final incrementError = CartQuantityPolicy.validate(
      quantity: item.quantity,
      availableStock: live.availableStock,
    );
    final validationError = incrementError ?? CartQuantityPolicy.validate(
      quantity: existingQuantity + item.quantity,
      availableStock: live.availableStock,
    );
    if (validationError != null) {
      state = state.copyWith(error: validationError);
      return false;
    }

    final updatedItems = List<CartItem>.from(state.items);
    final index = updatedItems.indexWhere((i) => i.productId == item.productId);
    
    if (index != -1) {
      updatedItems[index] = updatedItems[index].copyWith(
        quantity: updatedItems[index].quantity + item.quantity,
      );
    } else {
      updatedItems.add(item);
    }

    state = state.copyWith(items: updatedItems);
    await CartStorage.saveLocalCart(updatedItems, userId: ownerUserId, queueSync: true);
    return true;
  }


  /// Replace the saved cart snapshot after validating its current listing.
  Future<bool> updateCartItem(CartItem item) async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return false;
    final live = await _validationService.validateItem(item);
    if (!live.isVerified || live.isListingUnavailable || live.isOutOfStock) {
      state = state.copyWith(error: 'This listing cannot be updated because its current availability could not be confirmed.');
      return false;
    }
    final validationError = CartQuantityPolicy.validate(
      quantity: item.quantity,
      availableStock: live.availableStock,
    );
    if (validationError != null) {
      state = state.copyWith(error: validationError);
      return false;
    }
    final index = state.items.indexWhere((entry) => entry.productId == item.productId);
    if (index < 0) return false;
    final updatedItems = List<CartItem>.from(state.items);
    updatedItems[index] = item.copyWith(countInStock: live.availableStock);
    state = state.copyWith(items: updatedItems);
    await CartStorage.saveLocalCart(updatedItems, userId: ownerUserId, queueSync: true);
    return true;
  }

  /// Clear cart
  Future<void> clearCart() async {
    final ownerUserId = _requireAuthenticatedOwner();
    if (ownerUserId == null) return;
    state = state.copyWith(items: []);
    await CartStorage.saveLocalCart([], userId: ownerUserId, queueSync: true);
  }

  /// Coupon redemption is unavailable until the server order transaction
  /// validates and records discounts atomically.
  Future<void> applyCoupon(String code) async {
    state = state.copyWith(
      isLoading: false,
      clearAppliedCoupon: true,
      error: CouponRedemptionPolicy.unavailableMessage,
    );
  }

  /// Remove any previously applied coupon from the local cart.
  void removeCoupon() {
    state = state.copyWith(clearAppliedCoupon: true, error: null);
  }

  /// Sync local cart items to server after login
  Future<void> syncLocalCartToServer() async {
    final authState = _ref.read(authServiceProvider);
    final ownerUserId = authState.user?.id;
    if (!authState.isAuthenticated || ownerUserId == null) return;

    try {
      final queuedOperationsApplied =
          await _syncManager.processPendingOperationsForEntity(
        entityType: 'cart',
        entityIdPrefix: ownerUserId,
      );
      if (!queuedOperationsApplied || _currentUserId != ownerUserId) return;

      await fetchCart();
      if (_currentUserId != ownerUserId) return;

      // Legacy guest-cart content is intentionally not imported into an
      // authenticated account. Clear it instead of reviving signed-out data.
      await CartStorage.clearLocalCart();
      await fetchCart();
    } catch (_) {
      // Local data remains intact and will be retried after reconnection.
    }
  }

  List<CartItem> _filterCorruptedItems(List<CartItem> items) {
    return items.where((item) => 
      item.productId.isNotEmpty && 
      item.name.isNotEmpty && 
      item.price >= 0 && 
      item.quantity > 0
    ).toList();
  }

  Future<List<CartItem>> _mergeWithServerCart(List<CartItem> serverItems) async {
    final localItems = await CartStorage.getLocalCart(userId: _currentUserId);
    final Map<String, CartItem> merged = {};

    // Add server items first
    for (final item in serverItems) {
      merged[item.productId] = item;
    }

    // Add local items, overriding or merging quantities
    for (final item in localItems) {
      if (merged.containsKey(item.productId)) {
        // If both have it, take the higher quantity or merge logic
        final serverItem = merged[item.productId]!;
        if (item.quantity > serverItem.quantity) {
          merged[item.productId] = item;
        }
      } else {
        merged[item.productId] = item;
      }
    }

    return merged.values.toList();
  }

  Future<void> _queueCartWrite({
    required String endpoint,
    required String method,
    required String ownerUserId,
    Map<String, dynamic>? data,
  }) async {
    try {
      final productId = data?['productId']?.toString();
      final operationEntityId = productId == null
          ? ownerUserId
          : '$ownerUserId|$productId';
      await _syncManager.queueOperation(
        endpoint: endpoint,
        method: method,
        data: data,
        entityType: 'cart',
        entityId: operationEntityId,
        priority: 1,
      );
    } catch (_) {
      // Keep cart UX resilient even if queueing fails.
    }
  }
}
