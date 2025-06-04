import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';

// Define cart state
class CartState {
  final List<CartItem> items;
  final bool isLoading;
  final String? error;

  CartState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  CartState copyWith({
    List<CartItem>? items,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  double get total => items.fold(
        0,
        (sum, item) => sum + (item.price * item.quantity),
      );
}

// Creating the provider
final cartProviderNotifier = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier();
});

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(CartState()) {
    _loadCartFromPrefs();
  }
  
  // UUID for generating unique cart item IDs
  final _uuid = Uuid();

  // Get cart items
  List<CartItem> get cartItems => state.items;

  // Get cart total
  double get cartTotal => state.total;
  
  // Fetch cart data - added method to fix error
  Future<void> fetchCart() async {
    await _loadCartFromPrefs();
  }
  
  // Add item to cart with CartItem directly - added method to fix error
  void addToCart(CartItem item) {
    final currentItems = [...state.items];
    final existingIndex = currentItems.indexWhere(
      (existingItem) => existingItem.productId == item.productId,
    );

    if (existingIndex >= 0) {
      // Update quantity if item already exists
      final existingItem = currentItems[existingIndex];
      currentItems[existingIndex] = existingItem.copyWith(
        quantity: existingItem.quantity + item.quantity,
      );
    } else {
      // Add new item
      currentItems.add(item);
    }

    state = state.copyWith(items: currentItems);
    _saveCartToPrefs();
  }
  
  // Remove item from cart by id - added method to fix error
  void removeFromCart(String id) {
    final currentItems = [...state.items];
    currentItems.removeWhere((item) => item.id == id);

    state = state.copyWith(items: currentItems);
    _saveCartToPrefs();
  }

  // Add item to cart
  void addItem(Product product, int quantity) {
    final currentItems = [...state.items];
    final existingIndex = currentItems.indexWhere(
      (item) => item.productId == product.id,
    );

    if (existingIndex >= 0) {
      // Update quantity if item already exists
      final existingItem = currentItems[existingIndex];
      currentItems[existingIndex] = existingItem.copyWith(
        quantity: existingItem.quantity + quantity,
      );
    } else {
      // Add new item
      currentItems.add(CartItem(
        id: _uuid.v4(),
        productId: product.id,
        name: product.name,
        price: product.price,
        imageUrl: product.imageUrl,
        quantity: quantity,
        description: product.description,        category: product.category,
        color: product.colors,
        images: product.images,
        brand: product.brand,
        countInStock: product.countInStock,
        numReviews: product.numReviews,
        rating: product.rating,
        material: product.material,
      ));
    }

    state = state.copyWith(items: currentItems);
    _saveCartToPrefs();
  }

  // Update item quantity
  void updateQuantity(String productId, int quantity) {
    final currentItems = [...state.items];
    final itemIndex = currentItems.indexWhere(
      (item) => item.productId == productId,
    );

    if (itemIndex >= 0) {
      if (quantity <= 0) {
        // Remove item if quantity is 0 or less
        currentItems.removeAt(itemIndex);
      } else {
        // Update quantity
        currentItems[itemIndex] = currentItems[itemIndex].copyWith(
          quantity: quantity,
        );
      }

      state = state.copyWith(items: currentItems);
      _saveCartToPrefs();
    }
  }

  // Remove item from cart
  void removeItem(String productId) {
    final currentItems = [...state.items];
    currentItems.removeWhere((item) => item.productId == productId);

    state = state.copyWith(items: currentItems);
    _saveCartToPrefs();
  }

  // Clear cart
  void clearCart() {
    state = state.copyWith(items: []);
    _saveCartToPrefs();
  }

  // Increase item quantity by 1
  void increaseQuantity(String itemId) {
    final currentItems = [...state.items];
    final itemIndex = currentItems.indexWhere((item) => item.id == itemId);

    if (itemIndex >= 0) {
      currentItems[itemIndex] = currentItems[itemIndex].copyWith(
        quantity: currentItems[itemIndex].quantity + 1,
      );

      state = state.copyWith(items: currentItems);
      _saveCartToPrefs();
    }
  }

  // Decrease item quantity by 1
  void decreaseQuantity(String itemId) {
    final currentItems = [...state.items];
    final itemIndex = currentItems.indexWhere((item) => item.id == itemId);

    if (itemIndex >= 0) {
      final currentQuantity = currentItems[itemIndex].quantity;
      if (currentQuantity > 1) {
        currentItems[itemIndex] = currentItems[itemIndex].copyWith(
          quantity: currentQuantity - 1,
        );
      } else {
        // Remove item if quantity would be 0
        currentItems.removeAt(itemIndex);
      }

      state = state.copyWith(items: currentItems);
      _saveCartToPrefs();
    }
  }

  // Load cart from SharedPreferences
  Future<void> _loadCartFromPrefs() async {
    state = state.copyWith(isLoading: true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString('cart');

      if (cartJson != null) {
        final List<dynamic> decodedItems = jsonDecode(cartJson);
        final List<CartItem> items = [];

        for (final item in decodedItems) {
          try {
            final cartItem = CartItem.fromJson(item);
            items.add(cartItem);
          } catch (e) {
            // Skip invalid items
          }
        }

        state = state.copyWith(items: items, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false, 
        error: 'Failed to load cart: ${e.toString()}',
      );
    }
  }

  // Save cart to SharedPreferences
  Future<void> _saveCartToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = jsonEncode(
        state.items.map((item) => item.toJson()).toList(),
      );

      await prefs.setString('cart', cartJson);
    } catch (e) {
      state = state.copyWith(error: 'Failed to save cart');
    }
  }
}