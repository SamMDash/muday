import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/cart_item.dart';

/// Local storage service for cart items
/// Stores account-scoped cart snapshots; null user IDs never read or write data
class CartStorage {
  static const String _cartKey = 'local_cart_items';

  static bool _isActiveUser(String? userId) {
    if (userId == null || userId.isEmpty) return false;
    try {
      return Supabase.instance.client.auth.currentUser?.id == userId;
    } catch (_) {
      return false;
    }
  }

  static String? _keyForUser(String? userId) =>
      userId == null || userId.isEmpty ? null : '${_cartKey}_${userId}';

  /// Get cart items from local storage
  static Future<List<CartItem>> getLocalCart({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null || !_isActiveUser(userId)) return [];
      final cartJson = prefs.getString(key);
      if (!_isActiveUser(userId)) return [];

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
  static Future<void> saveLocalCart(List<CartItem> items, {String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null || !_isActiveUser(userId)) return;
      final cartJson = json.encode(items.map((item) => item.toJson()).toList());
      await prefs.setString(key, cartJson);
      if (!_isActiveUser(userId)) await prefs.remove(key);
    } catch (e) {
      // Handle error silently
    }
  }

  /// Add item to local cart
  static Future<void> addToLocalCart(CartItem item, {String? userId}) async {
    final currentItems = await getLocalCart(userId: userId);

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

    await saveLocalCart(currentItems, userId: userId);
  }

  /// Remove item from local cart
  static Future<void> removeFromLocalCart(String productId, {String? userId}) async {
    final currentItems = await getLocalCart(userId: userId);
    currentItems.removeWhere(
      (item) => item.productId == productId || item.id == productId,
    );
    await saveLocalCart(currentItems, userId: userId);
  }

  /// Update item quantity in local cart
  static Future<void> updateLocalCartQuantity(
    String productId,
    int quantity, {
    String? userId,
  }) async {
    final currentItems = await getLocalCart(userId: userId);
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
      await saveLocalCart(currentItems, userId: userId);
    }
  }

  /// Check if item is in local cart
  static Future<bool> isInLocalCart(String productId, {String? userId}) async {
    final items = await getLocalCart(userId: userId);
    return items.any((item) => item.productId == productId);
  }

  /// Clear local cart (used when syncing with server)
  static Future<void> clearLocalCart({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null) {
        await prefs.remove(_cartKey);
      } else if (_isActiveUser(userId)) {
        await prefs.remove(key);
      }
    } catch (e) {
      // Handle error silently
    }
  }

  /// Sync local cart with server cart
  /// This merges local items with server items, preferring server data but validating it
  static Future<List<CartItem>> mergeWithServerCart(
    List<CartItem> serverItems, {
    String? userId,
  }) async {
    final localItems = await getLocalCart(userId: userId);
    final mergedItems = <CartItem>[];
    final serverProductIds = <String, CartItem>{};

    // Create a map of server items by productId for easy lookup
    for (final serverItem in serverItems) {
      serverProductIds[serverItem.productId] = serverItem;
    }

    // Process server items - but validate them first
    for (final serverItem in serverItems) {
      // Skip obviously corrupted items (quantity > 99 or empty productId)
      if (serverItem.quantity > 99 ||
          serverItem.productId.isEmpty ||
          serverItem.name.isEmpty) {
        continue; // Skip this corrupted item
      }

      // Use server quantity as the authoritative source, but cap it at reasonable values
      final finalQuantity = serverItem.quantity > 10 ? 1 : serverItem.quantity;

      mergedItems.add(serverItem.copyWith(quantity: finalQuantity));
    }

    // Add local items that don't exist on server
    for (final localItem in localItems) {
      if (!serverProductIds.containsKey(localItem.productId)) {
        mergedItems.add(localItem);
      }
    }

    return mergedItems;
  }
}
