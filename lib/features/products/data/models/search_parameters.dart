/// Search parameters for product search operations
class SearchParameters {
  final String query;
  final String? category;
  final String? brand;
  final double? minPrice;
  final double? maxPrice;
  final bool useCache;
  final int page;
  final int limit;

  const SearchParameters({
    required this.query,
    this.category,
    this.brand,
    this.minPrice,
    this.maxPrice,
    this.useCache = true,
    this.page = 1,
    this.limit = 20,
  });

  /// Convert search parameters to query parameters map
  Map<String, String> toQueryParameters() {
    final params = <String, String>{'q': query};

    if (category != null) params['category'] = category!;
    if (brand != null) params['brand'] = brand!;
    if (minPrice != null) params['minPrice'] = minPrice!.toString();
    if (maxPrice != null) params['maxPrice'] = maxPrice!.toString();
    if (page != 1) params['page'] = page.toString();
    if (limit != 20) params['limit'] = limit.toString();

    return params;
  }

  /// Create a copy with modified parameters
  SearchParameters copyWith({
    String? query,
    String? category,
    String? brand,
    double? minPrice,
    double? maxPrice,
    bool? useCache,
    int? page,
    int? limit,
  }) {
    return SearchParameters(
      query: query ?? this.query,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      useCache: useCache ?? this.useCache,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }

  /// Create a copy with only essential parameters to reduce complexity
  SearchParameters copyWithEssentials({
    String? query,
    String? category,
    String? brand,
  }) {
    return SearchParameters(
      query: query ?? this.query,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      minPrice: minPrice,
      maxPrice: maxPrice,
      useCache: useCache,
      page: page,
      limit: limit,
    );
  }
}
