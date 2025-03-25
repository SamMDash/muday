import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

class CartState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  CartState({
    this.isLoading = false,
    this.items = const [],
    this.error,
  });

  int get itemCount => items.fold(0, (total, item) => total + item.quantity);
}

class CartItem {
  final String id;
  final String name;
  final double price;
  final int quantity;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['productId'],
      name: json['name'],
      price: json['price'].toDouble(),
      quantity: json['quantity'],
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState());

  Future<void> fetchCart() async {
    state = CartState(isLoading: true);

    try {
      final response = await http.get(Uri.parse('http://localhost:3000/api/cart'));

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

  Future<void> addToCart(String productId) async {
    try {
      final response = await http.post(
        Uri.parse('http://localhost:3000/api/cart'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'productId': productId, 'quantity': 1}),
      );

      if (response.statusCode == 200) {
        fetchCart();
      } else {
        throw Exception('Failed to add to cart');
      }
    } catch (e) {
      state = CartState(error: e.toString());
    }
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>((ref) {
  return WishlistNotifier();
});

class WishlistState {
  final List<String> productIds;

  WishlistState({this.productIds = const []});

  bool isInWishlist(String productId) => productIds.contains(productId);
}

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier() : super(WishlistState());

  void addToWishlist(String productId) {
    if (!state.isInWishlist(productId)) {
      state = WishlistState(productIds: [...state.productIds, productId]);
    }
  }

  void removeFromWishlist(String productId) {
    state = WishlistState(productIds: state.productIds.where((id) => id != productId).toList());
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<bool> {
  ThemeNotifier() : super(false); // Default to light mode

  void toggleTheme() {
    state = !state;
  }
}