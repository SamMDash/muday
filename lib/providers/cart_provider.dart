import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/cart_item.dart';
import '../utils/token_storage.dart'; // Import token storage utility
import 'package:logger/logger.dart';
import '../constants/config.dart';

final logger = Logger();

class CartState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  CartState({
    this.isLoading = false,
    this.items = const [],
    this.error,
  });

  int get itemCount => items.length; // Added itemCount getter
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState());

  Future<void> fetchCart() async {
    state = CartState(isLoading: true);
    try {
      // Get authentication token
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        logger.w('fetchCart: No authentication token found');
        state = CartState(error: 'Authentication required');
        return;
      }
      
      final response = await http.get(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Check the structure of the response
        if (data['cartItems'] != null) {
          final cartItems = data['cartItems'] as List;
          
          final items = cartItems.map((json) {
            try {
              return CartItem.fromJson(json);
            } catch (e) {
              logger.e('Error parsing cart item: $e');
              return null;
            }
          }).whereType<CartItem>().toList();
          
          state = CartState(items: items);
        } else {
          state = CartState(items: []);
        }
      } else {
        logger.e('Failed to load cart: ${response.statusCode}');
        state = CartState(error: 'Failed to load cart: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching cart: $e');
      state = CartState(error: 'Error loading cart: ${e.toString()}');
    }
  }

  Future<void> addToCart(CartItem item) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = CartState(error: 'Authentication required');
        return;
      }
      
      // Modify the request to match what the backend expects
      final requestBody = {
        'productId': item.productId, 
        'qty': item.quantity
      };
      
      final response = await http.post(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      if (response.statusCode == 201) {
        fetchCart();  // Refresh the cart after adding
      } else {
        throw Exception('Failed to add item to cart: ${response.body}');
      }
    } catch (e) {
      logger.e('Add to cart error: $e');
      state = CartState(error: e.toString());
    }
  }

  Future<void> removeFromCart(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = CartState(error: 'Authentication required');
        return;
      }
      
      // Find the product ID for this item ID
      String productId = itemId;
      
      // Check if this is a cart item ID or already a product ID
      final itemIndex = state.items.indexWhere((item) => item.id == itemId);
      if (itemIndex != -1) {
        // It's a cart item ID, so we need to get its product ID
        productId = state.items[itemIndex].productId;
      }
      
      final response = await http.delete(
        Uri.parse('${ApiConfig.cartUrl}/$productId'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        // Optimistically update the state
        if (itemIndex != -1) {
          final updatedItems = List<CartItem>.from(state.items);
          updatedItems.removeAt(itemIndex);
          state = CartState(items: updatedItems);
        }
        
        // Then fetch the updated cart
        await Future.delayed(const Duration(milliseconds: 300));
        fetchCart();
      } else {
        throw Exception('Failed to remove item from cart: ${response.body}');
      }
    } catch (e) {
      logger.e('Remove from cart error: $e');
      state = CartState(error: e.toString());
    }
  }

  Future<void> updateQuantity(String itemId, int newQuantity) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = CartState(error: 'Authentication required');
        return;
      }
      
      final response = await http.put(
        Uri.parse('${ApiConfig.cartUrl}/$itemId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({'qty': newQuantity}),
      );
      if (response.statusCode == 200) {
        fetchCart();
      } else {
        throw Exception('Failed to update quantity');
      }
    } catch (e) {
      logger.e('Update quantity error: $e');
      state = CartState(error: e.toString());
    }
  }

  Future<void> moveToWishlist(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = CartState(error: 'Authentication required');
        return;
      }
      
      final response = await http.post(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({'itemId': itemId}),
      );
      if (response.statusCode == 200) {
        removeFromCart(itemId);
      } else {
        throw Exception('Failed to move item to wishlist');
      }
    } catch (e) {
      logger.e('Move to wishlist error: $e');
      state = CartState(error: e.toString());
    }
  }
}