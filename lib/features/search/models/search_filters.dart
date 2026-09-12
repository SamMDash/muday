/// Search filters for product search functionality
class SearchFilters {
  final List<String> categories;
  final List<String> brands;
  final List<String> colors;
  final List<String> sizes;
  final List<String> tags;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final bool inStockOnly;
  final bool onSaleOnly;
  final bool newArrivalsOnly;

  const SearchFilters({
    this.categories = const [],
    this.brands = const [],
    this.colors = const [],
    this.sizes = const [],
    this.tags = const [],
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.inStockOnly = false,
    this.onSaleOnly = false,
    this.newArrivalsOnly = false,
  });

  /// Creates a copy with modified values
  SearchFilters copyWith({
    List<String>? categories,
    List<String>? brands,
    List<String>? colors,
    List<String>? sizes,
    List<String>? tags,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool? inStockOnly,
    bool? onSaleOnly,
    bool? newArrivalsOnly,
  }) {
    return SearchFilters(
      categories: categories ?? this.categories,
      brands: brands ?? this.brands,
      colors: colors ?? this.colors,
      sizes: sizes ?? this.sizes,
      tags: tags ?? this.tags,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minRating: minRating ?? this.minRating,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      onSaleOnly: onSaleOnly ?? this.onSaleOnly,
      newArrivalsOnly: newArrivalsOnly ?? this.newArrivalsOnly,
    );
  }

  /// Checks if any filters are active
  bool get hasActiveFilters {
    return categories.isNotEmpty ||
        brands.isNotEmpty ||
        colors.isNotEmpty ||
        sizes.isNotEmpty ||
        tags.isNotEmpty ||
        minPrice != null ||
        maxPrice != null ||
        minRating != null ||
        inStockOnly ||
        onSaleOnly ||
        newArrivalsOnly;
  }

  /// Gets count of active filters
  int get activeFilterCount {
    int count = 0;
    if (categories.isNotEmpty) count++;
    if (brands.isNotEmpty) count++;
    if (colors.isNotEmpty) count++;
    if (sizes.isNotEmpty) count++;
    if (tags.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (minRating != null) count++;
    if (inStockOnly) count++;
    if (onSaleOnly) count++;
    if (newArrivalsOnly) count++;
    return count;
  }

  /// Clears all filters
  SearchFilters clearAll() {
    return const SearchFilters();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SearchFilters &&
        _listEquals(other.categories, categories) &&
        _listEquals(other.brands, brands) &&
        _listEquals(other.colors, colors) &&
        _listEquals(other.sizes, sizes) &&
        _listEquals(other.tags, tags) &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice &&
        other.minRating == minRating &&
        other.inStockOnly == inStockOnly &&
        other.onSaleOnly == onSaleOnly &&
        other.newArrivalsOnly == newArrivalsOnly;
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(categories),
      Object.hashAll(brands),
      Object.hashAll(colors),
      Object.hashAll(sizes),
      Object.hashAll(tags),
      minPrice,
      maxPrice,
      minRating,
      inStockOnly,
      onSaleOnly,
      newArrivalsOnly,
    );
  }

  bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
