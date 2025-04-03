import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cart_item.dart';
import '../utils/token_storage.dart';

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
    state = WishlistState(isLoading: true);
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        print('fetchWishlist: No authentication token found');
        state = WishlistState(error: 'Authentication required');
        return;
      }
      
      print('fetchWishlist: Fetching wishlist data...');
      final response = await http.get(
        Uri.parse('http://localhost:5000/api/v1/wishlist'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      print('fetchWishlist response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Wishlist data structure: ${data.keys}');
        
        // Check the structure of the response
        if (data['wishlistItems'] != null) {
          final wishlistItems = data['wishlistItems'] as List;
          print('Wishlist items count: ${wishlistItems.length}');
          
          if (wishlistItems.isNotEmpty) {
            print('First wishlist item: ${wishlistItems.first}');
          }
          
          final items = wishlistItems.map((json) {
            try {
              return CartItem.fromJson(json);
            } catch (e) {
              print('Error parsing wishlist item: $e');
              print('Problematic JSON: $json');
              return null;
            }
          }).whereType<CartItem>().toList();
          
          state = WishlistState(items: items);
          print('Wishlist loaded: ${items.length} items');
        } else {
          print('No wishlistItems found in response');
          state = WishlistState(items: []);
        }
      } else {
        print('Failed to load wishlist: ${response.statusCode} - ${response.body}');
        state = WishlistState(error: 'Failed to load wishlist: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching wishlist: $e');
      state = WishlistState(error: 'Error loading wishlist: ${e.toString()}');
    }
  }

  Future<void> addToWishlist(CartItem item) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = WishlistState(error: 'Authentication required');
        return;
      }
      
      // Add debug logging
      print('Adding to wishlist: ${item.productId}, qty: ${item.quantity}');
      
      // Create request body similar to the cart
      final requestBody = {
        'productId': item.productId
      };
      
      final response = await http.post(
        Uri.parse('http://localhost:5000/api/v1/wishlist'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      print('Add to wishlist response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        fetchWishlist();  // Refresh the wishlist after adding
      } else {
        throw Exception('Failed to add item to wishlist: ${response.body}');
      }
    } catch (e) {
      print('Add to wishlist error: $e');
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
      
      print('Removing from wishlist: $itemId');
      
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
        Uri.parse('http://localhost:5000/api/v1/wishlist/${item.productId}'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      print('Remove from wishlist response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        fetchWishlist();
      } else {
        throw Exception('Failed to remove item from wishlist: ${response.body}');
      }
    } catch (e) {
      print('Remove from wishlist error: $e');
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
        Uri.parse('http://localhost:5000/api/v1/cart'),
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
      state = WishlistState(error: e.toString());
    }
  }
}