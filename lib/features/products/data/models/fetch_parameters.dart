import 'package:zemen/features/products/utils/product_filter.dart';

/// Parameters for fetching products with filtering and pagination
class FetchParameters {
  final ProductFilter? filter;
  final int page;
  final int limit;
  final bool useCache;

  const FetchParameters({
    this.filter,
    this.page = 1,
    this.limit = 20,
    this.useCache = true,
  });

  /// Convert fetch parameters to query parameters map
  Map<String, String> toQueryParameters() {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (filter != null) {
      final filterParams = filter!.toQueryParameters();
      filterParams.forEach((key, value) {
        params[key] = value.toString();
      });
    }

    return params;
  }

  /// Create a copy with modified parameters
  FetchParameters copyWith({
    ProductFilter? filter,
    int? page,
    int? limit,
    bool? useCache,
  }) {
    return FetchParameters(
      filter: filter ?? this.filter,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      useCache: useCache ?? this.useCache,
    );
  }
}
