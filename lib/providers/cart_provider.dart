import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/cart_item.dart';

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
      final response = await http.get(Uri.parse('https://backend-production-a887.up.railway.app/api/cart'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        final items = data.map((json) => CartItem.fromJson(json)).toList();
        state = CartState(items: items);
      } else {
        state = CartState(error: 'Failed to load cart');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }

  Future<void> addToCart(CartItem item) async {
    try {
      final response = await http.post(
        Uri.parse('https://backend-production-a887.up.railway.app/api/cart'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(item.toJson()),
      );
      if (response.statusCode == 201) {
        fetchCart();
      } else {
        throw Exception('Failed to add item to cart');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }

  Future<void> removeFromCart(String productId) async {
    try {
      final response = await http.delete(
        Uri.parse('https://backend-production-a887.up.railway.app/api/cart/$productId'),
      );
      if (response.statusCode == 200) {
        fetchCart();
      } else {
        throw Exception('Failed to remove item from cart');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }

  Future<void> updateQuantity(String itemId, int newQuantity) async {
    try {
      final response = await http.put(
        Uri.parse('https://backend-production-a887.up.railway.app/api/cart/$itemId'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'qty': newQuantity}),
      );
      if (response.statusCode == 200) {
        fetchCart();
      } else {
        throw Exception('Failed to update quantity');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }

  Future<void> moveToWishlist(String itemId) async {
    try {
      final response = await http.post(
        Uri.parse('https://backend-production-a887.up.railway.app/api/cart'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'itemId': itemId}),
      );
      if (response.statusCode == 200) {
        removeFromCart(itemId);
      } else {
        throw Exception('Failed to move item to wishlist');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }
}