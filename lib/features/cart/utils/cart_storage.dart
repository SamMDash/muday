import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/cart_item.dart';

/// Local storage service for cart items
/// This allows users to save cart items locally even when not signed in
class CartStorage {
  static const String _cartKey = 'local_cart_items';

  /// Get cart items from local storage
  static Future<List<CartItem>> getLocalCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString(_cartKey);

      if (cartJson == null) {
        return [];
      }

      final List<dynamic> cartData = json.decode(cartJson);
      final items = cartData.map((json) => CartItem.fromJson(json)).toList();
      return items;
    } catch (e) {
      return [];
    }
  }

  /// Save cart items to local storage
  static Future<void> saveLocalCart(List<CartItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = json.encode(items.map((item) => item.toJson()).toList());
      await prefs.setString(_cartKey, cartJson);
    } catch (e) {
      // Handle error silently
    }
  }

  /// Add item to local cart
  static Future<void> addToLocalCart(CartItem item) async {
    final currentItems = await getLocalCart();

    // Check if item already exists
    final existingIndex = currentItems.indexWhere(
      (existing) => existing.productId == item.productId,
    );

    if (existingIndex != -1) {
      // Update quantity if item exists
      currentItems[existingIndex] = currentItems[existingIndex].copyWith(
        quantity: currentItems[existingIndex].quantity + item.quantity,
      );
    } else {
      // Add new item
      currentItems.add(item);
    }

    await saveLocalCart(currentItems);
  }

  /// Remove item from local cart
  static Future<void> removeFromLocalCart(String productId) async {
    final currentItems = await getLocalCart();
    currentItems.removeWhere(
      (item) => item.productId == productId || item.id == productId,
    );
    await saveLocalCart(currentItems);
  }

  /// Update item quantity in local cart
  static Future<void> updateLocalCartQuantity(
    String productId,
    int quantity,
  ) async {
    final currentItems = await getLocalCart();
    final itemIndex = currentItems.indexWhere(
      (item) => item.productId == productId || item.id == productId,
    );

    if (itemIndex != -1) {
      if (quantity <= 0) {
        // Remove item if quantity is 0 or less
        currentItems.removeAt(itemIndex);
      } else {
        // Update quantity
        currentItems[itemIndex] = currentItems[itemIndex].copyWith(
          quantity: quantity,
        );
      }
      await saveLocalCart(currentItems);
    }
  }

  /// Check if item is in local cart
  static Future<bool> isInLocalCart(String productId) async {
    final items = await getLocalCart();
    return items.any((item) => item.productId == productId);
  }

  /// Clear local cart (used when syncing with server)
  static Future<void> clearLocalCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cartKey);
    } catch (e) {
      // Handle error silently
    }
  }

  /// Sync local cart with server cart
  /// This merges local items with server items, preferring server data
  static Future<List<CartItem>> mergeWithServerCart(
    List<CartItem> serverItems,
  ) async {
    final localItems = await getLocalCart();
    final mergedItems = <CartItem>[];
    final serverProductIds = <String, CartItem>{};

    // Create a map of server items by productId for easy lookup
    for (final serverItem in serverItems) {
      serverProductIds[serverItem.productId] = serverItem;
    }

    // Add all server items first
    mergedItems.addAll(serverItems);

    // Add local items that don't exist on server, or merge quantities for existing items
    for (final localItem in localItems) {
      if (serverProductIds.containsKey(localItem.productId)) {
        // Item exists on server, update the quantity to be the sum of both
        final serverItem = serverProductIds[localItem.productId]!;
        final mergedItemIndex = mergedItems.indexWhere(
          (item) => item.productId == localItem.productId,
        );
        if (mergedItemIndex != -1) {
          mergedItems[mergedItemIndex] = serverItem.copyWith(
            quantity: serverItem.quantity + localItem.quantity,
          );
        }
      } else {
        // Item doesn't exist on server, add it
        mergedItems.add(localItem);
      }
    }

    return mergedItems;
  }
}
