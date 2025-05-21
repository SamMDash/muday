import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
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
  static final Logger _logger = Logger();
  
  // Cache expiration time - 1 hour (using CacheService default)
  static const Duration _cacheExpiration = CacheService.defaultExpiration;
  
  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
      receiveTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
      validateStatus: (status) {
        return status! < 500; // Accept all non-500 status codes
      }
    ));
    
    // Add logging interceptor in development mode
    if (ApiConfig.enableLogging) {
      _dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
      ));
    }
    
    // Add authentication interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add authorization header if available
        final headers = await TokenStorage.getAuthHeaders();
        options.headers.addAll(headers);
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Handle 401 errors (token expired)
        if (error.response?.statusCode == 401) {
          debugPrint('Token expired, attempting to refresh...');
          // This would be handled by the auth service
        }
        return handler.next(error);
      }
    ));
  }
  
  /// Perform a GET request
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('GET error: $e');
      rethrow;
    }
  }
  
  /// Perform a POST request
  Future<Response> post(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.post(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('POST error: $e');
      rethrow;
    }
  }
  
  /// Perform a PUT request
  Future<Response> put(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.put(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('PUT error: $e');
      rethrow;
    }
  }
  
  /// Perform a DELETE request
  Future<Response> delete(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.delete(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('DELETE error: $e');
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
    final cacheKey = '${_cacheKeyPrefix}page=${page}_limit=${limit}_keyword=${keyword}_category=${category}_sortBy=$sortBy';
    
    // Try to get data from cache if useCache is true
    List<Product>? cachedProducts;
    if (useCache) {
      cachedProducts = await CacheService.get<List<Product>>(
        cacheKey,
        fromJson: (json) => (json['products'] as List)
            .map((item) => Product.fromJson(item))
            .toList(),
        logExpiration: false,  // Reduce console noise
      );
      
      if (cachedProducts != null) {
        _logger.d('Retrieved products from cache for key: $cacheKey');
        return cachedProducts;
      }
    }
    
    // Build query parameters
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (keyword.isNotEmpty) 'keyword': keyword,
      if (category.isNotEmpty) 'category': category,
      if (sortBy.isNotEmpty) 'sortBy': sortBy,
    };
    
    _logger.d('Fetching products with params: $queryParams from URL: $_productsUrl');
    
    try {
      // Use our instance method with the FULL products URL
      final response = await get(_productsUrl, queryParameters: queryParams);
      
      // Handle both formats of API response (with or without a 'products' wrapper)
      List<dynamic> productsList;
      if (response.data is List) {
        _logger.d('Response is a direct List of ${response.data.length} products');
        productsList = response.data;
      } else if (response.data is Map && response.data.containsKey('products')) {
        _logger.d('Response is a Map with a products key');
        productsList = response.data['products'] as List;
      } else {
        _logger.e('Unexpected response format: ${response.data.runtimeType}');
        throw Exception('Unexpected API response format');
      }
      
      try {
        final products = productsList.map((product) => Product.fromJson(product)).toList();
        _logger.d('Successfully parsed ${products.length} products');
        
        // Save to cache using the unified CacheService
        if (useCache) {
          await CacheService.set(
            cacheKey,
            {'products': productsList},
            expiration: _cacheExpiration,
          );
        }
        
        return products;
      } catch (e) {
        _logger.e('Error parsing products: $e');
        throw Exception('Failed to parse products: $e');
      }
    } catch (e) {
      _logger.e('Failed to load products: $e');
      
      // If network request fails but we have cached data and fallbackToCache is true
      if (fallbackToCache && cachedProducts == null) {
        // Try to get expired cache data as fallback
        final expiredCachedProducts = await CacheService.get<List<Product>>(
          cacheKey,
          fromJson: (json) => (json['products'] as List)
              .map((item) => Product.fromJson(item))
              .toList(),
          ignoreExpiration: true,  // This will ignore expiration
        );
        
        if (expiredCachedProducts != null) {
          _logger.w('Using expired cache as fallback for products');
          return expiredCachedProducts;
        }
      }
      
      // Mock data for UI testing in case of network errors (can be removed in production)
      if (e is DioException && e.type == DioExceptionType.connectionError) {
        _logger.w('Returning mock products for network error');
        return _getMockProducts();
      }
      
      throw Exception('Failed to load products: $e');
    }
  }
  
  /// Method to get a single product by ID with caching
  Future<Product> getProductById(String id, {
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
        _logger.d('Retrieved product from cache for ID: $id');
        return cachedProduct;
      }
    }
    
    final productUrl = '$_productsUrl/$id';
    _logger.d('Fetching product with ID: $id from URL: $productUrl');
    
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
        _logger.e('Error parsing product: $e');
        throw Exception('Failed to parse product: $e');
      }
    } catch (e) {
      _logger.e('Failed to load product: $e');
      
      // If network request fails but we have cached data and fallbackToCache is true
      if (fallbackToCache && cachedProduct == null) {
        // Try to get expired cache data as fallback
        final expiredCachedProduct = await CacheService.get<Product>(
          cacheKey,
          fromJson: Product.fromJson,
          ignoreExpiration: true,  // This will ignore expiration
        );
        
        if (expiredCachedProduct != null) {
          _logger.w('Using expired cache as fallback for product $id');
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
      _logger.d('Product cache cleared');
    } catch (e) {
      _logger.e('Error clearing product cache: $e');
    }
  }
  
  // Helper method to generate mock products for extreme fallback
  List<Product> _getMockProducts() {
    return List.generate(
      10,
      (index) => Product(
        id: 'mock-${index + 1}',
        name: 'Mock Product ${index + 1}',
        description: 'This is a locally generated mock product for offline use',
        price: (19.99 + index).toDouble(),
        category: 'Mock',
        brand: 'Zemen',
        rating: 4.5,
        numReviews: 10,
        countInStock: 100,
        images: [],
        color: ['Black', 'White'],
        material: 'Cotton',
        discount: index % 3 == 0 ? 15 : 0,
        specifications: ['Mock Specification 1', 'Mock Specification 2'],
        reviews: [],
        isFeatured: index < 3, // First 3 items are featured
        isNew: index < 3, // Add isNew parameter
      ),
    );
  }
}