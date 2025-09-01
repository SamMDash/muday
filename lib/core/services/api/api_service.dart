import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/services/cache/cache_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

/// Service for handling API requests
class ApiService {
  late final Dio _dio;
  static final String _productsUrl = ApiConfig.productsUrl;
  static const String _cacheKeyPrefix = 'product_cache_';

  // Cache expiration time - 1 hour (using CacheService default)
  static const Duration _cacheExpiration = CacheService.defaultExpiration;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
        receiveTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
        validateStatus: (status) {
          return status! < 500; // Accept all non-500 status codes
        },
      ),
    );

    // // Add logging interceptor in development mode
    // if (ApiConfig.enableLogging) {
    //   _dio.interceptors.add(LogInterceptor(
    //     request: true,
    //     requestHeader: true,
    //     requestBody: true,
    //     responseHeader: true,
    //     responseBody: true,
    //     error: true,
    //   ));
    // }

    // Add comprehensive request/response logging interceptor
    if (ApiConfig.enableLogging && kDebugMode) {
      _dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            print('🌐 API Request: ${options.method} ${options.uri}');
            if (options.data != null) {
              print('📤 Request Data: ${options.data}');
            }
            if (options.queryParameters.isNotEmpty) {
              print('❓ Query Params: ${options.queryParameters}');
            }
            return handler.next(options);
          },
          onResponse: (response, handler) {
            print('✅ API Response: ${response.statusCode} ${response.requestOptions.uri}');
            if (response.data != null && response.data is Map) {
              final data = response.data as Map;
              if (data.containsKey('products') && data['products'] is List) {
                print('📦 Products Count: ${(data['products'] as List).length}');
              }
            }
            return handler.next(response);
          },
          onError: (error, handler) {
            print('❌ API Error: ${error.message}');
            if (error.response != null) {
              print('📊 Error Status: ${error.response?.statusCode}');
              print('📄 Error Data: ${error.response?.data}');
            }
            return handler.next(error);
          },
        ),
      );
    }

    // Add authentication interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Add authorization header if available
          final headers = await TokenStorage.getAuthHeaders();
          options.headers.addAll(headers);
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Handle 401 errors (token expired)
          if (error.response?.statusCode == 401) {
            // This would be handled by the auth service
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Perform a GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Perform a POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Perform a PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Perform a DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Product-specific API methods

  /// Method to get products with pagination and caching
  Future<List<Product>> getProducts({
    int page = 1,
    int limit = 10,
    String keyword = '',
    String category = '',
    String sortBy = '',
    bool useCache = true,
    bool fallbackToCache = true,
  }) async {
    final cacheKey =
        '${_cacheKeyPrefix}page=${page}_limit=${limit}_keyword=${keyword}_category=${category}_sortBy=$sortBy';

    // Try to get data from cache if useCache is true
    List<Product>? cachedProducts;
    if (useCache) {
      cachedProducts = await CacheService.get<List<Product>>(
        cacheKey,
        fromJson:
            (json) =>
                (json['products'] as List)
                    .map((item) => Product.fromJson(item))
                    .toList(),
        logExpiration: false, // Reduce console noise
      );
      return cachedProducts ?? [];
        }

    // Build query parameters
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (keyword.isNotEmpty) 'keyword': keyword,
      if (category.isNotEmpty) 'category': category,
      if (sortBy.isNotEmpty) 'sortBy': sortBy,
    };

    try {
      // Use our instance method with the FULL products URL
      final response = await get(_productsUrl, queryParameters: queryParams);

      // Handle both formats of API response (with or without a 'products' wrapper)
      List<dynamic> productsList;
      if (response.data is List) {
        productsList = response.data;
      } else if (response.data is Map &&
          response.data.containsKey('products')) {
        productsList = response.data['products'] as List;
      } else {
        throw Exception('Unexpected API response format');
      }

      try {
        final products =
            productsList.map((product) => Product.fromJson(product)).toList();

        // Save to cache using the unified CacheService
        if (useCache) {
          await CacheService.set(cacheKey, {
            'products': productsList,
          }, expiration: _cacheExpiration);
        }

        return products;
      } catch (e) {
        throw Exception('Failed to parse products: $e');
      }
    } catch (e) {
      // If network request fails but we have cached data and fallbackToCache is true
      if (fallbackToCache) {
        // Try to get expired cache data as fallback
        final expiredCachedProducts = await CacheService.get<List<Product>>(
          cacheKey,
          fromJson:
              (json) =>
                  (json['products'] as List)
                      .map((item) => Product.fromJson(item))
                      .toList(),
          ignoreExpiration: true, // This will ignore expiration
        );

        if (expiredCachedProducts != null) {
          return expiredCachedProducts;
        }
      }

      // Mock data for UI testing in case of network errors (can be removed in production)
      if (e is DioException && e.type == DioExceptionType.connectionError) {
        return _getMockProducts();
      }

      throw Exception('Failed to load products: $e');
    }
  }

  /// Method to get a single product by ID with caching
  Future<Product> getProductById(
    String id, {
    bool useCache = true,
    bool fallbackToCache = true,
  }) async {
    final cacheKey = '${_cacheKeyPrefix}product_$id';

    // Try to get data from cache using the unified CacheService
    Product? cachedProduct;
    if (useCache) {
      cachedProduct = await CacheService.get<Product>(
        cacheKey,
        fromJson: Product.fromJson,
      );

      if (cachedProduct != null) {
        return cachedProduct;
      }
    }

    final productUrl = '$_productsUrl/$id';

    try {
      // Use our instance method with the FULL product URL
      final response = await get(productUrl);

      try {
        final product = Product.fromJson(response.data);

        // Save to cache using the unified CacheService
        if (useCache) {
          await CacheService.set(
            cacheKey,
            response.data,
            expiration: _cacheExpiration,
          );
        }

        return product;
      } catch (e) {
        throw Exception('Failed to parse product: $e');
      }
    } catch (e) {
      // If network request fails but we have cached data and fallbackToCache is true
      if (fallbackToCache && cachedProduct == null) {
        // Try to get expired cache data as fallback
        final expiredCachedProduct = await CacheService.get<Product>(
          cacheKey,
          fromJson: Product.fromJson,
          ignoreExpiration: true, // This will ignore expiration
        );

        if (expiredCachedProduct != null) {
          return expiredCachedProduct;
        }
      }

      throw Exception('Failed to load product: $e');
    }
  }

  /// Clear product cache
  Future<void> clearCache() async {
    try {
      await CacheService.clearWithPrefix(_cacheKeyPrefix);
    } catch (e) {
      // Silently handle cache clearing errors
    }
  }

  // Helper method to generate mock products for extreme fallback
  List<Product> _getMockProducts() {
    final mockProducts = [
      'Electronics T-Shirt',
      'Fashion Sneakers',
      'Wireless Headphones',
      'Cotton Hoodie',
      'Smart Watch',
      'Denim Jeans',
      'Coffee Mug',
      'Laptop Bag',
      'Phone Case',
      'Water Bottle',
    ];

    // Try to get categories from server, fall back to hardcoded if needed
    List<String> categories = ['Electronics', 'Fashion', 'Accessories', 'Home'];

    // Note: In a complete implementation, you would fetch categories from server here
    // For mock data this is acceptable as it's only used when server is completely unavailable

    return List.generate(
      10,
      (index) => Product(
        id: 'mock-${index + 1}',
        name: mockProducts[index],
        description:
            'This is a locally generated mock product for offline use. Features and availability may vary when connected.',
        price: (19.99 + index * 5).toDouble(),
        category: categories[index % categories.length],
        brand: 'Zemen',
        rating: 4.0 + (index % 2) * 0.5, // Varies between 4.0 and 4.5
        numReviews: 10 + index * 2,
        countInStock: 100 - index * 5,
        images: [], // Still empty for offline mode
        colors: index % 2 == 0 ? ['Black', 'White'] : ['Blue', 'Red'],
        material: index % 3 == 0 ? 'Cotton' : 'Polyester',
        discount: index % 3 == 0 ? 15 : 0,
        specifications: ['Mock Specification 1', 'Mock Specification 2'],
        reviews: [],
        thumbnailUrl: null,
        isNew: index < 3, // First 3 items are new
        status: 'approved', // Approved so buyers can see them
        sellerId: null, // No specific seller for mock data
        rejectionReason: null,
      ),
    );
  }

  // Navigation-specific API methods

  /// Get complete navigation structure from server
  Future<Map<String, dynamic>> getNavigationStructure({
    bool useCache = true,
  }) async {
    const cacheKey = 'navigation_structure';

    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedData = await CacheService.get<Map<String, dynamic>>(
        cacheKey,
        fromJson: (json) => json,
        logExpiration: false,
      );

      if (cachedData != null) {
        return cachedData;
      }
    }

    try {
      final response = await get(ApiConfig.navigationUrl);

      if (response.statusCode == 200 && response.data['success'] == true) {
        final navigationData = response.data['data'] as Map<String, dynamic>;

        // Cache the data
        await CacheService.set(
          cacheKey,
          navigationData,
          expiration: _cacheExpiration,
        );

        return navigationData;
      } else {
        throw Exception(
          'Failed to load navigation structure: ${response.data['message']}',
        );
      }
    } catch (e) {
      throw Exception('Network error while fetching navigation: $e');
    }
  }

  /// Get all available brands from server
  Future<List<String>> getBrands({bool useCache = true}) async {
    const cacheKey = 'navigation_brands';
    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedBrands = await CacheService.get<List<String>>(
        cacheKey,
        fromJson: (json) => List<String>.from(json as List),
        logExpiration: false,
      );

      if (cachedBrands != null) {
        return cachedBrands;
      }
    }

    try {
      final response = await get('${ApiConfig.navigationUrl}/brands');

      if (response.statusCode == 200 && response.data['success'] == true) {
        final brands = List<String>.from(response.data['data']);

        // Cache the data
        await CacheService.set(cacheKey, brands, expiration: _cacheExpiration);

        return brands;
      } else {
        throw Exception('Failed to load brands: ${response.data['message']}');
      }
    } catch (e) {
      throw Exception('Network error while fetching brands: $e');
    }
  }

  /// Search navigation items from server
  Future<List<Map<String, dynamic>>> searchNavigation(
    String query, {
    String? brand,
    int limit = 20,
    bool useCache = false, // Search results typically shouldn't be cached
  }) async {
    if (query.isEmpty) return [];

    final queryParams = {
      'q': query,
      'limit': limit.toString(),
      if (brand != null) 'brand': brand,
    };

    try {
      final response = await get(
        '${ApiConfig.navigationUrl}/search',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return List<Map<String, dynamic>>.from(response.data['data']);
      } else {
        throw Exception(
          'Failed to search navigation: ${response.data['message']}',
        );
      }
    } catch (e) {
      throw Exception('Network error while searching navigation: $e');
    }
  }

  /// Get navigation data for a specific primary category (brand)
  Future<Map<String, dynamic>> getPrimaryCategoryNavigation(
    String primaryCategory, {
    bool useCache = true,
  }) async {
    final cacheKey = 'navigation_primary_$primaryCategory';

    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedData = await CacheService.get<Map<String, dynamic>>(
        cacheKey,
        fromJson: (json) => json,
        logExpiration: false,
      );

      if (cachedData != null) {
        return cachedData;
      }
    }

    try {
      final response = await get('${ApiConfig.navigationUrl}/$primaryCategory');

      if (response.statusCode == 200 && response.data['success'] == true) {
        final navigationData = response.data['data'] as Map<String, dynamic>;

        // Cache the data
        await CacheService.set(
          cacheKey,
          navigationData,
          expiration: _cacheExpiration,
        );

        return navigationData;
      } else {
        throw Exception(
          'Failed to load primary category navigation: ${response.data['message']}',
        );
      }
    } catch (e) {
      throw Exception(
        'Network error while fetching primary category navigation: $e',
      );
    }
  }

  /// Get navigation data for a specific secondary category
  Future<Map<String, dynamic>> getSecondaryCategoryNavigation(
    String primaryCategory,
    String secondaryCategory, {
    bool useCache = true,
  }) async {
    final cacheKey =
        'navigation_secondary_${primaryCategory}_$secondaryCategory';

    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedData = await CacheService.get<Map<String, dynamic>>(
        cacheKey,
        fromJson: (json) => json,
        logExpiration: false,
      );

      if (cachedData != null) {
        return cachedData;
      }
    }

    try {
      final response = await get(
        '${ApiConfig.navigationUrl}/$primaryCategory/$secondaryCategory',
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final navigationData = response.data['data'] as Map<String, dynamic>;

        // Cache the data
        await CacheService.set(
          cacheKey,
          navigationData,
          expiration: _cacheExpiration,
        );

        return navigationData;
      } else {
        throw Exception(
          'Failed to load secondary category navigation: ${response.data['message']}',
        );
      }
    } catch (e) {
      throw Exception(
        'Network error while fetching secondary category navigation: $e',
      );
    }
  }

  /// Get navigation data for a specific tertiary category
  Future<Map<String, dynamic>> getTertiaryCategoryNavigation(
    String primaryCategory,
    String secondaryCategory,
    String tertiaryCategory, {
    bool useCache = true,
  }) async {
    final cacheKey =
        'navigation_tertiary_${primaryCategory}_${secondaryCategory}_$tertiaryCategory';

    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedData = await CacheService.get<Map<String, dynamic>>(
        cacheKey,
        fromJson: (json) => json,
        logExpiration: false,
      );

      if (cachedData != null) {
        return cachedData;
      }
    }

    try {
      final response = await get(
        '${ApiConfig.navigationUrl}/$primaryCategory/$secondaryCategory/$tertiaryCategory',
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final navigationData = response.data['data'] as Map<String, dynamic>;

        // Cache the data
        await CacheService.set(
          cacheKey,
          navigationData,
          expiration: _cacheExpiration,
        );

        return navigationData;
      } else {
        throw Exception(
          'Failed to load tertiary category navigation: ${response.data['message']}',
        );
      }
    } catch (e) {
      throw Exception(
        'Network error while fetching tertiary category navigation: $e',
      );
    }
  }

  /// Get sitemap data for SEO purposes
  Future<List<Map<String, dynamic>>> getSitemap({bool useCache = true}) async {
    const cacheKey = 'navigation_sitemap';

    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedData = await CacheService.get<List<Map<String, dynamic>>>(
        cacheKey,
        fromJson: (json) => List<Map<String, dynamic>>.from(json as List),
        logExpiration: false,
      );

      if (cachedData != null) {
        return cachedData;
      }
    }

    try {
      final response = await get('${ApiConfig.navigationUrl}/sitemap');

      if (response.statusCode == 200 && response.data['success'] == true) {
        final sitemapData = List<Map<String, dynamic>>.from(
          response.data['data'],
        );

        // Cache the data
        await CacheService.set(
          cacheKey,
          sitemapData,
          expiration: _cacheExpiration,
        );

        return sitemapData;
      } else {
        throw Exception('Failed to load sitemap: ${response.data['message']}');
      }
    } catch (e) {
      throw Exception('Network error while fetching sitemap: $e');
    }
  }
}
