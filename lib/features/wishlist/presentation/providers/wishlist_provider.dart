import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/utils/token_storage.dart';
import '../../../../app/config/config.dart';
import '../../utils/wishlist_storage.dart';
import '../../services/wishlist_validation_service.dart';

class WishlistState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;
  final List<String> validationWarnings;
  final bool isSelectionMode;
  final Set<String> selectedItemIds;
  final Map<String, bool>
  moveToCartStatus; // Track move-to-cart status per item

  WishlistState({
    this.isLoading = false,
    this.items = const [],
    this.error,
    this.validationWarnings = const [],
    this.isSelectionMode = false,
    this.selectedItemIds = const {},
    this.moveToCartStatus = const {},
  });

  WishlistState copyWith({
    bool? isLoading,
    List<CartItem>? items,
    String? error,
    List<String>? validationWarnings,
    bool? isSelectionMode,
    Set<String>? selectedItemIds,
    Map<String, bool>? moveToCartStatus,
  }) {
    return WishlistState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      error: error,
      validationWarnings: validationWarnings ?? this.validationWarnings,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedItemIds: selectedItemIds ?? this.selectedItemIds,
      moveToCartStatus: moveToCartStatus ?? this.moveToCartStatus,
    );
  }

  int get itemCount => items.length;
  int get selectedCount => selectedItemIds.length;
  bool get hasSelection => selectedItemIds.isNotEmpty;
  bool get isAllSelected =>
      selectedItemIds.length == items.length && items.isNotEmpty;

  bool isInWishlist(String? itemId) {
    if (itemId == null) return false;
    return items.any((item) => item.id == itemId || item.productId == itemId);
  }

  bool isItemSelected(String itemId) {
    return selectedItemIds.contains(itemId);
  }

  List<CartItem> get selectedItems {
    return items.where((item) => selectedItemIds.contains(item.id)).toList();
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>(
  (ref) {
    return WishlistNotifier();
  },
);

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier() : super(WishlistState()) {
    _loadInitialWishlist();
  }

  /// Load wishlist on initialization - starts with local storage
  Future<void> _loadInitialWishlist() async {
    final localItems = await WishlistStorage.getLocalWishlist();
    if (localItems.isNotEmpty) {
      state = WishlistState(items: localItems);
    }

    // Then try to fetch from server to sync
    fetchWishlist();
  }

  Future<void> fetchWishlist() async {
    // Don't set isLoading if we already have items to prevent UI flicker
    if (state.items.isEmpty) {
      state = WishlistState(isLoading: true, items: state.items);
    }

    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        // User not signed in - just use local storage
        final localItems = await WishlistStorage.getLocalWishlist();
        state = WishlistState(items: localItems, isLoading: false);
        return;
      }

      final response = await http
          .get(
            Uri.parse(ApiConfig.wishlistUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Check the structure of the response
        if (data['wishlistItems'] != null) {
          final wishlistItems = data['wishlistItems'] as List;

          final serverItems =
              wishlistItems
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
          final mergedItems = await WishlistStorage.mergeWithServerWishlist(
            serverItems,
          );

          state = WishlistState(items: mergedItems);

          // Update local storage with merged items
          await WishlistStorage.saveLocalWishlist(mergedItems);
        } else {
          // No server items, just use local items
          final localItems = await WishlistStorage.getLocalWishlist();
          state = WishlistState(items: localItems);
        }
      } else if (response.statusCode == 401) {
        // Handle unauthorized - likely token expired
        await TokenStorage.deleteTokens();

        // Fall back to local storage
        final localItems = await WishlistStorage.getLocalWishlist();
        state = WishlistState(items: localItems, isLoading: false);
      } else {
        // Keep existing items if we have them, or fall back to local
        final localItems = await WishlistStorage.getLocalWishlist();
        state = WishlistState(
          error: 'Failed to refresh wishlist',
          items: state.items.isNotEmpty ? state.items : localItems,
        );
      }
    } catch (e) {
      // Keep existing items if we have them, or fall back to local
      final localItems = await WishlistStorage.getLocalWishlist();
      state = WishlistState(
        error: 'Connection error',
        items: state.items.isNotEmpty ? state.items : localItems,
      );
    }
  }

  Future<void> addToWishlist(CartItem item) async {
    try {
      // Validate the item before adding
      final validationResult = WishlistValidationService.validateAddToWishlist(
        item: item,
        currentWishlist: state.items,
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
      await WishlistStorage.addToLocalWishlist(item);

      // Update state with local items and any warnings
      final localItems = await WishlistStorage.getLocalWishlist();
      state = state.copyWith(
        items: localItems,
        validationWarnings: validationResult.warnings,
        error: null,
      );

      if (token != null) {
        // If user is signed in, also add to server
        final requestBody = {'productId': item.productId};

        final response = await http.post(
          Uri.parse(ApiConfig.wishlistUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );

        if (response.statusCode == 201 || response.statusCode == 200) {
          // Successfully added to server, refresh to get updated data
          fetchWishlist();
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

  Future<void> removeFromWishlist(String itemId) async {
    try {
      // Find the item to get productId
      final item = state.items.firstWhere(
        (item) => item.id == itemId || item.productId == itemId,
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
              discount: 0.0,
              isNew: false,
            ),
      );

      String productId = item.productId.isNotEmpty ? item.productId : itemId;

      // Always remove from local storage first for immediate UI feedback
      await WishlistStorage.removeFromLocalWishlist(productId);

      // Update state with local items
      final localItems = await WishlistStorage.getLocalWishlist();
      state = WishlistState(items: localItems);

      final token = await TokenStorage.getToken();

      if (token != null) {
        // If user is signed in, also remove from server
        final response = await http.delete(
          Uri.parse('${ApiConfig.wishlistUrl}/$productId'),
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          // Successfully removed from server
          fetchWishlist();
        } else {
          // Server failed but local storage succeeded, that's okay
          // The item is removed locally and will sync later
        }
      }
      // If not signed in, item is removed locally
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  Future<void> moveToCart(String itemId) async {
    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        state = WishlistState(
          error: 'Please sign in to move items to cart',
          items: state.items,
        );
        return;
      }

      // Find the item in the wishlist
      final item = state.items.firstWhere((item) => item.id == itemId);

      // Create request body for the cart API
      final requestBody = {
        'productId': item.productId,
        'qty': 1, // Default quantity when adding to cart
      };

      final response = await http.post(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // After successfully adding to cart, remove from wishlist
        removeFromWishlist(itemId);
      } else {
        throw Exception('Failed to move item to cart');
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  /// Sync local wishlist items to server when user signs in
  Future<void> syncLocalWishlistToServer() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return;

      final localItems = await WishlistStorage.getLocalWishlist();

      // Add each local item to server
      for (final item in localItems) {
        final requestBody = {'productId': item.productId};

        await http.post(
          Uri.parse(ApiConfig.wishlistUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode(requestBody),
        );
      }

      // After syncing, fetch fresh data from server
      fetchWishlist();
    } catch (e) {
      // Sync failed, but that's okay - items are still stored locally
    }
  }

  // Selection Mode Methods
  void toggleSelectionMode() {
    state = state.copyWith(
      isSelectionMode: !state.isSelectionMode,
      selectedItemIds: <String>{},
    );
  }

  void exitSelectionMode() {
    state = state.copyWith(isSelectionMode: false, selectedItemIds: <String>{});
  }

  void toggleItemSelection(String itemId) {
    final selectedIds = Set<String>.from(state.selectedItemIds);
    if (selectedIds.contains(itemId)) {
      selectedIds.remove(itemId);
    } else {
      selectedIds.add(itemId);
    }
    state = state.copyWith(selectedItemIds: selectedIds);
  }

  void selectAllItems() {
    final allItemIds = state.items.map((item) => item.id).toSet();
    state = state.copyWith(selectedItemIds: allItemIds);
  }

  void deselectAllItems() {
    state = state.copyWith(selectedItemIds: <String>{});
  }

  // Bulk Operations
  Future<void> removeSelectedItems() async {
    if (state.selectedItemIds.isEmpty) return;

    final selectedIds = List<String>.from(state.selectedItemIds);

    try {
      // Remove from local storage
      for (final itemId in selectedIds) {
        final item = state.items.firstWhere((item) => item.id == itemId);
        await WishlistStorage.removeFromLocalWishlist(item.productId);
      }

      // Update state
      final localItems = await WishlistStorage.getLocalWishlist();
      state = state.copyWith(
        items: localItems,
        selectedItemIds: <String>{},
        isSelectionMode: false,
        error: null,
      );

      // Remove from server if authenticated
      final token = await TokenStorage.getToken();
      if (token != null) {
        for (final itemId in selectedIds) {
          final item = state.items.firstWhere(
            (item) => item.id == itemId,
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

          if (item.productId.isNotEmpty) {
            await http.delete(
              Uri.parse('${ApiConfig.wishlistUrl}/${item.productId}'),
              headers: {'Authorization': 'Bearer $token'},
            );
          }
        }
        fetchWishlist(); // Refresh from server
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to remove items: ${e.toString()}');
    }
  }

  Future<void> moveSelectedItemsToCart() async {
    if (state.selectedItemIds.isEmpty) return;

    final selectedItems = state.selectedItems;

    // Validate the move operation
    final validation = WishlistValidationService.validateMoveToCart(
      selectedItems: selectedItems,
      currentCart: [], // Would need cart state here in a real implementation
    );

    if (!validation.isValid) {
      state = state.copyWith(
        error: validation.firstError,
        validationWarnings: [],
      );
      return;
    }

    try {
      final token = await TokenStorage.getToken();

      if (token == null) {
        state = state.copyWith(error: 'Please sign in to move items to cart');
        return;
      }

      // Move each selected item to cart
      final moveStatus = <String, bool>{};
      for (final item in selectedItems) {
        try {
          final requestBody = {
            'productId': item.productId,
            'qty': 1, // Default quantity when adding to cart
          };

          final response = await http.post(
            Uri.parse(ApiConfig.cartUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: json.encode(requestBody),
          );

          if (response.statusCode == 201 || response.statusCode == 200) {
            moveStatus[item.id] = true;
            // Remove from wishlist after successful move to cart
            await removeFromWishlist(item.id);
          } else {
            moveStatus[item.id] = false;
          }
        } catch (e) {
          moveStatus[item.id] = false;
        }
      }

      // Update state with move results
      final successCount = moveStatus.values.where((success) => success).length;
      final failedCount = moveStatus.length - successCount;

      state = state.copyWith(
        moveToCartStatus: moveStatus,
        selectedItemIds: <String>{},
        isSelectionMode: false,
        validationWarnings:
            failedCount > 0
                ? ['$failedCount items could not be moved to cart']
                : ['$successCount items moved to cart successfully'],
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to move items to cart: ${e.toString()}',
      );
    }
  }

  // Clear validation warnings
  void clearWarnings() {
    state = state.copyWith(validationWarnings: []);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}
