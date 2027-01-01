import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/data/models/fetch_parameters.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/utils/trending_algorithm.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/products/data/repositories/product_repository.dart';
import 'package:zemen/shared/constants/catalog_taxonomy.dart';

final logger = AppLogger.getModuleLogger('ProductService');

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService(client: Supabase.instance.client);
});

/// Unified ProductService for managing product-related operations using Supabase
class ProductService {
  final SupabaseClient _client;
  final ProductRepository _repository = ProductRepository();

  String? get _currentUserId {
    try {
      final session = _client.auth.currentSession;
      final user = _client.auth.currentUser;
      if (session == null || user == null || session.user.id != user.id) {
        return null;
      }
      return user.id;
    } catch (_) {
      return null;
    }
  }

  bool get _hasAuthenticatedSession => _currentUserId != null;

  String _requireAuthenticatedUserId() {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('Sign in is required to access Muday.');
    }
    return userId;
  }

  ProductService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  /// Reactive account-scoped catalogue stream. Remote reconciliation writes
  /// through ProductRepository, so subscribers observe committed SQLite state.
  Future<Stream<List<Product>>> watchCachedProducts() {
    return _repository.watchProducts();
  }

  /// Returns locally cached products for instant first paint. Filtering and
  /// pagination are applied locally so an offline request never accidentally
  /// returns the entire catalogue for a filtered or paginated screen.
  Future<List<Product>> getCachedProducts({
    ProductFilter? filter,
    String? exactBrand,
    String? exactCategory,
    String? exactSection,
    int page = 1,
    int limit = 20,
  }) async {
    final requestUserId = _currentUserId;
    if (requestUserId == null) return [];
    try {
      final products = await _repository.getCachedProducts(
        expectedUserId: requestUserId,
      );
      if (_currentUserId != requestUserId) return [];
      return filterAndPageCachedProducts(
        products,
        filter: filter,
        exactBrand: exactBrand,
        exactCategory: exactCategory,
        exactSection: exactSection,
        page: page,
        limit: limit,
      );
    } catch (_) {
      return [];
    }
  }

  static List<Product> filterAndPageCachedProducts(
    List<Product> products, {
    ProductFilter? filter,
    String? exactBrand,
    String? exactCategory,
    String? exactSection,
    required int page,
    required int limit,
  }) {
    var result = products.where((product) {
      if (exactBrand != null && exactBrand.isNotEmpty &&
          product.brand.toLowerCase() != exactBrand.toLowerCase()) return false;
      if (exactCategory != null && exactCategory.isNotEmpty &&
          product.category.toLowerCase() != exactCategory.toLowerCase()) return false;
      if (exactSection != null && exactSection.isNotEmpty &&
          product.section.toLowerCase() != exactSection.toLowerCase()) return false;
      if (filter == null) return true;
      if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
        final query = filter.searchQuery!.trim().toLowerCase();
        final searchable = [
          product.name, product.description, product.brand,
          product.category, product.section, ...product.tags,
        ].join(' ').toLowerCase();
        if (!searchable.contains(query)) return false;
      }
      if (filter.categoryIds?.isNotEmpty == true &&
          !filter.categoryIds!.any((value) =>
              product.category.toLowerCase() == value.toLowerCase() ||
              product.section.toLowerCase() == value.toLowerCase())) return false;
      if (filter.brandIds?.isNotEmpty == true &&
          !filter.brandIds!.any((value) => product.brand.toLowerCase() == value.toLowerCase())) return false;
      if (filter.tags?.isNotEmpty == true &&
          !filter.tags!.any((value) => product.tags.any((tag) => tag.toLowerCase() == value.toLowerCase()))) return false;
      if (filter.sellerId != null && filter.sellerId!.isNotEmpty &&
          product.sellerId != filter.sellerId) return false;
      if (filter.priceRange != null &&
          (product.price < filter.priceRange!.start || product.price > filter.priceRange!.end)) return false;
      if (filter.minRating != null && product.rating < filter.minRating!) return false;
      if (filter.inStockOnly == true && product.countInStock <= 0) return false;
      if (filter.onSaleOnly == true && !product.isOnSale && (product.discount ?? 0) <= 0) return false;
      if (filter.status != null && filter.status!.isNotEmpty &&
          product.status.toLowerCase() != filter.status!.toLowerCase()) return false;
      if (filter.status?.toLowerCase() == 'approved' &&
          product.listingState.toLowerCase() != 'active') return false;
      return true;
    }).toList();

    switch (filter?.sortBy) {
      case 'price_asc':
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_desc':
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'popular':
        result.sort((a, b) => b.trendingScore.compareTo(a.trendingScore));
        break;
      case 'newest':
      default:
        result.sort((a, b) =>
            (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
    }
    final safePage = page < 1 ? 1 : page;
    final safeLimit = limit < 1 ? 20 : limit;
    final start = (safePage - 1) * safeLimit;
    if (start >= result.length) return const [];
    return result.skip(start).take(safeLimit).toList(growable: false);
  }

  /// Fetches the approved catalogue for the authenticated user, excluding products that have
  /// not passed seller/admin moderation. The query remains paginated so large
  /// catalogues do not silently stop at the first page.
  Future<List<Product>> getApprovedProducts({int pageSize = 100}) async {
    final requestUserId = _requireAuthenticatedUserId();
    final approved = <Product>[];
    var page = 1;
    var totalPages = 1;

    do {
      final result = await fetchProducts(
        filter: ProductFilter(status: 'approved'),
        page: page,
        limit: pageSize,
      );
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed during catalogue pagination.');
      }
      final pageProducts = result['products'] as List<Product>;
      approved.addAll(
        pageProducts.where((product) =>
            product.status.toLowerCase() == 'approved' &&
            product.listingState.toLowerCase() == 'active'),
      );
      totalPages = (result['pages'] as num?)?.toInt() ?? page;
      page++;
    } while (page <= totalPages && page <= 50);

    if (_currentUserId != requestUserId) {
      throw StateError('The authenticated account changed during catalogue pagination.');
    }
    return approved;
  }

  /// Fetch products for the currently authenticated account.
  Future<List<Product>> getProducts({int page = 1, int limit = 20}) async {
    final requestUserId = _requireAuthenticatedUserId();
    try {
      final from = (page - 1) * limit;
      final to = from + limit - 1;

      final response = await _client
          .from('products')
          .select('*')
          .eq('status', 'approved')
          .eq('listing_state', 'active')
          .range(from, to)
          .order('created_at', ascending: false);

      if (_currentUserId != requestUserId) return [];
      final List<dynamic> data = response;
      final products = data
          .map((json) => Product.fromJson(json))
          .where((product) =>
              product.status.toLowerCase() == 'approved' &&
              product.listingState.toLowerCase() == 'active')
          .toList(growable: false);

      // Commit only public, active catalogue items to SQLite before exposing them.
      await _repository.syncProducts(products, expectedUserId: requestUserId);
      if (_currentUserId != requestUserId) return [];
      return products;
    } catch (e) {
      logger.e('Exception in getProducts: $e, falling back to offline cache');
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading products.');
      }
      try {
        final cached = await _repository.getCachedProducts(expectedUserId: requestUserId);
        if (_currentUserId != requestUserId) {
          throw StateError('The authenticated account changed while loading cached products.');
        }
        final pageItems = filterAndPageCachedProducts(
          cached,
          filter: ProductFilter(status: 'approved'),
          page: page,
          limit: limit,
        );
        return pageItems;
      } catch (dbError) {
        logger.e('Offline cache failed: $dbError');
      }
      throw Exception('Failed to load products: $e');
    }
  }

  /// Fetch products with filtering, pagination, and caching
  Future<Map<String, dynamic>> fetchProducts({
    ProductFilter? filter,
    String? exactBrand,
    String? exactCategory,
    String? exactSection,
    int page = 1,
    int limit = 20,
    bool useCache = true,
  }) async {
    final requestUserId = _requireAuthenticatedUserId();
    try {
      dynamic query = _client.from('products').select('*');

      // Apply filters
      if (filter != null) {
        if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
          query = query.ilike('name', '%${filter.searchQuery}%');
        }
        if (exactBrand != null && exactBrand.isNotEmpty) {
          query = query.ilike('brand', exactBrand);
        }
        if (exactCategory != null && exactCategory.isNotEmpty) {
          query = query.ilike('category', exactCategory);
        }
        if (exactSection != null && exactSection.isNotEmpty) {
          query = query.ilike('section', exactSection);
        }
        if (filter.categoryIds != null && filter.categoryIds!.isNotEmpty) {
          query = query.in_('category', filter.categoryIds!);
        }
        if (filter.brandIds != null && filter.brandIds!.isNotEmpty) {
          query = query.in_('brand', filter.brandIds!);
        }
        if (filter.sellerId != null && filter.sellerId!.isNotEmpty) {
          query = query.eq('seller_id', filter.sellerId!);
        }
        if (filter.onSaleOnly == true) {
          query = query.eq('is_on_sale', true);
        }
        if (filter.status != null && filter.status!.isNotEmpty) {
          query = query.eq('status', filter.status!);
          if (filter.status!.toLowerCase() == 'approved') {
            query = query.eq('listing_state', 'active');
          }
        }
        if (filter.minPrice != null) {
          query = query.gte('price', filter.minPrice!);
        }
        if (filter.maxPrice != null) {
          query = query.lte('price', filter.maxPrice!);
        }
      }

      // Pagination
      final from = (page - 1) * limit;
      final to = from + limit - 1;

      final response = await query
          .range(from, to)
          .order('created_at', ascending: false)
          .count(CountOption.exact);

      if (_currentUserId != requestUserId) {
        return {'products': <Product>[], 'page': page, 'pages': 0, 'total': 0};
      }
      final List<dynamic> data = response.data;
      final products = data.map((json) => Product.fromJson(json)).toList();

      // Get total count from response
      int total = response.count ?? products.length;

      // Sync with local repository
      {
        await _repository.syncProducts(products, expectedUserId: requestUserId);
      }

      return {
        'products': products,
        'page': page,
        'pages': (total / limit).ceil(),
        'total': total,
      };
    } catch (e) {
      logger.e(
        'Error fetching products from Supabase: $e, falling back to cache',
      );
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading products.');
      }
      final cached = await _repository.getCachedProducts(expectedUserId: requestUserId);
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading cached products.');
      }
      final filtered = filterAndPageCachedProducts(
        cached,
        filter: filter,
        exactBrand: exactBrand,
        exactCategory: exactCategory,
        exactSection: exactSection,
        page: page,
        limit: limit,
      );
      final total = filterAndPageCachedProducts(
        cached,
        filter: filter,
        exactBrand: exactBrand,
        exactCategory: exactCategory,
        exactSection: exactSection,
        page: 1,
        limit: 1 << 30,
      ).length;
      // An empty page is a valid local result when the cached filtered
      // catalogue has fewer pages than requested.
      return {
        'products': filtered,
        'page': page,
        'pages': total == 0 ? 0 : (total / (limit < 1 ? 20 : limit)).ceil(),
        'total': total,
      };
    }
  }

  // Missing methods for compatibility
  Future<List<String>> getMainCategories({bool useCache = true}) async {
    final requestUserId = _requireAuthenticatedUserId();
    if (useCache) {
      try {
        final cached = await _repository.getCachedCategoryNames(
          'catalog_category',
          expectedUserId: requestUserId,
        );
        if (_currentUserId != requestUserId) return [];
        if (cached.isNotEmpty) {
          unawaited(_refreshMainCategoriesSnapshot(requestUserId));
          return cached;
        }
      } catch (_) {
        // Continue to the remote source on a cold/unavailable local cache.
      }
    }
    try {
      final response = await _client
          .from('product_categories')
          .select('category')
          .eq('is_active', true)
          .order('display_order');
      if (_currentUserId != requestUserId) return [];
      final List<dynamic> data = response;
      final brands = data
          .map((item) => (item['category'] as String?)?.trim().toUpperCase())
          .where((brand) => brand != null && brand.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList();
      if (brands.isEmpty) {
        try {
          final cached = await _repository.getCachedCategoryNames(
            'catalog_category',
            expectedUserId: requestUserId,
          );
          if (_currentUserId != requestUserId) return [];
          if (cached.isNotEmpty) return cached;
        } catch (_) {
          // Static taxonomy remains available when SQLite is unavailable.
        }
        return CatalogTaxonomy.primaryCategories;
      }
      if (!brands.contains('OTHERS')) brands.add('OTHERS');
      {
        await _repository.syncCategoryNames(
          'catalog_category',
          brands,
          expectedUserId: requestUserId,
        );
      }
      if (_currentUserId != requestUserId) return [];
      return brands;
    } catch (e) {
      logger.e('Error fetching main categories, using local catalogue: $e');
      if (_currentUserId != requestUserId) return [];
      try {
        final cached = await _repository.getCachedCategoryNames(
          'catalog_category',
          expectedUserId: requestUserId,
        );
        if (_currentUserId != requestUserId) return [];
        if (cached.isNotEmpty) return cached;
      } catch (_) {
        // Fall back to the bundled taxonomy if local storage is unavailable.
      }
      if (_currentUserId != requestUserId) return [];
      return CatalogTaxonomy.primaryCategories;
    }
  }

  Future<List<String>> getSubCategories({
    String? brand,
    String? category,
    bool useCache = true,
  }) async {
    final requestUserId = _requireAuthenticatedUserId();
    final normalizedBrand =
        brand == null ? null : CatalogTaxonomy.normalizePrimary(brand);
    final cacheType = normalizedBrand == null
        ? null
        : 'catalog_subcategory_$normalizedBrand';
    if (useCache && cacheType != null) {
      try {
        final cached = await _repository.getCachedCategoryNames(
          cacheType,
          expectedUserId: requestUserId,
        );
        if (_currentUserId != requestUserId) return [];
        if (cached.isNotEmpty) {
          unawaited(_refreshSubCategoriesSnapshot(
            requestUserId,
            normalizedBrand!,
            cacheType,
          ));
          return cached;
        }
      } catch (_) {
        // Continue to remote lookup on a cold cache.
      }
    }
    try {
      final response = await _client
          .from('product_categories')
          .select('subcategory')
          .eq('category', normalizedBrand ?? '')
          .eq('is_active', true)
          .order('display_order');
      if (_currentUserId != requestUserId) return [];
      final categories = (response as List)
          .map((item) => item['subcategory'] as String)
          .toList();
      if (categories.isNotEmpty) {
        if (cacheType != null) {
          await _repository.syncCategoryNames(
            cacheType,
            categories,
            expectedUserId: requestUserId,
          );
        }
        if (_currentUserId != requestUserId) return [];
        return categories;
      }
    } catch (e) {
      logger.w('Using local category fallback: $e');
    }
    if (_currentUserId != requestUserId) return [];
    if (cacheType != null) {
      try {
        final cached = await _repository.getCachedCategoryNames(
          cacheType,
          expectedUserId: requestUserId,
        );
        if (_currentUserId != requestUserId) return [];
        if (cached.isNotEmpty) return cached;
      } catch (_) {
        // Fall through to the bundled taxonomy if SQLite is unavailable.
      }
    }
    if (normalizedBrand != null) {
      if (_currentUserId != requestUserId) return [];
      return CatalogTaxonomy.subcategoriesFor(normalizedBrand);
    }
    if (_currentUserId != requestUserId) return [];
    return [category ?? 'GENERAL'];
  }

  Future<void> _refreshMainCategoriesSnapshot(String ownerId) async {
    try {
      final response = await _client
          .from('product_categories')
          .select('category')
          .eq('is_active', true)
          .order('display_order');
      if (_currentUserId != ownerId) return;
      final categories = (response as List)
          .map((item) => (item['category'] as String?)?.trim().toUpperCase())
          .whereType<String>()
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      if (categories.isEmpty) return;
      if (!categories.contains('OTHERS')) categories.add('OTHERS');
      await _repository.syncCategoryNames(
        'catalog_category',
        categories,
        expectedUserId: ownerId,
      );
    } catch (error) {
      logger.w('Background category refresh failed: $error');
    }
  }

  Future<void> _refreshSubCategoriesSnapshot(
    String ownerId,
    String brand,
    String cacheType,
  ) async {
    try {
      final response = await _client
          .from('product_categories')
          .select('subcategory')
          .eq('category', brand)
          .eq('is_active', true)
          .order('display_order');
      if (_currentUserId != ownerId) return;
      final categories = (response as List)
          .map((item) => (item['subcategory'] as String?)?.trim())
          .whereType<String>()
          .where((name) => name.isNotEmpty)
          .toList();
      if (categories.isNotEmpty) {
        await _repository.syncCategoryNames(
          cacheType,
          categories,
          expectedUserId: ownerId,
        );
      }
    } catch (error) {
      logger.w('Background subcategory refresh failed: $error');
    }
  }

  Future<void> clearCache() async {
    // SQLite cache cleanup
  }

  Future<List<String>> getCategories() async {
    return await getMainCategories();
  }

  Future<List<String>> getSearchSuggestions(String query) async {
    final requestUserId = _requireAuthenticatedUserId();
    try {
      final response = await _client
          .from('products')
          .select('name')
          .ilike('name', '%$query%')
          .eq('status', 'approved')
          .limit(5);
      if (_currentUserId != requestUserId) return [];
      final List<dynamic> data = response;
      return data.map((item) => item['name'] as String).toList();
    } catch (_) {
      if (_currentUserId != requestUserId) return [];
      final cached = await getCachedProducts(
        filter: ProductFilter(searchQuery: query, status: 'approved'),
        page: 1,
        limit: 5,
      );
      return cached.map((product) => product.name).toList(growable: false);
    }
  }

  Future<Map<String, List<String>>> getBrandCategoryMap({
    bool useCache = true,
  }) async {
    final requestUserId = _requireAuthenticatedUserId();
    try {
      final response = await _client.from('products').select('brand, category');
      if (_currentUserId != requestUserId) return {};
      final List<dynamic> data = response;
      Map<String, List<String>> map = {};
      for (var item in data) {
        final brand = item['brand'] as String;
        final category = item['category'] as String;
        if (!map.containsKey(category)) map[category] = [];
        if (!map[category]!.contains(brand)) map[category]!.add(brand);
      }
      return map;
    } catch (e) {
      logger.e('Error fetching brand category map, using cached catalogue: $e');
      if (_currentUserId != requestUserId) return {};
      try {
        final cached = await _repository.getCachedProducts(expectedUserId: requestUserId);
        if (_currentUserId != requestUserId) return {};
        final map = <String, List<String>>{};
        for (final product in cached) {
          final category = product.category.trim();
          final brand = product.brand.trim();
          if (category.isEmpty || brand.isEmpty) continue;
          map.putIfAbsent(category, () => <String>[]);
          if (!map[category]!.contains(brand)) map[category]!.add(brand);
        }
        if (map.isNotEmpty) return map;
      } catch (_) {
        // Fall through to the bundled taxonomy when no catalogue was cached.
      }
      return Map<String, List<String>>.from(CatalogTaxonomy.subcategories);
    }
  }

  Future<Map<String, dynamic>> searchProductsAdvanced(
    ProductFilter filter,
  ) async {
    // This service powers buyer-facing search, not seller moderation views.
    return await fetchProducts(
      filter: filter.copyWith(status: 'approved'),
    );
  }

  /// Fetch products with parameters object (preferred method)
  Future<Map<String, dynamic>> fetchProductsWithParams(
    FetchParameters params,
  ) async {
    return fetchProducts(
      filter: params.filter,
      page: params.page,
      limit: params.limit,
    );
  }

  /// Returns a cached product immediately when available, then reconciles
  /// it in the background. A cold cache still uses the authenticated server.
  Future<Product> fetchProductById(String id, {bool useCache = true}) async {
    final requestUserId = _requireAuthenticatedUserId();
    if (useCache) {
      final cached = await _repository.getCachedProductById(
        id,
        expectedUserId: requestUserId,
      );
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading the product.');
      }
      if (cached != null &&
          cached.status.toLowerCase() == 'approved' &&
          cached.listingState.toLowerCase() == 'active') {
        unawaited(_refreshCachedProductById(id, requestUserId));
        return cached;
      }
    }
    return _fetchProductByIdRemote(id, requestUserId);
  }

  Future<void> _refreshCachedProductById(String id, String ownerId) async {
    try {
      await _fetchProductByIdRemote(id, ownerId);
    } catch (error) {
      logger.w('Keeping cached product after background refresh failed: $error');
    }
  }

  Future<Product> _fetchProductByIdRemote(String id, String requestUserId) async {
    try {
      final response =
          await _client
              .from('products')
              .select('*')
              .eq('id', id)
              .eq('status', 'approved')
              .eq('listing_state', 'active')
              .single();
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading the product.');
      }
      Map<String, dynamic> productJson = Map<String, dynamic>.from(response);
      final sellerId = response['seller_id'] as String?;
      if (sellerId != null && sellerId.isNotEmpty) {
        try {
          final profiles = await _client
              .from('public_profiles').select('*').eq('id', sellerId).maybeSingle();
          final sellerProfiles = await _client
              .from('seller_profiles').select('*').eq('id', sellerId).maybeSingle();
          if (profiles != null && profiles['role'] == 'seller') {
            productJson = {...productJson, 'seller': profiles};
          }
          if (sellerProfiles != null) {
            productJson = {...productJson, 'sellerProfile': sellerProfiles};
          }
        } catch (sellerFetchError) {
          logger.w('Failed to fetch seller profile for product $id: $sellerFetchError');
        }
      }
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading the product.');
      }
      final product = Product.fromJson(productJson);
      if (product.status.toLowerCase() != 'approved' ||
          product.listingState.toLowerCase() != 'active') {
        throw StateError('This listing is no longer available.');
      }
      await _repository.syncProducts([product], expectedUserId: requestUserId);
      return product;
    } catch (e) {
      logger.e('Error fetching product from Supabase: $e');
      if (_currentUserId != requestUserId) {
        throw StateError('The authenticated account changed while loading the product.');
      }
      final cached = await _repository.getCachedProductById(
        id,
        expectedUserId: requestUserId,
      );
      if (_currentUserId == requestUserId &&
          cached != null &&
          cached.status.toLowerCase() == 'approved' &&
          cached.listingState.toLowerCase() == 'active') return cached;
      rethrow;
    }
  }

  /// Fetch products on sale
  Future<List<Product>> fetchOnSaleProducts({int limit = 10}) async {
    try {
      final result = await fetchProducts(
        filter: ProductFilter(onSaleOnly: true, status: 'approved'),
        limit: limit,
      );
      return (result['products'] as List<Product>);
    } catch (e) {
      logger.w('fetchOnSaleProducts failed, returning empty list: $e');
      return [];
    }
  }

  /// Fetch trending products using e-commerce momentum & Bayesian ranking (strictly 6 items)
  Future<List<Product>> fetchTrendingProducts({
    int limit = TrendingAlgorithm.defaultLimit,
    String? category,
  }) async {
    final requestUserId = _requireAuthenticatedUserId();
    try {
      final candidates = await getProducts(page: 1, limit: 30);
      if (_currentUserId != requestUserId) return [];
      return TrendingAlgorithm.rankTrending(
        candidates,
        limit: limit,
        category: category,
      );
    } catch (e) {
      if (_currentUserId != requestUserId) return [];
      logger.w('fetchTrendingProducts failed, falling back to cache: $e');
      try {
        final cached = await getCachedProducts(filter: ProductFilter(status: 'approved'));
        if (_currentUserId != requestUserId) return [];
        return TrendingAlgorithm.rankTrending(
          cached,
          limit: limit,
          category: category,
        );
      } catch (_) {
        return [];
      }
    }
  }

  /// Fetch products by category
  Future<List<Product>> fetchProductsByCategory(
    String categoryId, {
    int page = 1,
    int limit = 20,
  }) async {
    final result = await fetchProducts(
      filter: ProductFilter(categoryIds: [categoryId], status: 'approved'),
      page: page,
      limit: limit,
    );
    return (result['products'] as List<Product>);
  }

  Future<Map<String, dynamic>> getProductOptions() async {
    final requestUserId = _requireAuthenticatedUserId();
    final categories = await getCategories();
    if (_currentUserId != requestUserId) {
      throw StateError('The authenticated account changed while loading product options.');
    }
    final brands = await getBrandCategoryMap();
    if (_currentUserId != requestUserId) {
      throw StateError('The authenticated account changed while loading product options.');
    }

    // Default options for fields we don't have distinct tables for yet
    return {
      'categories': categories,
      'brands': brands.values.expand((e) => e).toSet().toList(),
      'sizes': [
        'XXS',
        'XS',
        'S',
        'M',
        'L',
        'XL',
        'XXL',
        'XXXL',
        'Free Size',
        '28',
        '30',
        '32',
        '34',
        '36',
        '38',
        '40',
        '42',
        '44',
      ],
      'colors': [
        'Black',
        'White',
        'Red',
        'Blue',
        'Green',
        'Yellow',
        'Orange',
        'Purple',
        'Pink',
        'Brown',
        'Gray',
        'Navy',
        'Beige',
        'Maroon',
        'Gold',
        'Silver',
      ],
      'materials': [
        'Cotton',
        'Polyester',
        'Denim',
        'Leather',
        'Silk',
        'Wool',
        'Linen',
        'Spandex',
        'Nylon',
        'Canvas',
      ],
      'styles': [
        'Casual',
        'Formal',
        'Business',
        'Sporty',
        'Trendy',
        'Classic',
        'Vintage',
        'Minimalist',
        'Urban',
      ],
      'sections': [
        'Tops',
        'Bottoms',
        'Dresses',
        'Outerwear',
        'Underwear',
        'Sleepwear',
        'Activewear',
        'Swimwear',
      ],
      'occasions': [
        'Everyday',
        'Work',
        'Party',
        'Wedding',
        'Date Night',
        'Vacation',
        'Sports',
        'Gym',
        'Travel',
      ],
      'tags': [
        'New Arrival',
        'Bestseller',
        'Sale',
        'Limited Edition',
        'Eco-friendly',
        'Handmade',
        'Premium',
        'Local',
      ],
    };
  }

  void dispose() {
    // No-op for compatibility
  }
}
