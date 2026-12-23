import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/services/database/database_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Account-scoped SQLite repository for the authenticated product catalogue.
class ProductRepository {
  static final LocalEntityStore _store = LocalEntityStore();
  static const String _entityType = 'product';

  /// Syncs a paginated server response without deleting products from other
  /// pages already stored for this account.
  Future<void> syncProducts(
    List<Product> products, {
    String? expectedUserId,
  }) async {
    if (kIsWeb || products.isEmpty) return;
    try {
      final records = <String, Map<String, dynamic>>{};
      for (final product in products) {
        if (product.id.isNotEmpty) records[product.id] = product.toJson();
      }
      if (records.isNotEmpty) {
        await _store.upsertRecords(
          entityType: _entityType,
          records: records,
          expectedUserId: expectedUserId,
        );
      }
    } catch (e) {
      AppLogger.warning('Skipping product local sync: $e');
    }
  }

  Future<void> syncCategoryNames(
    String entityType,
    List<String> names, {
    String? expectedUserId,
  }) async {
    if (kIsWeb || names.isEmpty) return;
    final records = <String, Map<String, dynamic>>{
      for (final name in names)
        if (name.trim().isNotEmpty)
          name.trim().toUpperCase(): {'name': name.trim()},
    };
    if (records.isNotEmpty) {
      await _store.replaceSnapshot(
        entityType: entityType,
        records: records,
        expectedUserId: expectedUserId,
      );
    }
  }

  Future<List<String>> getCachedCategoryNames(
    String entityType, {
    String? expectedUserId,
  }) async {
    if (kIsWeb) return [];
    try {
      final rows = await _store.getAll(entityType, expectedUserId: expectedUserId);
      return rows
          .map((row) => row.payload['name']?.toString() ?? row.entityId)
          .where((name) => name.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return [];
    }
  }

  /// Watch the current account's local catalogue.
  Future<Stream<List<Product>>> watchProducts() async {
    if (kIsWeb) return Stream.value(const <Product>[]);
    return _store.watch(_entityType).map(
      (rows) => rows
          .map((row) => Product.fromJson(row.payload))
          .toList(growable: false),
    );
  }

  /// Read the local catalogue. LocalEntityStore requires a live authenticated
  /// Supabase session and returns no cross-account records.
  Future<List<Product>> getCachedProducts() async {
    if (kIsWeb) return [];
    try {
      final rows = await _store.getAll(_entityType);
      if (rows.isNotEmpty) {
        return rows
            .map((row) => Product.fromJson(row.payload))
            .toList(growable: false);
      }

      // The previous repository used a separate, non-account-scoped public
      // catalogue database. Products are public catalogue data, so import
      // those rows into this authenticated account's new SQLite namespace.
      final legacyProducts = await DatabaseService.instance.getOfflineProducts();
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (legacyProducts.isNotEmpty && userId != null) {
        await syncProducts(legacyProducts, expectedUserId: userId);
      }
      return legacyProducts;
    } catch (_) {
      return [];
    }
  }
}
