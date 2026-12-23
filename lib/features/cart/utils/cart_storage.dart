import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/sync/local_outbox_processor.dart';
import '../data/models/cart_item.dart';

/// SQLite-backed, account-scoped cart snapshots.
class CartStorage {
  static const String _legacyKey = 'local_cart_items';
  static const String _entityType = 'cart_item';

  static final LocalEntityStore _store = LocalEntityStore();

  static bool _isActiveUser(String? userId) =>
      userId != null &&
      userId.isNotEmpty &&
      Supabase.instance.client.auth.currentSession != null &&
      Supabase.instance.client.auth.currentUser?.id == userId;

  static Future<List<CartItem>> getLocalCart({String? userId}) async {
    if (!_isActiveUser(userId)) return [];
    try {
      final store = _store;
      var rows = await store.getAll(_entityType, expectedUserId: userId);
      if (!_isActiveUser(userId)) return [];

      // One-time migration of this account's previous SharedPreferences cart.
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
          await saveLocalCart(migrated, userId: userId);
          if (_isActiveUser(userId)) {
            await prefs.remove('${_legacyKey}_${userId}');
          }
          rows = await store.getAll(_entityType, expectedUserId: userId);
        }
      }
      if (!_isActiveUser(userId)) return [];
      return rows
          .map((row) => CartItem.fromJson(row.payload))
          .toList(growable: false);
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveLocalCart(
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
          mutationEntityType: 'cart_sync',
          mutationEntityId: userId!,
          mutationPayload: {
            'items': items.map((item) => {
              'product_id': item.productId,
              'qty': item.quantity,
              ...item.toJson(),
            }).toList(),
          },
          mutationType: 'cart_snapshot_upsert',
          expectedUserId: userId,
        );
        unawaited(LocalOutboxProcessor.instance.processPending());
      } else {
        await _store.replaceSnapshot(entityType: _entityType, records: records, expectedUserId: userId);
      }
    } catch (_) {
      // Durable writes must report local persistence failures to the caller.
      if (queueSync) rethrow;
      // A stale account must never be allowed to write into another account.
    }
  }

  static Future<void> addToLocalCart(
    CartItem item, {
    String? userId,
  }) async {
    final items = await getLocalCart(userId: userId);
    final index = items.indexWhere((entry) => entry.productId == item.productId);
    if (index >= 0) {
      items[index] = items[index].copyWith(
        quantity: items[index].quantity + item.quantity,
      );
    } else {
      items.add(item);
    }
    await saveLocalCart(items, userId: userId);
  }

  static Future<void> removeFromLocalCart(
    String productId, {
    String? userId,
  }) async {
    final items = await getLocalCart(userId: userId);
    items.removeWhere(
      (item) => item.productId == productId || item.id == productId,
    );
    await saveLocalCart(items, userId: userId);
  }

  static Future<void> updateLocalCartQuantity(
    String productId,
    int quantity, {
    String? userId,
  }) async {
    final items = await getLocalCart(userId: userId);
    final index = items.indexWhere(
      (item) => item.productId == productId || item.id == productId,
    );
    if (index < 0) return;
    if (quantity <= 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].copyWith(quantity: quantity);
    }
    await saveLocalCart(items, userId: userId);
  }

  static Future<bool> isInLocalCart(
    String productId, {
    String? userId,
  }) async {
    final items = await getLocalCart(userId: userId);
    return items.any((item) => item.productId == productId);
  }

  static Future<void> clearLocalCart({String? userId}) async {
    if (!_isActiveUser(userId)) return;
    await _store.replaceSnapshot(
      entityType: _entityType,
      records: const {},
      expectedUserId: userId,
    );
  }

  static Future<List<CartItem>> mergeWithServerCart(
    List<CartItem> serverItems, {
    String? userId,
  }) async {
    final localItems = await getLocalCart(userId: userId);
    final merged = <String, CartItem>{
      for (final item in serverItems) item.productId: item,
    };
    for (final item in localItems) {
      merged.putIfAbsent(item.productId, () => item);
    }
    return merged.values.toList(growable: false);
  }
}
