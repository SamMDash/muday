import 'package:zemen/features/products/data/models/product.dart';
import 'package:flutter/material.dart'; // Added for RangeValues

/// Represents filter options for product queries
class ProductFilter {
  /// Price range to filter products
  final RangeValues? priceRange;

  /// Category IDs to filter by
  final List<String>? categoryIds;

  /// Tags to filter products by
  final List<String>? tags;

  /// Search query text
  final String? searchQuery;

  /// Rating minimum threshold (1-5)
  final double? minRating;

  /// Sort options: 'price_asc', 'price_desc', 'newest', 'popular'
  final String? sortBy;

  /// Whether to show only products marked as on sale
  final bool? onSaleOnly;

  /// Whether to show only products that are in stock
  final bool? inStockOnly;

  /// Filter by product status (pending, approved, rejected)
  String? status;

  /// Filter by brand IDs
  final List<String>? brandIds;

  String? sellerId;

  /// Getters for compatibility
  String get keyword => searchQuery ?? '';
  double? get minPrice => priceRange?.start;
  double? get maxPrice => priceRange?.end;

  /// Constructor with named optional parameters
  ProductFilter({
    this.priceRange,
    this.categoryIds,
    this.brandIds,
    this.tags,
    this.searchQuery,
    this.minRating,
    this.sortBy,
    this.onSaleOnly,
    this.inStockOnly,
    this.status,
    this.sellerId,
  });

  /// Creates an empty filter with no constraints
  factory ProductFilter.empty() {
    return ProductFilter();
  }

  /// Converts the filter to query parameters for API requests
  Map<String, dynamic> toQueryParameters() {
    final Map<String, dynamic> params = {};

    if (priceRange != null) {
      params['min_price'] = priceRange!.start.toString();
      params['max_price'] = priceRange!.end.toString();
    }

    if (categoryIds != null && categoryIds!.isNotEmpty) {
      params['category_ids'] = categoryIds!.join(',');
    }

    if (tags != null && tags!.isNotEmpty) {
      params['tags'] = tags!.join(',');
    }

    if (searchQuery != null && searchQuery!.isNotEmpty) {
      params['search'] = searchQuery;
    }

    if (minRating != null) {
      params['min_rating'] = minRating.toString();
    }

    if (sortBy != null) {
      params['sort_by'] = sortBy;
    }

    if (onSaleOnly == true) {
      params['on_sale'] = 'true';
    }

    if (inStockOnly == true) {
      params['in_stock'] = 'true';
    }

    if (status != null && status!.isNotEmpty) {
      params['status'] = status;
    }

    if (sellerId != null && sellerId!.isNotEmpty) {
      params['seller_id'] = sellerId;
    }

    return params;
  }

  /// Create a new filter with updated parameters
  ProductFilter copyWith({
    RangeValues? priceRange,
    List<String>? categoryIds,
    List<String>? brandIds,
    List<String>? tags,
    String? searchQuery,
    double? minRating,
    String? sortBy,
    bool? onSaleOnly,
    bool? inStockOnly,
    String? status,
    String? sellerId,
  }) {
    return ProductFilter(
      priceRange: priceRange ?? this.priceRange,
      categoryIds: categoryIds ?? this.categoryIds,
      brandIds: brandIds ?? this.brandIds,
      tags: tags ?? this.tags,
      searchQuery: searchQuery ?? this.searchQuery,
      minRating: minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
      onSaleOnly: onSaleOnly ?? this.onSaleOnly,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      status: status ?? this.status,
      sellerId: sellerId ?? this.sellerId,
    );
  }

  static String _normalizeValue(String? value) {
    if (value == null) return '';
    return value.trim().toLowerCase();
  }

  static String _canonicalToken(String token) {
    final cleaned = token.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
    if (cleaned.isEmpty) return '';

    final aliases = {
      'jewelry': 'jewel',
      'jewellery': 'jewel',
      'jewel': 'jewel',
      'jewels': 'jewel',
      'accessories': 'accessory',
      'accessory': 'accessory',
      'dresses': 'dress',
      'dress': 'dress',
      'shoes': 'shoe',
      'shoe': 'shoe',
      'bags': 'bag',
      'bag': 'bag',
      'scarves': 'scarf',
      'scarf': 'scarf',
      'wear': 'wear',
      'traditional': 'traditional',
      'cultural': 'cultural',
      'ceremonial': 'ceremonial',
      'habesha': 'habesha',
      'kemis': 'kemis',
      'necklaces': 'necklace',
      'necklace': 'necklace',
      'earrings': 'earring',
      'earring': 'earring',
      'bracelets': 'bracelet',
      'bracelet': 'bracelet',
      'rings': 'ring',
      'ring': 'ring',
    };

    if (aliases.containsKey(cleaned)) return aliases[cleaned]!;

    if (cleaned.endsWith('ies') && cleaned.length > 4) {
      return '${cleaned.substring(0, cleaned.length - 3)}y';
    }

    if (cleaned.endsWith('s') && cleaned.length > 3) {
      return cleaned.substring(0, cleaned.length - 1);
    }

    return cleaned;
  }

  static bool _valueMatches(String? candidate, String? target) {
    if (target == null || target.trim().isEmpty) return true;
    if (candidate == null || candidate.trim().isEmpty) return false;

    final normalizedCandidate = _normalizeValue(candidate);
    final normalizedTarget = _normalizeValue(target);

    if (normalizedCandidate == normalizedTarget) return true;

    final candidateTokens = normalizedCandidate
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .map(_canonicalToken)
        .where((token) => token.isNotEmpty)
        .toSet();
    final targetTokens = normalizedTarget
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .map(_canonicalToken)
        .where((token) => token.isNotEmpty)
        .toSet();

    if (candidateTokens.isEmpty || targetTokens.isEmpty) return false;

    final targetHasTraditionalContext = targetTokens.contains('traditional') ||
        targetTokens.contains('habesha') ||
        targetTokens.contains('kemis') ||
        targetTokens.contains('wear');
    final candidateHasTraditionalContext = candidateTokens.contains('traditional') ||
        candidateTokens.contains('habesha') ||
        candidateTokens.contains('kemis') ||
        candidateTokens.contains('cultural') ||
        candidateTokens.contains('ceremonial');
    if (targetHasTraditionalContext && candidateHasTraditionalContext) {
      return true;
    }

    final targetHasAccessoryContext = targetTokens.contains('accessory') ||
        targetTokens.contains('jewel') ||
        targetTokens.contains('bag') ||
        targetTokens.contains('shoe') ||
        targetTokens.contains('scarf');
    final candidateHasAccessoryContext = candidateTokens.contains('accessory') ||
        candidateTokens.contains('jewel') ||
        candidateTokens.contains('bag') ||
        candidateTokens.contains('shoe') ||
        candidateTokens.contains('scarf');
    if (targetHasAccessoryContext && candidateHasAccessoryContext) {
      return true;
    }

    return targetTokens.any(candidateTokens.contains);
  }

  static bool matchesCategoryContext(
    Product product, {
      String? brand,
      String? category,
      String? subcategory,
    }) {
    final brandMatches = (brand == null || brand.trim().isEmpty) ||
        _valueMatches(product.brand, brand) ||
        _valueMatches(product.category, brand);

    final categoryMatches = (category == null || category.trim().isEmpty) ||
        _valueMatches(product.category, category) ||
        _valueMatches(product.section, category) ||
        _valueMatches(product.brand, category) ||
        product.tags.any((tag) => _valueMatches(tag, category));

    final subcategoryMatches = (subcategory == null || subcategory.trim().isEmpty) ||
        _valueMatches(product.section, subcategory) ||
        _valueMatches(product.category, subcategory) ||
        product.tags.any((tag) => _valueMatches(tag, subcategory));

    return brandMatches && categoryMatches && subcategoryMatches;
  }

  /// Filter products by category
  static List<Product> filterByCategory(
    List<Product> products,
    String category,
  ) {
    if (category.isEmpty) return products;
    return products.where((product) => product.category == category).toList();
  }

  /// Filter products by price range
  static List<Product> filterByPriceRange(
    List<Product> products,
    double minPrice,
    double maxPrice,
  ) {
    return products
        .where(
          (product) => product.price >= minPrice && product.price <= maxPrice,
        )
        .toList();
  }

  /// Filter products by brand
  static List<Product> filterByBrand(List<Product> products, String brand) {
    if (brand.isEmpty) return products;
    return products.where((product) => product.brand == brand).toList();
  }

  /// Filter products by color
  static List<Product> filterByColor(List<Product> products, String color) {
    if (color.isEmpty) return products;
    return products;
  }

  /// Filter products by rating
  static List<Product> filterByRating(
    List<Product> products,
    double minRating,
  ) {
    return products.where((product) => product.rating >= minRating).toList();
  }

  /// Filter products by availability (in stock)
  static List<Product> filterByAvailability(List<Product> products) {
    return products.where((product) => product.countInStock > 0).toList();
  }

  /// Filter products by discount (on sale)
  static List<Product> filterByDiscount(List<Product> products) {
    return products
        .where((product) => product.discount != null && product.discount! > 0)
        .toList();
  }

  /// Filter products by multiple criteria at once
  static List<Product> filterProducts(
    List<Product> products, {
    String? category,
    double? minPrice,
    double? maxPrice,
    String? brand,
    String? color,
    double? minRating,
    bool? onlyInStock,
    bool? onlyOnSale,
    String? keyword,
  }) {
    var filteredProducts = List<Product>.from(products);

    // Apply each filter if the parameter is provided
    if (category != null && category.isNotEmpty) {
      filteredProducts = filterByCategory(filteredProducts, category);
    }

    if (minPrice != null && maxPrice != null) {
      filteredProducts = filterByPriceRange(
        filteredProducts,
        minPrice,
        maxPrice,
      );
    }

    if (brand != null && brand.isNotEmpty) {
      filteredProducts = filterByBrand(filteredProducts, brand);
    }

    if (color != null && color.isNotEmpty) {
      filteredProducts = filterByColor(filteredProducts, color);
    }

    if (minRating != null) {
      filteredProducts = filterByRating(filteredProducts, minRating);
    }

    if (onlyInStock == true) {
      filteredProducts = filterByAvailability(filteredProducts);
    }

    if (onlyOnSale == true) {
      filteredProducts = filterByDiscount(filteredProducts);
    }

    if (keyword != null && keyword.isNotEmpty) {
      final lowercaseKeyword = keyword.toLowerCase();
      filteredProducts =
          filteredProducts
              .where(
                (product) =>
                    product.name.toLowerCase().contains(lowercaseKeyword) ||
                    product.description.toLowerCase().contains(
                      lowercaseKeyword,
                    ) ||
                    product.brand.toLowerCase().contains(lowercaseKeyword) ||
                    product.category.toLowerCase().contains(lowercaseKeyword),
              )
              .toList();
    }

    return filteredProducts;
  }

  /// Sort products by price (ascending)
  static List<Product> sortByPriceAsc(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => a.price.compareTo(b.price));
    return sortedProducts;
  }

  /// Sort products by price (descending)
  static List<Product> sortByPriceDesc(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => b.price.compareTo(a.price));
    return sortedProducts;
  }

  /// Sort products by rating (highest first)
  static List<Product> sortByRating(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => b.rating.compareTo(a.rating));
    return sortedProducts;
  }

  /// Sort products by name (A-Z)
  static List<Product> sortByNameAsc(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => a.name.compareTo(b.name));
    return sortedProducts;
  }

  /// Sort products by name (Z-A)
  static List<Product> sortByNameDesc(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => b.name.compareTo(a.name));
    return sortedProducts;
  }

  /// Sort products by newest (assuming newer products have higher IDs)
  static List<Product> sortByNewest(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => b.id.compareTo(a.id));
    return sortedProducts;
  }

  /// Sort products by popularity (using number of reviews as indicator)
  static List<Product> sortByPopularity(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) => b.numReviews.compareTo(a.numReviews));
    return sortedProducts;
  }

  /// Sort products by discount percentage (highest first)
  static List<Product> sortByDiscount(List<Product> products) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) {
      final discountA = a.discount ?? 0;
      final discountB = b.discount ?? 0;
      return discountB.compareTo(discountA);
    });
    return sortedProducts;
  }

  /// Apply a sorting method based on a sort option string
  static List<Product> sortProducts(List<Product> products, String sortOption) {
    switch (sortOption) {
      case 'price_asc':
        return sortByPriceAsc(products);
      case 'price_desc':
        return sortByPriceDesc(products);
      case 'rating':
        return sortByRating(products);
      case 'name_asc':
        return sortByNameAsc(products);
      case 'name_desc':
        return sortByNameDesc(products);
      case 'newest':
        return sortByNewest(products);
      case 'popularity':
        return sortByPopularity(products);
      case 'discount':
        return sortByDiscount(products);
      default:
        return products; // Return original list if sort option not recognized
    }
  }

  /// Get a list of all unique brands from a product list
  static List<String> getUniqueBrands(List<Product> products) {
    final brands = products.map((product) => product.brand).toSet().toList();
    brands.sort();
    return brands;
  }

  /// Get a list of all unique categories from a product list
  static List<String> getUniqueCategories(List<Product> products) {
    final categories =
        products.map((product) => product.category).toSet().toList();
    categories.sort();
    return categories;
  }

  /// Get a list of all unique colors from a product list
  static List<String> getUniqueColors(List<Product> products) {
    return const <String>[];
  }

  /// Get the minimum and maximum price in a product list
  static Map<String, double> getPriceRange(List<Product> products) {
    if (products.isEmpty) {
      return {'min': 0.0, 'max': 1000.0}; // Default range if no products
    }

    double minPrice = products.first.price;
    double maxPrice = products.first.price;

    for (var product in products) {
      if (product.price < minPrice) minPrice = product.price;
      if (product.price > maxPrice) maxPrice = product.price;
    }

    return {'min': minPrice, 'max': maxPrice};
  }
}
