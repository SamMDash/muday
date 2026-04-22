import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/services/auth_service.dart';
import '../../../auth/utils/token_storage.dart';
import '../../../../app/config/config.dart';
import '../../utils/wishlist_storage.dart';

class WishlistState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  WishlistState({this.isLoading = false, this.items = const [], this.error});

  int get itemCount => items.length; // Added itemCount getter

  bool isInWishlist(String? itemId) {
    if (itemId == null) return false;
    return items.any((item) => item.id == itemId);
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>(
  (ref) {
    return WishlistNotifier(ref);
  },
);

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier(this._ref) : super(WishlistState()) {
    _loadInitialWishlist();
  }

  final Ref _ref;

  void clearError() {
    state = WishlistState(items: state.items);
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
        state = WishlistState(
          items: state.items,
          isLoading: false,
          error: 'Session expired temporarily. Retrying automatically.',
        );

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
      final authState = _ref.read(authServiceProvider);
      if (!authState.isAuthenticated || authState.hasLimitedAccess || authState.pendingRegistrationFee) {
        state = WishlistState(
          error: 'Registration payment is required before saving items to your wishlist.',
          items: state.items,
        );
        return;
      }

      final token = await TokenStorage.getToken();

      // Always add to local storage first for immediate UI feedback
      await WishlistStorage.addToLocalWishlist(item);

      // Update state with local items
      final localItems = await WishlistStorage.getLocalWishlist();
      state = WishlistState(items: localItems);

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
      state = WishlistState(error: e.toString(), items: state.items);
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
              manufacturer: '',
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
      final authState = _ref.read(authServiceProvider);
      if (!authState.isAuthenticated || authState.hasLimitedAccess || authState.pendingRegistrationFee) {
        state = WishlistState(
          error: 'Registration payment is required before moving items to cart.',
          items: state.items,
        );
        return;
      }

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

  Future<void> clearWishlist() async {
    final existingItems = List<CartItem>.from(state.items);
    state = WishlistState(items: const [], isLoading: false);

    try {
      await WishlistStorage.clearLocalWishlist();

      final token = await TokenStorage.getToken();
      if (token != null && existingItems.isNotEmpty) {
        for (final item in existingItems) {
          final productId = item.productId;
          if (productId.isEmpty) continue;

          await http.delete(
            Uri.parse('${ApiConfig.wishlistUrl}/$productId'),
            headers: {'Authorization': 'Bearer $token'},
          );
        }
      }
    } catch (e) {
      // Restore items when clear fails so user does not lose local state.
      state = WishlistState(
        items: existingItems,
        error: 'Failed to clear wishlist',
      );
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
}
