import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../products/data/models/product.dart';
import '../../products/services/product_service.dart';
import '../../products/utils/product_filter.dart';
import '../models/search_filters.dart';
import '../../../shared/services/logger_service.dart';

/// Search parameters object to reduce function argument complexity
class SearchParams {
  final String query;
  final SearchFilters? filters;
  final SortOption sortBy;
  final int page;
  final int limit;

  const SearchParams({
    this.query = '',
    this.filters,
    this.sortBy = SortOption.relevance,
    this.page = 1,
    this.limit = 20,
  });
}

/// Professional search service implementing industry-standard search patterns
class SearchService {
  final ProductService _productService;
  static const String _legacyRecentSearchesKey = 'recent_searches';
  static const String _recentSearchesKeyPrefix = 'recent_searches_';
  static const int _maxRecentSearches = 10;

  SearchService(this._productService);

  String? get _activeUserId {
    final auth = Supabase.instance.client.auth;
    if (auth.currentSession == null) return null;
    return auth.currentUser?.id;
  }

  String _recentSearchesKey(String userId) =>
      '$_recentSearchesKeyPrefix$userId';

  /// Search products with comprehensive filtering and sorting
  Future<SearchResult> searchProducts(SearchParams params) async {
    try {
      LoggerService.logInfo(
        'SearchService: Searching products with query: "${params.query}"',
      );

      // Save search query to recent searches if not empty
      if (params.query.trim().isNotEmpty) {
        await _saveRecentSearch(params.query.trim());
      }

      // Build search parameters
      final searchParams = <String, dynamic>{
        'search': params.query,
        'page': params.page,
        'limit': params.limit,
        'sort': _getSortParameter(params.sortBy),
      };

      // Add filter parameters
      if (params.filters != null) {
        _addFiltersToParams(searchParams, params.filters!);
      }

      // Use the existing product service with enhanced parameters
      final productFilter = ProductFilter(
        searchQuery: params.query,
        categoryIds: params.filters?.categories,
        brandIds: params.filters?.brands,
        minRating: params.filters?.minRating,
        onSaleOnly: params.filters?.onSaleOnly,
        // ... add other mappings as needed
      );

      final result = await _productService.searchProductsAdvanced(
        productFilter,
      );

      final products =
          (result['products'] as List<dynamic>?)
              ?.map((item) {
                if (item is Product) return item;
                return Product.fromJson(Map<String, dynamic>.from(item as Map));
              })
              .toList() ??
          [];

      final totalCount = result['total'] as int? ?? products.length;
      final hasMore = params.page * params.limit < totalCount;

      return SearchResult(
        products: products,
        totalCount: totalCount,
        hasMore: hasMore,
        currentPage: params.page,
        query: params.query,
        filters: params.filters ?? SearchFilters(),
      );
    } catch (e, stack) {
      LoggerService.logError(
        'SearchService: Search failed',
        error: e,
        stackTrace: stack,
      );
      throw Exception('Search failed: ${e.toString()}');
    }
  }

  /// Add filters to search parameters (extracted to reduce complexity)
  void _addFiltersToParams(
    Map<String, dynamic> searchParams,
    SearchFilters filters,
  ) {
    if (filters.categories.isNotEmpty) {
      searchParams['category'] = filters.categories.join(',');
    }
    if (filters.brands.isNotEmpty) {
      searchParams['brand'] = filters.brands.join(',');
    }
    if (filters.minPrice != null) {
      searchParams['minPrice'] = filters.minPrice;
    }
    if (filters.maxPrice != null) {
      searchParams['maxPrice'] = filters.maxPrice;
    }
    if (filters.minRating != null) {
      searchParams['minRating'] = filters.minRating;
    }
    if (filters.inStockOnly) {
      searchParams['inStock'] = 'true';
    }
    if (filters.colors.isNotEmpty) {
      searchParams['colors'] = filters.colors.join(',');
    }
    if (filters.sizes.isNotEmpty) {
      searchParams['sizes'] = filters.sizes.join(',');
    }
    if (filters.tags.isNotEmpty) {
      searchParams['tags'] = filters.tags.join(',');
    }
  }

  /// Save a search query to recent searches
  Future<void> _saveRecentSearch(String query) async {
    try {
      final userId = _activeUserId;
      if (userId == null) return;
      final prefs = await SharedPreferences.getInstance();
      // The previous global history had no owner and cannot be safely
      // attributed during upgrade. Remove it rather than exposing it to the
      // first account that opens search.
      await prefs.remove(_legacyRecentSearchesKey);
      final key = _recentSearchesKey(userId);
      final recentSearches = prefs.getStringList(key) ?? [];

      // Remove if already exists to avoid duplicates
      recentSearches.remove(query);

      // Add to the beginning
      recentSearches.insert(0, query);

      // Keep only the most recent searches
      if (recentSearches.length > _maxRecentSearches) {
        recentSearches.removeRange(_maxRecentSearches, recentSearches.length);
      }

      if (_activeUserId == userId) {
        await prefs.setStringList(key, recentSearches);
      }
    } catch (e) {
      LoggerService.logError(
        'SearchService: Failed to save recent search',
        error: e,
      );
    }
  }

  /// Clear recent search history
  Future<void> clearRecentSearches() async {
    try {
      final userId = _activeUserId;
      if (userId == null) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey(userId));
    } catch (e) {
      LoggerService.logError(
        'SearchService: Failed to clear recent searches',
        error: e,
      );
    }
  }

  /// Get search suggestions based on query
  Future<List<String>> getSearchSuggestions(String query) async {
    if (query.length < 2) return [];

    try {
      // Get recent searches from cache (could be implemented with local storage)
      final recentSearches = await _getRecentSearches();

      // Get popular searches
      final popularSearches = await _getPopularSearches();

      // Combine and filter suggestions
      final allSuggestions = <String>{...recentSearches, ...popularSearches};

      return allSuggestions
          .where(
            (suggestion) =>
                suggestion.toLowerCase().contains(query.toLowerCase()),
          )
          .take(10)
          .toList();
    } catch (e) {
      LoggerService.logError(
        'SearchService: Failed to get suggestions',
        error: e,
      );
      return [];
    }
  }

  /// Get available filter options
  Future<FilterOptions> getFilterOptions() async {
    try {
      // Get all products to extract filter options
      final result = await _productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        limit: 1000,
      );
      final products =
          (result['products'] as List<dynamic>?)
              ?.map((item) {
                if (item is Product) return item;
                return Product.fromJson(Map<String, dynamic>.from(item as Map));
              })
              .toList() ??
          [];

      // Extract unique values for filters
      final categories = products.map((p) => p.category).toSet().toList();
      final brands = products.map((p) => p.brand).toSet().toList();
      final colors = <String>[];
      final sizes = <String>[];
      final tags = products.expand((p) => p.tags).toSet().toList();

      // Calculate price range
      final prices = products.map((p) => p.price).toList();
      final minPrice =
          prices.isNotEmpty ? prices.reduce((a, b) => a < b ? a : b) : 0.0;
      final maxPrice =
          prices.isNotEmpty ? prices.reduce((a, b) => a > b ? a : b) : 1000.0;

      return FilterOptions(
        categories: categories,
        brands: brands,
        colors: colors.cast<String>(),
        sizes: sizes.cast<String>(),
        tags: tags,
        minPrice: minPrice,
        maxPrice: maxPrice,
      );
    } catch (e) {
      LoggerService.logError(
        'SearchService: Failed to get filter options',
        error: e,
      );
      return FilterOptions(
        categories: [],
        brands: [],
        colors: [],
        sizes: [],
        tags: [],
        minPrice: 0.0,
        maxPrice: 1000.0,
      );
    }
  }

  String _getSortParameter(SortOption sortBy) {
    switch (sortBy) {
      case SortOption.relevance:
        return 'relevance';
      case SortOption.priceLowToHigh:
        return 'price_asc';
      case SortOption.priceHighToLow:
        return 'price_desc';
      case SortOption.newest:
        return 'newest';
      case SortOption.rating:
        return 'rating';
      case SortOption.popularity:
        return 'popularity';
      case SortOption.nameAZ:
        return 'name_asc';
      case SortOption.nameZA:
        return 'name_desc';
    }
  }

  Future<List<String>> _getRecentSearches() async {
    try {
      final userId = _activeUserId;
      if (userId == null) return [];
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyRecentSearchesKey);
      return prefs.getStringList(_recentSearchesKey(userId)) ?? [];
    } catch (e) {
      LoggerService.logError(
        'SearchService: Failed to get recent searches',
        error: e,
      );
      return [];
    }
  }

  Future<List<String>> _getPopularSearches() async {
    // Popular searches - could be enhanced with server-side analytics
    return [
      'Dresses',
      'Traditional',
      'Ethiopian',
      'Handmade',
      'Cotton',
      'Embroidered',
      'Jewelry',
      'Accessories',
      'Shoes',
      'Bags',
    ];
  }
}

/// Search result model
class SearchResult {
  final List<Product> products;
  final int totalCount;
  final bool hasMore;
  final int currentPage;
  final String query;
  final SearchFilters filters;

  SearchResult({
    required this.products,
    required this.totalCount,
    required this.hasMore,
    required this.currentPage,
    required this.query,
    required this.filters,
  });
}

/// Filter options available for search
class FilterOptions {
  final List<String> categories;
  final List<String> brands;
  final List<String> colors;
  final List<String> sizes;
  final List<String> tags;
  final double minPrice;
  final double maxPrice;

  FilterOptions({
    required this.categories,
    required this.brands,
    required this.colors,
    required this.sizes,
    required this.tags,
    required this.minPrice,
    required this.maxPrice,
  });
}

/// Sort options for search results
enum SortOption {
  relevance,
  priceLowToHigh,
  priceHighToLow,
  newest,
  rating,
  popularity,
  nameAZ,
  nameZA,
}

/// Providers for search service
final searchServiceProvider = Provider<SearchService>((ref) {
  final productService = ProductService();
  return SearchService(productService);
});
