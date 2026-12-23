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

  static bool _isPreloading = false;
  static final Set<String> _preloadedKeys = {};

  static bool get _hasAuthenticatedSession =>
      Supabase.instance.client.auth.currentSession != null;

  /// Start background preloading of essential data
  /// This should be called during app initialization
  static Future<void> startBackgroundPreloading() async {
    // Public catalogue data is still private app content in Muday: do not
    // hydrate or reuse it unless Supabase has an authenticated session.
    if (Supabase.instance.client.auth.currentSession == null) return;
    if (_isPreloading) {
      log('Data preloading already in progress');
      return;
    }

    _isPreloading = true;

    try {
      log('Starting background data preloading...');

      // Run concurrently, but always release the guard so a later sign-in
      // (including after logout/account switching) can preload again.
      await Future.wait([
        _preloadCategories(),
        _preloadFeaturedProducts(),
        _preloadTopProducts(),
        _preloadTopSellers(),
      ]);

      log('Background data preloading completed');
    } catch (e) {
      log('Error starting background preloading: $e');
    } finally {
      _isPreloading = false;
    }
  }

  /// Preload primary categories with seller counts
  static Future<void> _preloadCategories() async {
    try {
      if (_preloadedKeys.contains(_categoriesCacheKey)) return;

      log('Preloading categories...');
      final categories = await SellerService.getCategoriesWithSellerCounts();

      if (!_hasAuthenticatedSession) return;
      await CacheService.set(
        _categoriesCacheKey,
        categories,
        options: CacheOptions(
          expiration: Duration(hours: 2),
        ), // Longer cache for categories
      );

      _preloadedKeys.add(_categoriesCacheKey);
      log('Categories preloaded successfully');
    } catch (e) {
      log('Failed to preload categories: $e');
    }
  }

  /// Preload featured products for banners
  static Future<void> _preloadFeaturedProducts() async {
    try {
      if (_preloadedKeys.contains(_featuredProductsCacheKey)) return;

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

      if (!_hasAuthenticatedSession) return;
      await CacheService.set(
        _featuredProductsCacheKey,
        products,
        options: CacheOptions(expiration: Duration(hours: 1)),
      );

      _preloadedKeys.add(_featuredProductsCacheKey);
      log('Featured products preloaded successfully');
    } catch (e) {
      log('Failed to preload featured products: $e');
    }
  }

  /// Preload top/latest products for home screen
  static Future<void> _preloadTopProducts() async {
    try {
      if (_preloadedKeys.contains(_topProductsCacheKey)) return;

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

      if (!_hasAuthenticatedSession) return;
      await CacheService.set(
        _topProductsCacheKey,
        products,
        options: CacheOptions(
          expiration: Duration(minutes: 30),
        ), // Shorter cache for products
      );

      _preloadedKeys.add(_topProductsCacheKey);
      log('Top products preloaded successfully');
    } catch (e) {
      log('Failed to preload top products: $e');
    }
  }

  /// Preload top sellers for home screen
  static Future<void> _preloadTopSellers() async {
    try {
      if (_preloadedKeys.contains(_topSellersCacheKey)) return;

      log('Preloading top sellers...');
      final sellers = await SellerService.getTopSellers(limit: 6);

      if (!_hasAuthenticatedSession) return;
      await CacheService.set(
        _topSellersCacheKey,
        sellers,
        options: CacheOptions(expiration: Duration(hours: 1)),
      );

      _preloadedKeys.add(_topSellersCacheKey);
      log('Top sellers preloaded successfully');
    } catch (e) {
      log('Failed to preload top sellers: $e');
    }
  }

  /// Get preloaded categories from cache
  static Future<List<CatalogItem>?> getPreloadedCategories() async {
    if (!_hasAuthenticatedSession) return null;
    return CacheService.get<List<CatalogItem>>(
      _categoriesCacheKey,
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => CatalogItem.fromJson(item))
                  .toList(),
    );
  }

  /// Get preloaded featured products from cache
  static Future<List<Product>?> getPreloadedFeaturedProducts() async {
    if (!_hasAuthenticatedSession) return null;
    return CacheService.get<List<Product>>(
      _featuredProductsCacheKey,
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => Product.fromJson(item))
                  .toList(),
    );
  }

  /// Get preloaded top products from cache
  static Future<List<Product>?> getPreloadedTopProducts() async {
    if (!_hasAuthenticatedSession) return null;
    return CacheService.get<List<Product>>(
      _topProductsCacheKey,
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => Product.fromJson(item))
                  .toList(),
    );
  }

  /// Get preloaded top sellers from cache
  static Future<List<SellerItem>?> getPreloadedTopSellers() async {
    if (!_hasAuthenticatedSession) return null;
    return CacheService.get<List<SellerItem>>(
      _topSellersCacheKey,
      fromJson:
          (json) =>
              (json as List<dynamic>)
                  .map((item) => SellerItem.fromJson(item))
                  .toList(),
    );
  }

  /// Check if specific data type is preloaded
  static bool isPreloaded(String key) {
    return _preloadedKeys.contains(key);
  }

  /// Clear all preloaded data
  static Future<void> clearPreloadedData() async {
    _isPreloading = false;
    _preloadedKeys.clear();
    await Future.wait([
      CacheService.remove(_categoriesCacheKey),
      CacheService.remove(_featuredProductsCacheKey),
      CacheService.remove(_topProductsCacheKey),
      CacheService.remove(_topSellersCacheKey),
      CacheService.remove(_allSellersCacheKey),
    ]);
  }

  /// Clear only the top sellers cache (used when sellers are added/removed)
  static Future<void> clearTopSellersCache() async {
    _preloadedKeys.remove(_topSellersCacheKey);
    await CacheService.remove(_topSellersCacheKey);
  }

  /// Clear all sellers cache (used when any seller is added/removed)
  static Future<void> clearAllSellersCache() async {
    _preloadedKeys.remove(_allSellersCacheKey);
    await CacheService.remove(_allSellersCacheKey);
  }

  /// Get preloading status for debugging
  static Map<String, dynamic> getPreloadingStatus() {
    return {
      'isPreloading': _isPreloading,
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
