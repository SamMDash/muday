import 'dart:developer';
import 'package:zemen/core/services/cache/cache_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/shared/services/seller_service.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';

/// Service responsible for preloading essential data in the background
/// to improve app startup performance and user experience
class DataPreloader {
  static const String _categoriesCacheKey = 'preloaded_categories';
  static const String _featuredProductsCacheKey = 'preloaded_featured_products';
  static const String _topProductsCacheKey = 'preloaded_top_products';
  static const String _topSellersCacheKey = 'preloaded_top_sellers';
  static const String _allSellersCacheKey = 'preloaded_all_sellers';

  static final Set<String> _preloadingUsers = {};
  static final Set<String> _preloadedKeys = {};
  static int _cacheGeneration = 0;

  static String? get _currentUserId {
    final auth = Supabase.instance.client.auth;
    final userId = auth.currentUser?.id;
    if (userId == null || userId.isEmpty || auth.currentSession == null) {
      return null;
    }
    return userId;
  }

  static bool _isCurrentUser(String userId) => _currentUserId == userId;

  static bool _canCache(String userId, int generation) =>
      _isCurrentUser(userId) && generation == _cacheGeneration;

  static String _accountCacheKey(String baseKey, String userId) =>
      '${baseKey}_$userId';

  /// Start background preloading of essential data
  /// This should be called during app initialization
  static Future<void> startBackgroundPreloading() async {
    final userId = _currentUserId;
    if (userId == null) return;
    if (!_preloadingUsers.add(userId)) {
      log('Data preloading already in progress for authenticated account');
      return;
    }

    try {
      log('Starting background data preloading for authenticated account');
      do {
        final generation = _cacheGeneration;
        await Future.wait([
          _preloadCategories(userId, generation),
          _preloadFeaturedProducts(userId, generation),
          _preloadTopProducts(userId, generation),
          _preloadTopSellers(userId, generation),
        ]);
        // If logout/cache purge raced an in-flight request and the same user
        // has since signed back in, rerun under the new cache generation.
        if (generation == _cacheGeneration || !_isCurrentUser(userId)) break;
      } while (true);
      log('Background data preloading completed');
    } catch (e) {
      log('Error starting background preloading: $e');
    } finally {
      _preloadingUsers.remove(userId);
    }
  }

  /// Preload primary categories with seller counts
  static Future<void> _preloadCategories(String userId, int generation) async {
    final cacheKey = _accountCacheKey(_categoriesCacheKey, userId);
    try {
      if (!_canCache(userId, generation) || _preloadedKeys.contains(cacheKey)) return;

      log('Preloading categories...');
      final categories = await SellerService.getCategoriesWithSellerCounts();

      if (!_canCache(userId, generation)) return;
      await CacheService.set(
        cacheKey,
        categories,
        options: CacheOptions(
          expiration: Duration(hours: 2),
        ), // Longer cache for categories
      );

      if (!_canCache(userId, generation)) {
        await CacheService.remove(cacheKey);
        return;
      }
      _preloadedKeys.add(cacheKey);
      log('Categories preloaded successfully');
    } catch (e) {
      log('Failed to preload categories: $e');
    }
  }

  /// Preload featured products for banners
  static Future<void> _preloadFeaturedProducts(String userId, int generation) async {
    final cacheKey = _accountCacheKey(_featuredProductsCacheKey, userId);
    try {
      if (!_canCache(userId, generation) || _preloadedKeys.contains(cacheKey)) return;

      log('Preloading featured products...');
      final productService = ProductService();

      // Fetch featured products (limit to 5 for preloading)
      final result = await productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        limit: 5,
      );

      final products =
          (result['products'] as List<dynamic>?)
              ?.map((item) {
                if (item is Product) return item;
                return Product.fromJson(Map<String, dynamic>.from(item as Map));
              })
              .toList() ??
          [];

      if (!_canCache(userId, generation)) return;
      await CacheService.set(
        cacheKey,
        products,
        options: CacheOptions(expiration: Duration(hours: 1)),
      );

      if (!_canCache(userId, generation)) {
        await CacheService.remove(cacheKey);
        return;
      }
      _preloadedKeys.add(cacheKey);
      log('Featured products preloaded successfully');
    } catch (e) {
      log('Failed to preload featured products: $e');
    }
  }

  /// Preload top/latest products for home screen
  static Future<void> _preloadTopProducts(String userId, int generation) async {
    final cacheKey = _accountCacheKey(_topProductsCacheKey, userId);
    try {
      if (!_canCache(userId, generation) || _preloadedKeys.contains(cacheKey)) return;

      log('Preloading top products...');
      final productService = ProductService();

      // Fetch latest products (limit to 20 for preloading)
      final result = await productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        limit: 20,
      );

      final products =
          (result['products'] as List<dynamic>?)
              ?.map((item) {
                if (item is Product) return item;
                return Product.fromJson(Map<String, dynamic>.from(item as Map));
              })
              .toList() ??
          [];

      if (!_canCache(userId, generation)) return;
      await CacheService.set(
        cacheKey,
        products,
        options: CacheOptions(
          expiration: Duration(minutes: 30),
        ), // Shorter cache for products
      );

      if (!_canCache(userId, generation)) {
        await CacheService.remove(cacheKey);
        return;
      }
      _preloadedKeys.add(cacheKey);
      log('Top products preloaded successfully');
    } catch (e) {
      log('Failed to preload top products: $e');
    }
  }

  /// Preload top sellers for home screen
  static Future<void> _preloadTopSellers(String userId, int generation) async {
    final cacheKey = _accountCacheKey(_topSellersCacheKey, userId);
    try {
      if (!_canCache(userId, generation) || _preloadedKeys.contains(cacheKey)) return;

      log('Preloading top sellers...');
      final sellers = await SellerService.getTopSellers(limit: 6);

      if (!_canCache(userId, generation)) return;
      await CacheService.set(
        cacheKey,
        sellers,
        options: CacheOptions(expiration: Duration(hours: 1)),
      );

      if (!_canCache(userId, generation)) {
        await CacheService.remove(cacheKey);
        return;
      }
      _preloadedKeys.add(cacheKey);
      log('Top sellers preloaded successfully');
    } catch (e) {
      log('Failed to preload top sellers: $e');
    }
  }

  /// Get preloaded categories from cache
  static Future<List<CatalogItem>?> getPreloadedCategories() async {
    final userId = _currentUserId;
    if (userId == null) return null;
    final cached = await CacheService.get<List<CatalogItem>>(
      _accountCacheKey(_categoriesCacheKey, userId),
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => CatalogItem.fromJson(item))
                  .toList(),
    );
    return _isCurrentUser(userId) ? cached : null;
  }

  /// Get preloaded featured products from cache
  static Future<List<Product>?> getPreloadedFeaturedProducts() async {
    final userId = _currentUserId;
    if (userId == null) return null;
    final cached = await CacheService.get<List<Product>>(
      _accountCacheKey(_featuredProductsCacheKey, userId),
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => Product.fromJson(item))
                  .toList(),
    );
    return _isCurrentUser(userId) ? cached : null;
  }

  /// Get preloaded top products from cache
  static Future<List<Product>?> getPreloadedTopProducts() async {
    final userId = _currentUserId;
    if (userId == null) return null;
    final cached = await CacheService.get<List<Product>>(
      _accountCacheKey(_topProductsCacheKey, userId),
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => Product.fromJson(item))
                  .toList(),
    );
    return _isCurrentUser(userId) ? cached : null;
  }

  /// Get preloaded top sellers from cache
  static Future<List<SellerItem>?> getPreloadedTopSellers() async {
    final userId = _currentUserId;
    if (userId == null) return null;
    final cached = await CacheService.get<List<SellerItem>>(
      _accountCacheKey(_topSellersCacheKey, userId),
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => SellerItem.fromJson(item))
                  .toList(),
    );
    return _isCurrentUser(userId) ? cached : null;
  }

  /// Check if specific data type is preloaded
  static bool isPreloaded(String key) {
    final userId = _currentUserId;
    return userId != null &&
        _preloadedKeys.contains(_accountCacheKey(key, userId));
  }

  /// Clear all preloaded data
  static Future<void> clearPreloadedData() async {
    _cacheGeneration++;
    _preloadedKeys.clear();
    // Includes account-scoped keys and any legacy unscoped preloaded keys.
    await CacheService.clearWithPrefix('preloaded_');
  }

  /// Clear only the top sellers cache (used when sellers are added/removed)
  static Future<void> clearTopSellersCache() async {
    final userId = _currentUserId;
    if (userId == null) return;
    final key = _accountCacheKey(_topSellersCacheKey, userId);
    _preloadedKeys.remove(key);
    await CacheService.remove(key);
  }

  /// Clear all sellers cache (used when any seller is added/removed)
  static Future<void> clearAllSellersCache() async {
    final userId = _currentUserId;
    if (userId == null) return;
    final key = _accountCacheKey(_allSellersCacheKey, userId);
    _preloadedKeys.remove(key);
    await CacheService.remove(key);
  }

  /// Get preloading status for debugging
  static Map<String, dynamic> getPreloadingStatus() {
    return {
      'isPreloading': _preloadingUsers.isNotEmpty,
      'preloadedKeys': _preloadedKeys.toList(),
      'cacheKeys': [
        _categoriesCacheKey,
        _featuredProductsCacheKey,
        _topProductsCacheKey,
        _topSellersCacheKey,
      ],
    };
  }
}
