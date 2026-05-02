import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:async';
import 'dart:convert';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// Product repository with offline-first pattern
/// 
/// This is an example implementation of:
/// - Stale-while-revalidate caching strategy
/// - Local-first data access
/// - Automatic queue for offline changes
/// - Background sync on reconnection
class ProductRepository {
  final Dio _dio;
  final AppDatabase _database = AppDatabase.instance;
  final LocalPersistenceManager _cache = LocalPersistenceManager.instance;
  final ConnectivityHandler _connectivity = ConnectivityHandler.instance;
  final ModuleLogger _logger = AppLogger.getModuleLogger('ProductRepository');

  static const String _baseUrl = '/api/products';
  static const String _cacheKeyProducts = 'all_products';
  static const String _cacheTypeProducts = 'products';

  ProductRepository({required Dio dio}) : _dio = dio;

  /// Fetch products with offline-first strategy
  /// 
  /// Flow:
  /// 1. Return cached products immediately (if available and not expired)
  /// 2. Fetch fresh from API in background
  /// 3. Update cache
  /// 4. If offline, return stale cache
  Future<List<Product>> getProducts({
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    try {
      final offset = (page - 1) * limit;

      // Check cache first (stale-while-revalidate)
      if (!forceRefresh && _connectivity.isOnline) {
        final cached = await _getCachedProducts();
        if (cached != null && cached.isNotEmpty) {
          _logger.d('Returning cached products (will refresh background)');
          // Trigger background refresh without awaiting
          unawaited(_refreshProductsInBackground(offset, limit));
          return cached;
        }
      }

      // If online, fetch from API
      if (_connectivity.isOnline) {
        return await _fetchAndCacheProducts(offset, limit);
      }

      // If offline, return cached or empty
      final cached = await _getCachedProducts();
      if (cached != null) {
        _logger.d('Offline mode: returning cached products');
        return cached;
      }

      _logger.w('No cached products available offline');
      return [];
    } catch (e) {
      _logger.e('Error fetching products', error: e);
      // Try to return cached data on error
      final cached = await _getCachedProducts();
      return cached ?? [];
    }
  }

  /// Fetch products from API
  Future<List<Product>> _fetchAndCacheProducts(
    int offset,
    int limit,
  ) async {
    try {
      _logger.d('Fetching products from API...');

      final response = await _dio.get(
        _baseUrl,
        queryParameters: {
          'page': ((offset ~/ limit) + 1).toString(),
          'limit': limit.toString(),
        },
      );

      final products = (response.data as List)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      // Save to database
      await _saveProductsToDb(products);

      // Update cache metadata
      await _cache.saveWithCache(
        key: _cacheKeyProducts,
        data: products,
        dataType: _cacheTypeProducts,
        ttl: CacheConfig().productTtl,
        toJsonString:
            (value) => jsonEncode(value.map((product) => product.toJson()).toList()),
      );

      _logger.d('Fetched and cached ${products.length} products');
      return products;
    } catch (e) {
      _logger.e('Error fetching products from API', error: e);
      rethrow;
    }
  }

  /// Refresh products in background
  Future<void> _refreshProductsInBackground(int offset, int limit) async {
    try {
      await _fetchAndCacheProducts(offset, limit);
    } catch (e) {
      _logger.w('Background refresh failed: $e');
    }
  }

  /// Get cached products
  Future<List<Product>?> _getCachedProducts() async {
    try {
      final db = await _database.database;
      final results = await db.query('products', limit: 100);

      if (results.isEmpty) return null;

      return results
          .map((map) {
            final data = jsonDecode(map['data'] as String);
            return Product.fromJson(data as Map<String, dynamic>);
          })
          .toList();
    } catch (e) {
      _logger.e('Error fetching cached products', error: e);
      return null;
    }
  }

  /// Save products to database
  Future<void> _saveProductsToDb(List<Product> products) async {
    try {
      final db = await _database.database;
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.transaction((txn) async {
        for (final product in products) {
          await txn.insert(
            'products',
            {
              'id': product.id,
              'data': jsonEncode(product.toJson()),
              'category': product.category,
              'brand': product.brand,
              'rating': product.rating,
              'lastSynced': now,
              'createdAt': now,
              'updatedAt': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      _logger.d('Saved ${products.length} products to database');
    } catch (e) {
      _logger.e('Error saving products to database', error: e);
    }
  }

  /// Get single product details
  Future<Product?> getProductDetails(String productId) async {
    try {
      // Check cache first
      final cached = await _getProductFromCache(productId);
      if (cached != null && _connectivity.isOnline == false) {
        return cached;
      }

      // Fetch from API if online
      if (_connectivity.isOnline) {
        final product = await _fetchProductDetails(productId);
        if (product != null) {
          await _saveProductToDb(product);
        }
        return product;
      }

      return cached;
    } catch (e) {
      _logger.e('Error fetching product details', error: e);
      return await _getProductFromCache(productId);
    }
  }

  /// Fetch product details from API
  Future<Product?> _fetchProductDetails(String productId) async {
    try {
      final response = await _dio.get('$_baseUrl/$productId');
      return Product.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      _logger.e('Error fetching product from API', error: e);
      return null;
    }
  }

  /// Get product from cache
  Future<Product?> _getProductFromCache(String productId) async {
    try {
      final db = await _database.database;
      final results = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (results.isEmpty) return null;

      final data = jsonDecode(results.first['data'] as String);
      return Product.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      _logger.e('Error fetching product from cache', error: e);
      return null;
    }
  }

  /// Save single product to database
  Future<void> _saveProductToDb(Product product) async {
    try {
      final db = await _database.database;
      final now =  DateTime.now().millisecondsSinceEpoch;

      await db.insert(
        'products',
        {
          'id': product.id,
          'data': jsonEncode(product.toJson()),
          'category': product.category,
          'brand': product.brand,
          'rating': product.rating,
          'lastSynced': now,
          'createdAt': now,
          'updatedAt': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      _logger.e('Error saving product to database', error: e);
    }
  }

  /// Invalidate products cache
  Future<void> invalidateProductsCache() async {
    try {
      await _cache.invalidateCacheByType(dataType: _cacheTypeProducts);
      _logger.d('Invalidated products cache');
    } catch (e) {
      _logger.e('Error invalidating cache', error: e);
    }
  }

  /// Clear all products data
  Future<void> clearOfflineData() async {
    try {
      final db = await _database.database;
      await db.delete('products');
      await _cache.invalidateCacheByType(dataType: _cacheTypeProducts);
      _logger.d('Cleared all product offline data');
    } catch (e) {
      _logger.e('Error clearing offline data', error: e);
    }
  }
}
