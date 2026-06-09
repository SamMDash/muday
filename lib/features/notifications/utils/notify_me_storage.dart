import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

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

class NotifyMeStorage {
  static const String _notifyMeKey = 'local_notify_me_items';

  static Future<List<NotifyMeItem>> getLocalNotifyMeList() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notifyMeJson = prefs.getString(_notifyMeKey);
      if (notifyMeJson == null) return [];
      final List<dynamic> data = json.decode(notifyMeJson);
      return data.map((json) => NotifyMeItem.fromJson(Map<String, dynamic>.from(json))).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> saveLocalNotifyMeList(List<NotifyMeItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_notifyMeKey, json.encode(items.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  static Future<void> addToLocalNotifyMeList(NotifyMeItem item) async {
    final currentItems = await getLocalNotifyMeList();
    final index = currentItems.indexWhere(
      (existing) => existing.productId == item.productId && existing.size == item.size,
    );
    if (index == -1) {
      currentItems.add(item);
      await saveLocalNotifyMeList(currentItems);
    }
  }

  static Future<void> removeFromLocalNotifyMeList(String productId, [String? size]) async {
    final currentItems = await getLocalNotifyMeList();
    currentItems.removeWhere((item) => item.productId == productId && item.size == size);
    await saveLocalNotifyMeList(currentItems);
  }

  static Future<bool> isInLocalNotifyMeList(String productId, [String? size]) async {
    final items = await getLocalNotifyMeList();
    return items.any((item) => item.productId == productId && item.size == size);
  }

  static Future<void> clearLocalNotifyMeList() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_notifyMeKey);
    } catch (_) {}
  }

  static Future<List<NotifyMeItem>> mergeWithServerNotifyMeList(List<NotifyMeItem> serverItems) async {
    final localItems = await getLocalNotifyMeList();
    final mergedItems = <NotifyMeItem>[];
    final serverProductSizePairs = serverItems.map((item) => '${item.productId}-${item.size ?? ''}').toSet();

    mergedItems.addAll(serverItems);
    for (final localItem in localItems) {
      if (!serverProductSizePairs.contains('${localItem.productId}-${localItem.size ?? ''}')) {
        mergedItems.add(localItem);
      }
    }

    return mergedItems;
  }
}

