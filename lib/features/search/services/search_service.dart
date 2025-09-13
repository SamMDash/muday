import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../products/data/models/product.dart';
import '../../products/services/product_service.dart';
import '../models/search_filters.dart';
import '../../../shared/services/logger_service.dart';

/// Professional search service implementing industry-standard search patterns
class SearchService {
  final ProductService _productService;

  SearchService(this._productService);

  /// Search products with comprehensive filtering and sorting
  Future<SearchResult> searchProducts({
    String query = '',
    SearchFilters? filters,
    SortOption sortBy = SortOption.relevance,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      LoggerService.logInfo('SearchService: Searching products with query: "$query"');
      
      // Build search parameters
      final searchParams = <String, dynamic>{
        'search': query,
        'page': page,
        'limit': limit,
        'sort': _getSortParameter(sortBy),
      };

      // Add filter parameters
      if (filters != null) {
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

      // Use the existing product service with enhanced parameters
      final result = await _productService.searchProductsAdvanced(searchParams);
      
      final products = (result['products'] as List<dynamic>?)
          ?.map((item) => Product.fromJson(item))
          .toList() ?? [];

      final totalCount = result['total'] as int? ?? products.length;
      final hasMore = page * limit < totalCount;

      return SearchResult(
        products: products,
        totalCount: totalCount,
        hasMore: hasMore,
        currentPage: page,
        query: query,
        filters: filters ?? SearchFilters(),
      );
    } catch (e, stack) {
      LoggerService.logError('SearchService: Search failed', error: e, stackTrace: stack);
      throw Exception('Search failed: ${e.toString()}');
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
          .where((suggestion) => 
              suggestion.toLowerCase().contains(query.toLowerCase()))
          .take(10)
          .toList();
    } catch (e) {
      LoggerService.logError('SearchService: Failed to get suggestions', error: e);
      return [];
    }
  }

  /// Get available filter options
  Future<FilterOptions> getFilterOptions() async {
    try {
      // Get all products to extract filter options
      final result = await _productService.fetchProducts(limit: 1000);
      final products = (result['products'] as List<dynamic>?)
          ?.map((item) => Product.fromJson(item))
          .toList() ?? [];

      // Extract unique values for filters
      final categories = products.map((p) => p.category).toSet().toList();
      final brands = products.map((p) => p.brand).toSet().toList();
      final colors = products.expand((p) => p.colors).toSet().toList();
      final sizes = products.expand((p) => p.sizes).toSet().toList();
      final tags = products.expand((p) => p.tags).toSet().toList();

      // Calculate price range
      final prices = products.map((p) => p.price).toList();
      final minPrice = prices.isNotEmpty ? prices.reduce((a, b) => a < b ? a : b) : 0.0;
      final maxPrice = prices.isNotEmpty ? prices.reduce((a, b) => a > b ? a : b) : 1000.0;

      return FilterOptions(
        categories: categories,
        brands: brands,
        colors: colors,
        sizes: sizes,
        tags: tags,
        minPrice: minPrice,
        maxPrice: maxPrice,
      );
    } catch (e) {
      LoggerService.logError('SearchService: Failed to get filter options', error: e);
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
    // TODO: Implement with local storage
    return ['Traditional Dresses', 'Ethiopian Coffee', 'Handwoven Scarves'];
  }

  Future<List<String>> _getPopularSearches() async {
    // TODO: Implement with analytics or server endpoint
    return [
      'Dresses', 'Traditional', 'Ethiopian', 'Handmade', 'Cotton',
      'Embroidered', 'Jewelry', 'Accessories', 'Shoes', 'Bags'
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