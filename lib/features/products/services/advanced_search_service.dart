import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('AdvancedSearch');

/// Professional Advanced Search Service
/// Provides intelligent search with fuzzy matching, semantic search, and AI-like features
class AdvancedSearchService {
  final ProductService _productService;
  static const int _maxSearchResults = 100;
  static const double _minRelevanceScore = 0.1;

  // Search history and analytics
  final List<SearchQuery> _searchHistory = [];
  final Map<String, int> _searchFrequency = {};
  final Map<String, List<String>> _searchSuggestions = {};

  AdvancedSearchService({
    ProductService? productService,
  }) : _productService = productService ?? ProductService();

  /// Perform intelligent search with multiple algorithms
  Future<SearchResult> search(String query, {
    SearchOptions? options,
    List<Product>? productPool,
  }) async {
    try {
      final searchOptions = options ?? SearchOptions();
      final startTime = DateTime.now();
      
      // Get products to search from
      final products = productPool ?? await _getAllProducts();
      
      if (query.trim().isEmpty) {
        return SearchResult(
          query: query,
          products: products.take(searchOptions.maxResults).toList(),
          totalResults: products.length,
          searchTime: DateTime.now().difference(startTime),
          suggestions: _getPopularSearches(),
        );
      }

      // Record search query
      _recordSearchQuery(query);

      // Apply different search algorithms
      final results = <ScoredProduct>[];
      
      // 1. Exact match search
      results.addAll(_exactMatchSearch(query, products));
      
      // 2. Fuzzy text search
      results.addAll(_fuzzyTextSearch(query, products));
      
      // 3. Semantic search (category and attribute matching)
      results.addAll(_semanticSearch(query, products));
      
      // 4. AI-like contextual search
      results.addAll(_contextualSearch(query, products));

      // Combine and rank results
      final rankedResults = _combineAndRankResults(results, query);
      
      // Apply filters if provided
      final filteredResults = searchOptions.filters != null
          ? _applyFilters(rankedResults, searchOptions.filters!)
          : rankedResults;

      // Sort results
      final sortedResults = _sortResults(filteredResults, searchOptions.sortBy);
      
      // Limit results
      final limitedResults = sortedResults.take(searchOptions.maxResults).toList();

      final searchTime = DateTime.now().difference(startTime);
      
      return SearchResult(
        query: query,
        products: limitedResults,
        totalResults: sortedResults.length,
        searchTime: searchTime,
        suggestions: _generateSearchSuggestions(query, products),
        corrections: _generateSpellCorrections(query),
        categories: _extractRelevantCategories(sortedResults),
        brands: _extractRelevantBrands(sortedResults),
      );
      
    } catch (e) {
      logger.e('Error performing search: $e');
      return SearchResult(
        query: query,
        products: [],
        totalResults: 0,
        searchTime: Duration.zero,
        error: 'Search failed: $e',
      );
    }
  }

  /// Get intelligent search suggestions
  Future<List<String>> getSearchSuggestions(String partial) async {
    if (partial.length < 2) {
      return _getPopularSearches();
    }

    final suggestions = <String>[];
    
    // 1. History-based suggestions
    suggestions.addAll(_getHistoryBasedSuggestions(partial));
    
    // 2. Product name suggestions
    suggestions.addAll(await _getProductNameSuggestions(partial));
    
    // 3. Category suggestions
    suggestions.addAll(_getCategorySuggestions(partial));
    
    // 4. Brand suggestions
    suggestions.addAll(_getBrandSuggestions(partial));
    
    // 5. Trending suggestions
    suggestions.addAll(_getTrendingSuggestions(partial));

    // Remove duplicates and sort by relevance
    final uniqueSuggestions = suggestions.toSet().toList();
    uniqueSuggestions.sort((a, b) => _calculateSuggestionScore(b, partial).compareTo(_calculateSuggestionScore(a, partial)));
    
    return uniqueSuggestions.take(10).toList();
  }

  /// Get search analytics and insights
  SearchAnalytics getSearchAnalytics() {
    return SearchAnalytics(
      totalSearches: _searchHistory.length,
      uniqueQueries: _searchFrequency.length,
      topQueries: _getTopSearchQueries(),
      noResultQueries: _getNoResultQueries(),
      averageQueryLength: _calculateAverageQueryLength(),
      searchPatterns: _analyzeSearchPatterns(),
    );
  }

  /// Private search algorithm implementations

  List<ScoredProduct> _exactMatchSearch(String query, List<Product> products) {
    final results = <ScoredProduct>[];
    final lowercaseQuery = query.toLowerCase();
    
    for (final product in products) {
      double score = 0.0;
      
      // Exact name match
      if (product.name.toLowerCase() == lowercaseQuery) {
        score += 10.0;
      } else if (product.name.toLowerCase().contains(lowercaseQuery)) {
        score += 5.0;
      }
      
      // Exact brand match
      if (product.brand.toLowerCase() == lowercaseQuery) {
        score += 8.0;
      } else if (product.brand.toLowerCase().contains(lowercaseQuery)) {
        score += 4.0;
      }
      
      // Exact category match
      if (product.category.toLowerCase() == lowercaseQuery) {
        score += 6.0;
      } else if (product.category.toLowerCase().contains(lowercaseQuery)) {
        score += 3.0;
      }
      
      if (score > 0) {
        results.add(ScoredProduct(product, score, 'exact_match'));
      }
    }
    
    return results;
  }

  List<ScoredProduct> _fuzzyTextSearch(String query, List<Product> products) {
    final results = <ScoredProduct>[];
    final queryWords = query.toLowerCase().split(' ').where((w) => w.isNotEmpty).toList();
    
    for (final product in products) {
      final searchText = '${product.name} ${product.description} ${product.brand} ${product.category} ${product.tags.join(' ')}'.toLowerCase();
      
      double score = 0.0;
      
      for (final word in queryWords) {
        // Exact word match
        if (searchText.contains(word)) {
          score += 2.0;
        }
        // Fuzzy match (simple substring matching for now)
        else {
          for (final searchWord in searchText.split(' ')) {
            if (searchWord.isNotEmpty) {
              final similarity = _calculateStringSimilarity(word, searchWord);
              if (similarity > 0.7) {
                score += similarity * 1.5;
              }
            }
          }
        }
      }
      
      // Boost score based on product quality
      score *= (1.0 + product.rating / 10.0);
      
      if (score > _minRelevanceScore) {
        results.add(ScoredProduct(product, score, 'fuzzy_text'));
      }
    }
    
    return results;
  }

  List<ScoredProduct> _semanticSearch(String query, List<Product> products) {
    final results = <ScoredProduct>[];
    final semanticMappings = _buildSemanticMappings();
    final lowercaseQuery = query.toLowerCase();
    
    for (final product in products) {
      double score = 0.0;
      
      // Check semantic mappings
      for (final mapping in semanticMappings.entries) {
        if (mapping.key.toLowerCase().contains(lowercaseQuery)) {
          for (final relatedTerm in mapping.value) {
            final productText = '${product.name} ${product.description} ${product.category} ${product.tags.join(' ')}'.toLowerCase();
            if (productText.contains(relatedTerm.toLowerCase())) {
              score += 1.5;
            }
          }
        }
      }
      
      // Category semantic matching
      score += _calculateCategorySemanticScore(lowercaseQuery, product.category);
      
      // Attribute semantic matching
      score += _calculateAttributeSemanticScore(lowercaseQuery, product);
      
      if (score > _minRelevanceScore) {
        results.add(ScoredProduct(product, score, 'semantic'));
      }
    }
    
    return results;
  }

  List<ScoredProduct> _contextualSearch(String query, List<Product> products) {
    final results = <ScoredProduct>[];
    final context = _analyzeQueryContext(query);
    
    for (final product in products) {
      double score = 0.0;
      
      // Intent-based scoring
      switch (context.intent) {
        case SearchIntent.shopping:
          score += _calculateShoppingScore(product);
          break;
        case SearchIntent.comparison:
          score += _calculateComparisonScore(product);
          break;
        case SearchIntent.discovery:
          score += _calculateDiscoveryScore(product);
          break;
        default:
          score += _calculateGeneralScore(product);
      }
      
      // Seasonal context
      if (context.seasonal) {
        score += _calculateSeasonalScore(product, DateTime.now());
      }
      
      // Price context
      if (context.priceContext != null) {
        score += _calculatePriceContextScore(product, context.priceContext!);
      }
      
      if (score > _minRelevanceScore) {
        results.add(ScoredProduct(product, score, 'contextual'));
      }
    }
    
    return results;
  }

  List<Product> _combineAndRankResults(List<ScoredProduct> results, String query) {
    final productScores = <String, double>{};
    final productInstances = <String, Product>{};
    
    // Combine scores from different algorithms
    for (final result in results) {
      final productId = result.product.id;
      productScores[productId] = (productScores[productId] ?? 0.0) + result.score;
      productInstances[productId] = result.product;
    }
    
    // Sort by combined score
    final sortedProducts = productScores.entries.toList();
    sortedProducts.sort((a, b) => b.value.compareTo(a.value));
    
    return sortedProducts
        .map((entry) => productInstances[entry.key]!)
        .toList();
  }

  List<Product> _applyFilters(List<Product> products, SearchFilters filters) {
    return products.where((product) {
      // Price range filter
      if (filters.priceRange != null) {
        final price = product.price;
        if (price < filters.priceRange!.start || price > filters.priceRange!.end) {
          return false;
        }
      }
      
      // Category filter
      if (filters.categories != null && filters.categories!.isNotEmpty) {
        if (!filters.categories!.contains(product.category)) {
          return false;
        }
      }
      
      // Brand filter
      if (filters.brands != null && filters.brands!.isNotEmpty) {
        if (!filters.brands!.contains(product.brand)) {
          return false;
        }
      }
      
      // Rating filter
      if (filters.minRating != null) {
        if (product.rating < filters.minRating!) {
          return false;
        }
      }
      
      // In stock filter
      if (filters.inStockOnly == true) {
        if (product.countInStock <= 0) {
          return false;
        }
      }
      
      // On sale filter
      if (filters.onSaleOnly == true) {
        if (product.discount == null || product.discount! <= 0) {
          return false;
        }
      }
      
      return true;
    }).toList();
  }

  List<Product> _sortResults(List<Product> products, SortBy sortBy) {
    switch (sortBy) {
      case SortBy.relevance:
        // Already sorted by relevance
        return products;
      case SortBy.priceAsc:
        products.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortBy.priceDesc:
        products.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortBy.rating:
        products.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case SortBy.newest:
        products.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        break;
      case SortBy.popularity:
        products.sort((a, b) => b.numReviews.compareTo(a.numReviews));
        break;
    }
    return products;
  }

  /// Helper methods

  Future<List<Product>> _getAllProducts() async {
    try {
      return await _productService.getProducts(page: 1, limit: 1000);
    } catch (e) {
      logger.e('Error getting products for search: $e');
      return [];
    }
  }

  void _recordSearchQuery(String query) {
    final searchQuery = SearchQuery(
      query: query,
      timestamp: DateTime.now(),
    );
    
    _searchHistory.add(searchQuery);
    _searchFrequency[query] = (_searchFrequency[query] ?? 0) + 1;
    
    // Limit history size
    if (_searchHistory.length > 1000) {
      _searchHistory.removeAt(0);
    }
  }

  double _calculateStringSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    
    // Simple Levenshtein distance-based similarity
    final matrix = List.generate(a.length + 1, (i) => List.filled(b.length + 1, 0));
    
    for (int i = 0; i <= a.length; i++) matrix[i][0] = i;
    for (int j = 0; j <= b.length; j++) matrix[0][j] = j;
    
    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1, // deletion
          matrix[i][j - 1] + 1, // insertion
          matrix[i - 1][j - 1] + cost, // substitution
        ].reduce(min);
      }
    }
    
    final distance = matrix[a.length][b.length];
    final maxLength = max(a.length, b.length);
    return 1.0 - (distance / maxLength);
  }

  Map<String, List<String>> _buildSemanticMappings() {
    return {
      'shoes': ['footwear', 'sneakers', 'boots', 'sandals', 'heels'],
      'clothing': ['apparel', 'wear', 'garment', 'outfit'],
      'dress': ['gown', 'frock', 'evening wear'],
      'phone': ['mobile', 'smartphone', 'device', 'cell phone'],
      'laptop': ['computer', 'notebook', 'pc', 'macbook'],
      'makeup': ['cosmetics', 'beauty', 'foundation', 'lipstick'],
      'cheap': ['affordable', 'budget', 'inexpensive', 'low cost'],
      'expensive': ['premium', 'luxury', 'high-end', 'costly'],
      'red': ['crimson', 'scarlet', 'cherry', 'ruby'],
      'blue': ['navy', 'azure', 'cobalt', 'cyan'],
      'black': ['dark', 'ebony', 'charcoal'],
      'white': ['ivory', 'cream', 'pearl'],
    };
  }

  double _calculateCategorySemanticScore(String query, String category) {
    final categoryMappings = {
      'clothing': ['apparel', 'wear', 'fashion', 'outfit'],
      'electronics': ['tech', 'gadget', 'device'],
      'beauty': ['makeup', 'cosmetics', 'skincare'],
      'home': ['house', 'interior', 'decor'],
    };
    
    double score = 0.0;
    for (final mapping in categoryMappings.entries) {
      if (category.toLowerCase().contains(mapping.key)) {
        for (final term in mapping.value) {
          if (query.contains(term)) {
            score += 1.0;
          }
        }
      }
    }
    return score;
  }

  double _calculateAttributeSemanticScore(String query, Product product) {
    double score = 0.0;
    
    // Color matching
    for (final color in product.colors) {
      if (query.toLowerCase().contains(color.toLowerCase())) {
        score += 0.5;
      }
    }
    
    // Size matching
    for (final size in product.sizes) {
      if (query.toLowerCase().contains(size.toLowerCase())) {
        score += 0.5;
      }
    }
    
    // Material matching
    if (query.toLowerCase().contains(product.material.toLowerCase())) {
      score += 0.5;
    }
    
    // Style matching
    if (query.toLowerCase().contains(product.style.toLowerCase())) {
      score += 0.5;
    }
    
    return score;
  }

  SearchContext _analyzeQueryContext(String query) {
    final lowercaseQuery = query.toLowerCase();
    
    // Intent detection
    SearchIntent intent = SearchIntent.general;
    if (lowercaseQuery.contains('buy') || lowercaseQuery.contains('purchase')) {
      intent = SearchIntent.shopping;
    } else if (lowercaseQuery.contains('vs') || lowercaseQuery.contains('compare')) {
      intent = SearchIntent.comparison;
    } else if (lowercaseQuery.contains('new') || lowercaseQuery.contains('trending')) {
      intent = SearchIntent.discovery;
    }
    
    // Seasonal context
    final seasonal = _isSeasonalQuery(lowercaseQuery);
    
    // Price context
    PriceContext? priceContext;
    if (lowercaseQuery.contains('cheap') || lowercaseQuery.contains('budget')) {
      priceContext = PriceContext.budget;
    } else if (lowercaseQuery.contains('expensive') || lowercaseQuery.contains('luxury')) {
      priceContext = PriceContext.luxury;
    }
    
    return SearchContext(
      intent: intent,
      seasonal: seasonal,
      priceContext: priceContext,
    );
  }

  bool _isSeasonalQuery(String query) {
    final seasonalTerms = [
      'summer', 'winter', 'spring', 'fall', 'autumn',
      'holiday', 'christmas', 'beach', 'swimwear',
      'jacket', 'coat', 'sweater', 'shorts', 'sandals',
    ];
    
    return seasonalTerms.any((term) => query.contains(term));
  }

  double _calculateShoppingScore(Product product) {
    double score = 0.0;
    
    // High rating products
    score += product.rating * 0.5;
    
    // In stock products
    if (product.countInStock > 0) {
      score += 1.0;
    }
    
    // Products with reviews
    score += min(2.0, product.numReviews * 0.1);
    
    return score;
  }

  double _calculateComparisonScore(Product product) {
    double score = 0.0;
    
    // Products with multiple variants
    if (product.colors.length > 1 || product.sizes.length > 1) {
      score += 1.0;
    }
    
    // Well-reviewed products
    if (product.numReviews >= 10) {
      score += 1.5;
    }
    
    return score;
  }

  double _calculateDiscoveryScore(Product product) {
    double score = 0.0;
    
    // New products
    if (product.isNew == true) {
      score += 2.0;
    }
    
    // Highly rated new products
    if (product.rating >= 4.5) {
      score += 1.0;
    }
    
    return score;
  }

  double _calculateGeneralScore(Product product) {
    return product.rating * 0.3 + min(1.0, product.numReviews * 0.05);
  }

  double _calculateSeasonalScore(Product product, DateTime now) {
    // Simplified seasonal scoring
    final month = now.month;
    double score = 0.0;
    
    final productText = '${product.name} ${product.description} ${product.tags.join(' ')}'.toLowerCase();
    
    if (month >= 6 && month <= 8) { // Summer
      if (productText.contains('summer') || productText.contains('beach') || productText.contains('swimwear')) {
        score += 1.0;
      }
    } else if (month >= 12 || month <= 2) { // Winter
      if (productText.contains('winter') || productText.contains('coat') || productText.contains('warm')) {
        score += 1.0;
      }
    }
    
    return score;
  }

  double _calculatePriceContextScore(Product product, PriceContext context) {
    switch (context) {
      case PriceContext.budget:
        return product.price <= 50 ? 2.0 : product.price <= 100 ? 1.0 : 0.0;
      case PriceContext.luxury:
        return product.price >= 200 ? 2.0 : product.price >= 100 ? 1.0 : 0.0;
      default:
        return 0.0;
    }
  }

  List<String> _getPopularSearches() {
    final popular = _searchFrequency.entries.toList();
    popular.sort((a, b) => b.value.compareTo(a.value));
    return popular.take(10).map((e) => e.key).toList();
  }

  List<String> _getHistoryBasedSuggestions(String partial) {
    return _searchHistory
        .where((query) => query.query.toLowerCase().startsWith(partial.toLowerCase()))
        .map((query) => query.query)
        .take(5)
        .toList();
  }

  Future<List<String>> _getProductNameSuggestions(String partial) async {
    final products = await _getAllProducts();
    return products
        .where((product) => product.name.toLowerCase().contains(partial.toLowerCase()))
        .map((product) => product.name)
        .take(5)
        .toList();
  }

  List<String> _getCategorySuggestions(String partial) {
    // This would typically come from a category service
    final categories = ['Clothing', 'Electronics', 'Beauty', 'Home', 'Sports'];
    return categories
        .where((category) => category.toLowerCase().contains(partial.toLowerCase()))
        .toList();
  }

  List<String> _getBrandSuggestions(String partial) {
    // This would typically come from a brand service
    final brands = ['Nike', 'Adidas', 'Apple', 'Samsung', 'Zara'];
    return brands
        .where((brand) => brand.toLowerCase().contains(partial.toLowerCase()))
        .toList();
  }

  List<String> _getTrendingSuggestions(String partial) {
    // Mock trending terms
    final trending = ['trending fashion', 'new arrivals', 'best sellers'];
    return trending
        .where((term) => term.toLowerCase().contains(partial.toLowerCase()))
        .toList();
  }

  double _calculateSuggestionScore(String suggestion, String partial) {
    if (suggestion.toLowerCase().startsWith(partial.toLowerCase())) {
      return 1.0;
    } else if (suggestion.toLowerCase().contains(partial.toLowerCase())) {
      return 0.5;
    }
    return 0.0;
  }

  List<String> _generateSearchSuggestions(String query, List<Product> products) {
    final suggestions = <String>[];
    
    // Related terms from products
    final relatedCategories = products.map((p) => p.category).toSet().take(3);
    suggestions.addAll(relatedCategories);
    
    // Similar queries from history
    final similar = _searchHistory
        .where((q) => _calculateStringSimilarity(q.query, query) > 0.5)
        .map((q) => q.query)
        .take(3);
    suggestions.addAll(similar);
    
    return suggestions.toList();
  }

  List<String> _generateSpellCorrections(String query) {
    // Simplified spell correction
    final corrections = <String>[];
    final commonMisspellings = {
      'shose': 'shoes',
      'cloths': 'clothes',
      'phon': 'phone',
      'labtop': 'laptop',
    };
    
    final words = query.split(' ');
    for (final word in words) {
      if (commonMisspellings.containsKey(word.toLowerCase())) {
        final correctedQuery = query.replaceAll(word, commonMisspellings[word.toLowerCase()]!);
        corrections.add(correctedQuery);
      }
    }
    
    return corrections;
  }

  List<String> _extractRelevantCategories(List<Product> products) {
    final categories = products.map((p) => p.category).toSet().toList();
    categories.sort();
    return categories;
  }

  List<String> _extractRelevantBrands(List<Product> products) {
    final brands = products.map((p) => p.brand).toSet().toList();
    brands.sort();
    return brands;
  }

  List<String> _getTopSearchQueries() {
    final top = _searchFrequency.entries.toList();
    top.sort((a, b) => b.value.compareTo(a.value));
    return top.take(10).map((e) => e.key).toList();
  }

  List<String> _getNoResultQueries() {
    // This would track queries that returned no results
    return [];
  }

  double _calculateAverageQueryLength() {
    if (_searchHistory.isEmpty) return 0.0;
    final totalLength = _searchHistory.fold<int>(0, (sum, query) => sum + query.query.length);
    return totalLength / _searchHistory.length;
  }

  Map<String, dynamic> _analyzeSearchPatterns() {
    // Analyze search patterns and trends
    return {
      'mostCommonWords': _getMostCommonWords(),
      'peakSearchTimes': _getPeakSearchTimes(),
      'categoryTrends': _getCategoryTrends(),
    };
  }

  List<String> _getMostCommonWords() {
    final wordFreq = <String, int>{};
    
    for (final query in _searchHistory) {
      final words = query.query.toLowerCase().split(' ');
      for (final word in words) {
        if (word.isNotEmpty && word.length > 2) {
          wordFreq[word] = (wordFreq[word] ?? 0) + 1;
        }
      }
    }
    
    final sorted = wordFreq.entries.toList();
    sorted.sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(10).map((e) => e.key).toList();
  }

  List<String> _getPeakSearchTimes() {
    // Analyze when users search most
    return ['Morning', 'Afternoon', 'Evening'];
  }

  Map<String, int> _getCategoryTrends() {
    // Track which categories are searched for most
    return {'Clothing': 45, 'Electronics': 30, 'Beauty': 25};
  }
}

/// Data classes for search functionality

class SearchResult {
  final String query;
  final List<Product> products;
  final int totalResults;
  final Duration searchTime;
  final List<String> suggestions;
  final List<String> corrections;
  final List<String> categories;
  final List<String> brands;
  final String? error;

  SearchResult({
    required this.query,
    required this.products,
    required this.totalResults,
    required this.searchTime,
    this.suggestions = const [],
    this.corrections = const [],
    this.categories = const [],
    this.brands = const [],
    this.error,
  });
}

class SearchOptions {
  final int maxResults;
  final SortBy sortBy;
  final SearchFilters? filters;

  SearchOptions({
    this.maxResults = 50,
    this.sortBy = SortBy.relevance,
    this.filters,
  });
}

class SearchFilters {
  final RangeValues? priceRange;
  final List<String>? categories;
  final List<String>? brands;
  final double? minRating;
  final bool? inStockOnly;
  final bool? onSaleOnly;

  SearchFilters({
    this.priceRange,
    this.categories,
    this.brands,
    this.minRating,
    this.inStockOnly,
    this.onSaleOnly,
  });
}

class ScoredProduct {
  final Product product;
  final double score;
  final String algorithm;

  ScoredProduct(this.product, this.score, this.algorithm);
}

class SearchQuery {
  final String query;
  final DateTime timestamp;

  SearchQuery({
    required this.query,
    required this.timestamp,
  });
}

class SearchAnalytics {
  final int totalSearches;
  final int uniqueQueries;
  final List<String> topQueries;
  final List<String> noResultQueries;
  final double averageQueryLength;
  final Map<String, dynamic> searchPatterns;

  SearchAnalytics({
    required this.totalSearches,
    required this.uniqueQueries,
    required this.topQueries,
    required this.noResultQueries,
    required this.averageQueryLength,
    required this.searchPatterns,
  });
}

class SearchContext {
  final SearchIntent intent;
  final bool seasonal;
  final PriceContext? priceContext;

  SearchContext({
    required this.intent,
    required this.seasonal,
    this.priceContext,
  });
}

enum SearchIntent {
  general,
  shopping,
  comparison,
  discovery,
}

enum PriceContext {
  budget,
  luxury,
}

enum SortBy {
  relevance,
  priceAsc,
  priceDesc,
  rating,
  newest,
  popularity,
}

class RangeValues {
  final double start;
  final double end;

  const RangeValues(this.start, this.end);
}