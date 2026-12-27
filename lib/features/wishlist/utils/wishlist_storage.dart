import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/sync/local_outbox_processor.dart';
import '../../cart/data/models/cart_item.dart';

/// SQLite-backed, account-scoped wishlist snapshots.
class WishlistStorage {
  static const String _legacyKey = 'local_wishlist_items';
  static const String _entityType = 'wishlist_item';

  static final LocalEntityStore _store = LocalEntityStore();

  static bool _isActiveUser(String? userId) =>
      userId != null &&
      userId.isNotEmpty &&
      Supabase.instance.client.auth.currentSession != null &&
      Supabase.instance.client.auth.currentUser?.id == userId;

  static Future<List<CartItem>> getLocalWishlist({String? userId}) async {
    if (!_isActiveUser(userId)) return [];
    try {
      final store = _store;
      var rows = await store.getAll(_entityType, expectedUserId: userId);
      if (!_isActiveUser(userId)) return [];

      // Preserve an existing account's wishlist during the SQLite migration.
      if (rows.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final legacy = prefs.getString('${_legacyKey}_${userId!}');
        if (_isActiveUser(userId) && legacy != null) {
          final decoded = jsonDecode(legacy) as List<dynamic>;
          final migrated = decoded
              .map((value) => CartItem.fromJson(
                    Map<String, dynamic>.from(value as Map),
                  ))
              .toList();
          await saveLocalWishlist(migrated, userId: userId);
          if (_isActiveUser(userId)) {
            await prefs.remove('${_legacyKey}_${userId}');
          }
          rows = await store.getAll(_entityType, expectedUserId: userId);
        }
      }
      if (!_isActiveUser(userId)) return [];
      // Callers mutate this collection when adding/removing saved items.
      // Return a growable copy so add/remove operations never throw.
      return rows
          .map((row) => CartItem.fromJson(row.payload))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveLocalWishlist(
    List<CartItem> items, {
    String? userId,
    bool queueSync = false,
  }) async {
    if (!_isActiveUser(userId)) return;
    try {
      final records = <String, Map<String, dynamic>>{};
      for (final item in items) {
        records[item.productId] = item.toJson();
      }
      if (queueSync) {
        await _store.replaceSnapshotAndEnqueueMutation(
          entityType: _entityType,
          records: records,
          mutationEntityType: 'wishlist_sync',
          mutationEntityId: userId!,
          mutationPayload: {
            'items': items.map((item) => item.toJson()).toList(),
          },
          mutationType: 'wishlist_upsert',
          expectedUserId: userId,
        );
        unawaited(LocalOutboxProcessor.instance.processPending());
      } else {
        await _store.replaceSnapshot(
          entityType: _entityType,
          records: records,
          expectedUserId: userId,
        );
      }
    } catch (_) {
      // A failed durable write must be visible to the caller. In particular,
      // don't report a successful offline wishlist mutation when SQLite did
      // not commit the snapshot/outbox transaction.
      rethrow;
    }
  }

  static Future<void> addToLocalWishlist(
    CartItem item, {
    String? userId,
  }) async {
    final items = await getLocalWishlist(userId: userId);
    if (items.any((entry) => entry.productId == item.productId)) return;
    items.add(item);
    await saveLocalWishlist(items, userId: userId);
  }

  static Future<void> removeFromLocalWishlist(
    String productId, {
    String? userId,
  }) async {
    final items = await getLocalWishlist(userId: userId);
    items.removeWhere((item) => item.productId == productId);
    await saveLocalWishlist(items, userId: userId);
  }

  static Future<bool> isInLocalWishlist(
    String productId, {
    String? userId,
  }) async {
    final items = await getLocalWishlist(userId: userId);
    return items.any((item) => item.productId == productId);
  }

  static Future<void> clearLocalWishlist({String? userId}) async {
    if (!_isActiveUser(userId)) return;
    await _store.replaceSnapshot(
      entityType: _entityType,
      records: const {},
      expectedUserId: userId,
    );
  }

  static Future<List<CartItem>> mergeWithServerWishlist(
    List<CartItem> serverItems, {
    String? userId,
  }) async {
    final localItems = await getLocalWishlist(userId: userId);
    final merged = <String, CartItem>{
      for (final item in serverItems) item.productId: item,
    };
    for (final item in localItems) {
      merged.putIfAbsent(item.productId, () => item);
    }
    return merged.values.toList();
  }
}
