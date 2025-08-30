import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../cart/data/models/cart_item.dart';

/// Local storage service for wishlist items
/// This allows users to save wishlist items locally even when not signed in
class WishlistStorage {
  static const String _wishlistKey = 'local_wishlist_items';

  /// Get wishlist items from local storage
  static Future<List<CartItem>> getLocalWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistJson = prefs.getString(_wishlistKey);

      if (wishlistJson == null) {
        return [];
      }

      final List<dynamic> wishlistData = json.decode(wishlistJson);
      final items = wishlistData
          .map((json) => CartItem.fromJson(json))
          .toList();
      return items;
    } catch (e) {
      return [];
    }
  }

  /// Save wishlist items to local storage
  static Future<void> saveLocalWishlist(List<CartItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistJson = json.encode(
        items.map((item) => item.toJson()).toList(),
      );
      await prefs.setString(_wishlistKey, wishlistJson);
    } catch (e) {
      // Handle error silently or log to proper logging service
    }
  }

  /// Add item to local wishlist
  static Future<void> addToLocalWishlist(CartItem item) async {
    final currentItems = await getLocalWishlist();

    // Check if item already exists
    final existingIndex = currentItems.indexWhere(
      (existing) => existing.productId == item.productId,
    );

    if (existingIndex == -1) {
      currentItems.add(item);
      await saveLocalWishlist(currentItems);
    }
  }

  /// Remove item from local wishlist
  static Future<void> removeFromLocalWishlist(String productId) async {
    final currentItems = await getLocalWishlist();
    currentItems.removeWhere((item) => item.productId == productId);
    await saveLocalWishlist(currentItems);
  }

  /// Check if item is in local wishlist
  static Future<bool> isInLocalWishlist(String productId) async {
    final items = await getLocalWishlist();
    return items.any((item) => item.productId == productId);
  }

  /// Clear local wishlist (used when syncing with server)
  static Future<void> clearLocalWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_wishlistKey);
    } catch (e) {
      // Handle error silently
    }
  }

  /// Sync local wishlist with server wishlist
  /// This merges local items with server items, preferring server data
  static Future<List<CartItem>> mergeWithServerWishlist(
    List<CartItem> serverItems,
  ) async {
    final localItems = await getLocalWishlist();
    final mergedItems = <CartItem>[];
    final serverProductIds = serverItems.map((item) => item.productId).toSet();

    // Add all server items first
    mergedItems.addAll(serverItems);

    // Add local items that don't exist on server
    for (final localItem in localItems) {
      if (!serverProductIds.contains(localItem.productId)) {
        mergedItems.add(localItem);
      }
    }

    return mergedItems;
  }
}
