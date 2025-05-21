import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/utils/token_storage.dart';
import 'package:logger/logger.dart';
import '../../../../app/config/config.dart';

final logger = Logger();

class WishlistState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  WishlistState({
    this.isLoading = false,
    this.items = const [],
    this.error,
  });

  int get itemCount => items.length; // Added itemCount getter

  bool isInWishlist(String? itemId) {
    if (itemId == null) return false;
    return items.any((item) => item.id == itemId);
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>((ref) {
  return WishlistNotifier();
});

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier() : super(WishlistState());

  Future<void> fetchWishlist() async {
    // Don't set isLoading if we already have items to prevent UI flicker
    if (state.items.isEmpty) {
      state = WishlistState(isLoading: true, items: state.items);
    }
    
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        logger.w('fetchWishlist: No authentication token found');
        // Keep existing items but update error state
        state = WishlistState(
          items: state.items,
          error: 'Please sign in to view your wishlist',
          isLoading: false
        );
        return;
      }
      
      final response = await http.get(
        Uri.parse(ApiConfig.wishlistUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Check the structure of the response
        if (data['wishlistItems'] != null) {
          final wishlistItems = data['wishlistItems'] as List;
          
          final items = wishlistItems.map((json) {
            try {
              return CartItem.fromJson(json);
            } catch (e) {
              logger.e('Error parsing wishlist item: $e');
              return null;
            }
          }).whereType<CartItem>().toList();
          
          state = WishlistState(items: items);
        } else {
          state = WishlistState(items: []);
        }
      } else if (response.statusCode == 401) {
        // Handle unauthorized - likely token expired
        await TokenStorage.deleteTokens();
        state = WishlistState(
          error: 'Your session has expired. Please sign in again.',
          items: []
        );
      } else {
        logger.e('Failed to load wishlist: ${response.statusCode}');
        // Keep existing items if we have them
        state = WishlistState(
          error: 'Failed to refresh wishlist',
          items: state.items
        );
      }
    } catch (e) {
      logger.e('Error fetching wishlist: $e');
      // Keep existing items if we have them
      state = WishlistState(
        error: 'Connection error',
        items: state.items
      );
    }
  }

  Future<void> addToWishlist(CartItem item) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = WishlistState(error: 'Authentication required');
        return;
      }
      
      // Create request body similar to the cart
      final requestBody = {
        'productId': item.productId
      };
      
      final response = await http.post(
        Uri.parse(ApiConfig.wishlistUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        fetchWishlist();  // Refresh the wishlist after adding
      } else {
        throw Exception('Failed to add item to wishlist: ${response.body}');
      }
    } catch (e) {
      logger.e('Add to wishlist error: $e');
      state = WishlistState(error: e.toString());
    }
  }

  Future<void> removeFromWishlist(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = WishlistState(error: 'Authentication required');
        return;
      }
      
      // Find the product ID from the item ID
      final item = state.items.firstWhere(
        (item) => item.id == itemId,
        orElse: () => CartItem(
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
      
      if (item.productId.isEmpty) {
        throw Exception('Item not found in wishlist');
      }
      
      final response = await http.delete(
        Uri.parse('${ApiConfig.wishlistUrl}/${item.productId}'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        fetchWishlist();
      } else {
        throw Exception('Failed to remove item from wishlist: ${response.body}');
      }
    } catch (e) {
      logger.e('Remove from wishlist error: $e');
      state = WishlistState(error: e.toString());
    }
  }

  Future<void> moveToCart(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = WishlistState(error: 'Authentication required');
        return;
      }
      
      // Find the item in the wishlist
      final item = state.items.firstWhere((item) => item.id == itemId);
      
      // Create request body for the cart API
      final requestBody = {
        'productId': item.productId,
        'qty': 1 // Default quantity when adding to cart
      };
      
      final response = await http.post(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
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
      logger.e('Move to cart error: $e');
      state = WishlistState(error: e.toString());
    }
  }
}