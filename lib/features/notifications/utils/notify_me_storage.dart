import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';

class NotifyMeItem {
  final String id;
  final String productId;
  final String? size;
  final String? name;
  final String? image;
  final double? price;
  final DateTime requestedAt;

  NotifyMeItem({
    required this.id,
    required this.productId,
    this.size,
    this.name,
    this.image,
    this.price,
    required this.requestedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'size': size,
      'name': name,
      'image': image,
      'price': price,
      'requestedAt': requestedAt.toIso8601String(),
    };
  }

  factory NotifyMeItem.fromJson(Map<String, dynamic> json) {
    return NotifyMeItem(
      id: json['id'] as String,
      productId: json['productId'] as String,
      size: json['size'] as String?,
      name: json['name'] as String?,
      image: json['image'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      requestedAt: DateTime.parse(json['requestedAt'] as String),
    );
  }
}

/// Account-scoped SQLite persistence for restock notification requests.
class NotifyMeStorage {
  static const String _entityType = 'notify_me_item';
  static final LocalEntityStore _store = LocalEntityStore();

  static bool _isActiveUser(String userId) {
    final auth = Supabase.instance.client.auth;
    return userId.isNotEmpty &&
        auth.currentSession != null &&
        auth.currentUser?.id == userId;
  }

  static Future<List<NotifyMeItem>> getLocalNotifyMeList({
    required String userId,
  }) async {
    if (!_isActiveUser(userId)) return const [];
    try {
      final rows = await _store.getAll(
        _entityType,
        expectedUserId: userId,
      );
      if (!_isActiveUser(userId)) return const [];
      final items = rows
          .map((row) => NotifyMeItem.fromJson(row.payload))
          .toList()
        ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
      return items;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveLocalNotifyMeList(
    List<NotifyMeItem> items, {
    required String userId,
    bool enqueueSync = false,
  }) async {
    if (!_isActiveUser(userId)) {
      throw StateError('The active account changed before saving restock alerts.');
    }
    final records = <String, Map<String, dynamic>>{
      for (final item in items)
        if (item.id.isNotEmpty) item.id: item.toJson(),
    };
    if (enqueueSync) {
      await _store.replaceSnapshotAndEnqueueMutation(
        entityType: _entityType,
        records: records,
        mutationEntityType: 'notify_me_sync',
        mutationEntityId: userId,
        mutationPayload: {
          'items': items.map((item) => item.toJson()).toList(),
        },
        mutationType: 'notify_me_snapshot_upsert',
        mutationId: 'notify-me-' + userId + '-' +
            DateTime.now().microsecondsSinceEpoch.toString(),
        expectedUserId: userId,
      );
    } else {
      await _store.replaceSnapshot(
        entityType: _entityType,
        records: records,
        expectedUserId: userId,
      );
    }
  }

  static Future<void> addToLocalNotifyMeList(
    NotifyMeItem item, {
    required String userId,
  }) async {
    final currentItems = await getLocalNotifyMeList(userId: userId);
    if (!_isActiveUser(userId)) {
      throw StateError('The active account changed before saving restock alerts.');
    }
    final index = currentItems.indexWhere(
      (existing) => existing.productId == item.productId && existing.size == item.size,
    );
    if (index == -1) {
      currentItems.add(item);
    } else {
      currentItems[index] = item;
    }
    await saveLocalNotifyMeList(
      currentItems,
      userId: userId,
      enqueueSync: true,
    );
  }

  static Future<void> removeFromLocalNotifyMeList(
    String productId, {
    String? size,
    required String userId,
  }) async {
    final currentItems = await getLocalNotifyMeList(userId: userId);
    if (!_isActiveUser(userId)) return;
    currentItems.removeWhere(
      (item) => item.productId == productId && item.size == size,
    );
    await saveLocalNotifyMeList(
      currentItems,
      userId: userId,
      enqueueSync: true,
    );
  }

  static Future<bool> isInLocalNotifyMeList(
    String productId, {
    String? size,
    required String userId,
  }) async {
    final items = await getLocalNotifyMeList(userId: userId);
    return items.any((item) => item.productId == productId && item.size == size);
  }

  static Future<void> clearLocalNotifyMeList({
    required String userId,
  }) async {
    if (!_isActiveUser(userId)) return;
    await _store.replaceSnapshot(
      entityType: _entityType,
      records: const {},
      expectedUserId: userId,
    );
  }

  static Future<bool> hasPendingSync({required String userId}) async {
    if (!_isActiveUser(userId)) return false;
    final pending = await _store.getById(
      'notify_me_sync',
      userId,
      expectedUserId: userId,
    );
    return pending != null && pending.syncState != 'synced';
  }

  static Future<List<NotifyMeItem>> mergeWithServerNotifyMeList(
    List<NotifyMeItem> serverItems, {
    required String userId,
  }) async {
    final localItems = await getLocalNotifyMeList(userId: userId);
    // The local snapshot is authoritative until its durable server write is
    // acknowledged; never merge an old remote list back over a pending removal.
    if (await hasPendingSync(userId: userId)) return localItems;
    final mergedItems = <NotifyMeItem>[];
    final seen = <String>{};
    for (final item in [...serverItems, ...localItems]) {
      final key = '${item.productId}:${item.size ?? ''}';
      if (seen.add(key)) mergedItems.add(item);
    }
    return mergedItems;
  }
}
