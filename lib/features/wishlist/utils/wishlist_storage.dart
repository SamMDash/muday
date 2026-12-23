import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../cart/data/models/cart_item.dart';

/// Local storage service for wishlist items
/// Stores account-scoped wishlist snapshots; null user IDs never read or write data
class WishlistStorage {
  static const String _wishlistKey = 'local_wishlist_items';

  static bool _isActiveUser(String? userId) {
    if (userId == null || userId.isEmpty) return false;
    try {
      return Supabase.instance.client.auth.currentUser?.id == userId;
    } catch (_) {
      return false;
    }
  }

  static String? _keyForUser(String? userId) =>
      userId == null || userId.isEmpty ? null : '${_wishlistKey}_${userId}';

  /// Get wishlist items from local storage
  static Future<List<CartItem>> getLocalWishlist({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null || !_isActiveUser(userId)) return [];
      final wishlistJson = prefs.getString(key);
      if (!_isActiveUser(userId)) return [];

      if (wishlistJson == null) {
        return [];
      }

      final List<dynamic> wishlistData = json.decode(wishlistJson);
      final items =
          wishlistData.map((json) => CartItem.fromJson(json)).toList();
      return items;
    } catch (e) {
      return [];
    }
  }

  /// Save wishlist items to local storage
  static Future<void> saveLocalWishlist(List<CartItem> items, {String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null || !_isActiveUser(userId)) return;
      final wishlistJson = json.encode(
        items.map((item) => item.toJson()).toList(),
      );
      await prefs.setString(key, wishlistJson);
      if (!_isActiveUser(userId)) await prefs.remove(key);
    } catch (e) {
      // Handle error silently or log to proper logging service
    }
  }

  /// Add item to local wishlist
  static Future<void> addToLocalWishlist(CartItem item, {String? userId}) async {
    final currentItems = await getLocalWishlist(userId: userId);

    // Check if item already exists
    final existingIndex = currentItems.indexWhere(
      (existing) => existing.productId == item.productId,
    );

    if (existingIndex == -1) {
      currentItems.add(item);
      await saveLocalWishlist(currentItems, userId: userId);
    }
  }

  /// Remove item from local wishlist
  static Future<void> removeFromLocalWishlist(String productId, {String? userId}) async {
    final currentItems = await getLocalWishlist(userId: userId);
    currentItems.removeWhere((item) => item.productId == productId);
    await saveLocalWishlist(currentItems, userId: userId);
  }

  /// Check if item is in local wishlist
  static Future<bool> isInLocalWishlist(String productId, {String? userId}) async {
    final items = await getLocalWishlist(userId: userId);
    return items.any((item) => item.productId == productId);
  }

  /// Clear local wishlist (used when syncing with server)
  static Future<void> clearLocalWishlist({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyForUser(userId);
      if (key == null) {
        await prefs.remove(_wishlistKey);
      } else if (_isActiveUser(userId)) {
        await prefs.remove(key);
      }
    } catch (e) {
      // Handle error silently
    }
  }

  /// Sync local wishlist with server wishlist
  /// This merges local items with server items, preferring server data
  static Future<List<CartItem>> mergeWithServerWishlist(
    List<CartItem> serverItems, {
    String? userId,
  }) async {
    final localItems = await getLocalWishlist(userId: userId);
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
