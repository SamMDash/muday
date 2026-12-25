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

  /// Reads one product from the active account's local catalogue.
  Future<Product?> getCachedProductById(
    String productId, {
    String? expectedUserId,
  }) async {
    if (kIsWeb || productId.trim().isEmpty) return null;
    final auth = Supabase.instance.client.auth;
    final userId = auth.currentUser?.id;
    if (userId == null ||
        auth.currentSession == null ||
        (expectedUserId != null && expectedUserId != userId)) {
      return null;
    }
    try {
      final row = await _store.getById(
        _entityType,
        productId,
        expectedUserId: userId,
      );
      if (Supabase.instance.client.auth.currentUser?.id != userId ||
          Supabase.instance.client.auth.currentSession == null ||
          row == null) {
        return null;
      }
      return Product.fromJson(row.payload);
    } catch (_) {
      return null;
    }
  }

  /// Read the local catalogue. LocalEntityStore requires a live authenticated
  /// Supabase session and returns no cross-account records.
  Future<List<Product>> getCachedProducts({String? expectedUserId}) async {
    if (kIsWeb) return [];
    final auth = Supabase.instance.client.auth;
    final userId = auth.currentUser?.id;
    if (userId == null ||
        auth.currentSession == null ||
        (expectedUserId != null && expectedUserId != userId)) {
      return [];
    }

    try {
      final rows = await _store.getAll(
        _entityType,
        expectedUserId: userId,
      );
      if (Supabase.instance.client.auth.currentUser?.id != userId ||
          Supabase.instance.client.auth.currentSession == null) {
        return [];
      }
      if (rows.isNotEmpty) {
        return rows
            .map((row) => Product.fromJson(row.payload))
            .toList(growable: false);
      }

      // Import legacy catalogue rows only into the currently authenticated
      // account's namespace. Recheck after every asynchronous boundary.
      final legacyProducts =
          await DatabaseService.instance.getOfflineProducts();
      if (Supabase.instance.client.auth.currentUser?.id != userId ||
          Supabase.instance.client.auth.currentSession == null) {
        return [];
      }
      if (legacyProducts.isNotEmpty) {
        await syncProducts(legacyProducts, expectedUserId: userId);
      }
      if (Supabase.instance.client.auth.currentUser?.id != userId ||
          Supabase.instance.client.auth.currentSession == null) {
        return [];
      }
      return legacyProducts;
    } catch (_) {
      return [];
    }
  }
}
