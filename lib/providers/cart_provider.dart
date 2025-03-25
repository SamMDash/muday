import 'package:flutter/material.dart';

class CartProvider extends ChangeNotifier {
  final List<Map<String, dynamic>> _cartItems = [];

  List<Map<String, dynamic>> get cartItems => _cartItems;

  int get itemCount => _cartItems.fold(0, (sum, item) => sum + ((item['quantity'] ?? 0) as int));

  void addToCart(Map<String, dynamic> item) {
    final existingItem = _cartItems.firstWhere(
      (cartItem) => cartItem['id'] == item['id'],
      orElse: () => {},
    );

    if (existingItem.isNotEmpty) {
      existingItem['quantity'] += item['quantity'];
    } else {
      _cartItems.add(item);
    }
    notifyListeners();
  }

  void increment(int id) {
    final item = _cartItems.firstWhere((cartItem) => cartItem['id'] == id);
    item['quantity'] += 1;
    notifyListeners();
  }

  void decrement(int id) {
    final item = _cartItems.firstWhere((cartItem) => cartItem['id'] == id);
    if (item['quantity'] > 1) {
      item['quantity'] -= 1;
    } else {
      _cartItems.remove(item);
    }
    notifyListeners();
  }

  void removeFromCart(int id) {
    _cartItems.removeWhere((cartItem) => cartItem['id'] == id);
    notifyListeners();
  }

  void updateQuantity(int id, int quantity) {
    final item = _cartItems.firstWhere((cartItem) => cartItem['id'] == id);
    item['quantity'] = quantity;
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }
}