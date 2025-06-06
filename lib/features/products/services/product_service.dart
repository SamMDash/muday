import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

final logger = Logger();

/// Unified ProductService for managing product-related operations
class ProductService {
  final String baseUrl;
  final int cacheExpiryMinutes;
  final http.Client _client;

  ProductService({
    String? baseUrl,
    this.cacheExpiryMinutes = 15,
    http.Client? client,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.apiUrl,
    _client = client ?? http.Client();

  /// Fetch all products from the API
  /// Optional [page] and [limit] parameters for pagination
  Future<List<Product>> getProducts({int page = 1, int limit = 20}) async {
    try {
      final uri = Uri.parse('$baseUrl/products').replace(
        queryParameters: {
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );
      
      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> productList = data['products'] ?? [];
        return productList.map((json) => Product.fromJson(json)).toList();
      } else {
        logger.e('Failed to load products: ${response.statusCode}');
        throw Exception('Failed to load products');
      }
    } catch (e) {
      logger.e('Exception in getProducts: $e');
      throw Exception('Failed to load products: $e');
    }
  }

  /// Fetch products with filtering, pagination, and caching
  Future<Map<String, dynamic>> fetchProducts({
    ProductFilter? filter,
    int page = 1,
    int limit = 20,
    bool useCache = true,
  }) async {
    try {
      final queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
        if (filter != null) ...filter.toQueryParameters(),
      };

      final uri = Uri.parse('$baseUrl/products').replace(queryParameters: queryParams);

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return cachedData;
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return data;
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching products: $e');
      rethrow;
    }
  }


  /// Fetch a single product by ID
  Future<Product> fetchProductById(String id, {bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/$id');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return Product.fromJson(cachedData);
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return Product.fromJson(data);
      } else {
        throw Exception('Failed to load product: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching product: $e');
      rethrow;
    }
  }

  /// Fetch featured products
  Future<List<Product>> fetchFeaturedProducts({int limit = 10}) async {
    final filter = ProductFilter(featuredOnly: true);
    final result = await fetchProducts(filter: filter, limit: limit);
    return (result['products'] as List).map((json) => Product.fromJson(json)).toList();
  }

  /// Fetch products on sale
  Future<List<Product>> fetchOnSaleProducts({int limit = 10}) async {
    final filter = ProductFilter(onSaleOnly: true);
    final result = await fetchProducts(filter: filter, limit: limit);
    return (result['products'] as List).map((json) => Product.fromJson(json)).toList();
  }

  /// Fetch products by category
  Future<List<Product>> fetchProductsByCategory(String categoryId, {int page = 1, int limit = 20}) async {
    final filter = ProductFilter(categoryIds: [categoryId]);
    final result = await fetchProducts(filter: filter, page: page, limit: limit);
    return (result['products'] as List).map((json) => Product.fromJson(json)).toList();
  }
  /// Search products with the given query and optional filters
  Future<List<Product>> searchProducts(
    String query, {
    String? category,
    String? brand,
    double? minPrice,
    double? maxPrice,
    bool useCache = true,
  }) async {
    try {
      final queryParameters = <String, String>{'q': query};
      
      if (category != null) queryParameters['category'] = category;
      if (brand != null) queryParameters['brand'] = brand;
      if (minPrice != null) queryParameters['minPrice'] = minPrice.toString();
      if (maxPrice != null) queryParameters['maxPrice'] = maxPrice.toString();
      
      final uri = Uri.parse('$baseUrl/products/search').replace(
        queryParameters: queryParameters
      );

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((json) => Product.fromJson(json)).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((json) => Product.fromJson(json)).toList();
      } else {
        logger.e('Failed to search products: ${response.statusCode}');
        throw Exception('Failed to search products');
      }
    } catch (e) {
      logger.e('Error searching products: $e');
      rethrow;
    }
  }

  /// Get product search suggestions based on partial query
  Future<List<String>> getSearchSuggestions(String query, {bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/search-suggestions').replace(
        queryParameters: {'q': query}
      );

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item is String ? item : item['name'] as String).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        
        // Handle both formats: list of strings or list of objects with 'name' property
        return (data as List).map<String>((item) {
          if (item is String) {
            return item;
          } else if (item is Map) {
            return item['name']?.toString() ?? '';
          } else {
            logger.w('Unexpected search suggestion format: $item');
            return item.toString();
          }
        }).toList();
      } else {
        logger.e('Failed to get search suggestions: ${response.statusCode}');
        throw Exception('Failed to get search suggestions');
      }
    } catch (e) {
      logger.e('Error getting search suggestions: $e');
      rethrow;
    }
  }

  /// Get all available categories
  Future<List<String>> getCategories({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/categories');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load categories: ${response.statusCode}');
        throw Exception('Failed to load categories');
      }
    } catch (e) {
      logger.e('Error fetching categories: $e');
      rethrow;
    }
  }

  /// Get all available brands
  Future<List<String>> getBrands({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/brands');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load brands: ${response.statusCode}');
        throw Exception('Failed to load brands');
      }
    } catch (e) {
      logger.e('Error fetching brands: $e');
      rethrow;
    }
  }

  /// Get all available sizes
  Future<List<String>> getSizes({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/sizes');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load sizes: ${response.statusCode}');
        throw Exception('Failed to load sizes');
      }
    } catch (e) {
      logger.e('Error fetching sizes: $e');
      rethrow;
    }
  }

  /// Get all available colors
  Future<List<String>> getColors({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/colors');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load colors: ${response.statusCode}');
        throw Exception('Failed to load colors');
      }
    } catch (e) {
      logger.e('Error fetching colors: $e');
      rethrow;
    }
  }

  /// Get all available materials
  Future<List<String>> getMaterials({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/materials');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load materials: ${response.statusCode}');
        throw Exception('Failed to load materials');
      }
    } catch (e) {
      logger.e('Error fetching materials: $e');
      rethrow;
    }
  }

  /// Get comprehensive product options for sellers
  Future<Map<String, dynamic>> getProductOptions({bool useCache = true}) async {
    try {
      final headers = await _getAuthHeaders();
      final uri = Uri.parse('$baseUrl/products/options');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return cachedData;
        }
      }

      final response = await _client.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return data;
      } else {
        logger.e('Failed to load product options: ${response.statusCode}');
        throw Exception('Failed to load product options');
      }
    } catch (e) {
      logger.e('Error fetching product options: $e');
      rethrow;
    }
  }

  /// Get products with the given filter - convenience method
  Future<List<Product>> getProductsWithFilter(ProductFilter filter, {int page = 1, int limit = 20}) async {
    final result = await fetchProducts(filter: filter, page: page, limit: limit);
    return (result['products'] as List).map((json) => Product.fromJson(json)).toList();
  }

  /// Post a review for a product
  Future<void> postReview(String productId, String reviewText, int rating) async {
    try {
      final uri = Uri.parse('$baseUrl/products/$productId/reviews');
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'reviewText': reviewText, 'rating': rating}),
      );

      if (response.statusCode != 201) {
        throw Exception('Failed to post review: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error posting review: $e');
      rethrow;
    }
  }

  /// Update product approval status
  Future<Product> updateProductStatus(String productId, String status, [String? rejectionReason]) async {
    try {
      final headers = await _getAuthHeaders();
      final body = {
        'status': status,
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      };
      
      final response = await _client.put(
        Uri.parse('$baseUrl/products/$productId/status'),
        headers: headers,
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        return Product.fromJson(json.decode(response.body));
      } else {
        logger.e('Failed to update product status: ${response.statusCode}');
        throw Exception('Failed to update product status: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error updating product status: $e');
      throw Exception('Failed to update product status: $e');
    }
  }
    /// Get auth headers for requests
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await TokenStorage.getAccessToken();
    
    if (token == null) {
      throw Exception('Not authenticated');
    }
    
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Cache API response data
  Future<void> _cacheData(String url, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheEntry = {
        'data': data,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      await prefs.setString('product_cache_${url.hashCode}', json.encode(cacheEntry));
    } catch (e) {
      logger.e('Error caching data: $e');
    }
  }

  /// Retrieve cached API response data
  Future<dynamic> _getCachedData(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'product_cache_${url.hashCode}';
      final cachedJson = prefs.getString(cacheKey);

      if (cachedJson == null) return null;

      final cacheEntry = json.decode(cachedJson);
      final timestamp = cacheEntry['timestamp'];
      final data = cacheEntry['data'];

      final cacheAgeMinutes = (DateTime.now().millisecondsSinceEpoch - timestamp) / (60 * 1000);
      if (cacheAgeMinutes <= cacheExpiryMinutes) {
        return data;
      } else {
        await prefs.remove(cacheKey);
        return null;
      }
    } catch (e) {
      logger.e('Error retrieving cached data: $e');
      return null;
    }
  }

  /// Dispose resources
  void dispose() {
    _client.close();
  }

  /// Get the hierarchical category structure (Fashion Nova style)
  Future<Map<String, dynamic>> getHierarchicalCategories({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/hierarchical-categories');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return cachedData as Map<String, dynamic>;
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return data;
      } else {
        logger.e('Failed to load hierarchical categories: ${response.statusCode}');
        throw Exception('Failed to load hierarchical categories');
      }
    } catch (e) {
      logger.e('Error fetching hierarchical categories: $e');
      rethrow;
    }
  }

  /// Get all available main categories
  Future<List<String>> getMainCategories({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/main-categories');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load main categories: ${response.statusCode}');
        throw Exception('Failed to load main categories');
      }
    } catch (e) {
      logger.e('Error fetching main categories: $e');
      rethrow;
    }
  }

  /// Get all available sub categories, optionally filtered by main category
  Future<List<String>> getSubCategories({String? mainCategory, bool useCache = true}) async {
    try {
      final queryParams = <String, String>{};
      if (mainCategory != null && mainCategory.isNotEmpty) {
        queryParams['mainCategory'] = mainCategory;
      }
      
      final uri = Uri.parse('$baseUrl/products/sub-categories').replace(
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load sub categories: ${response.statusCode}');
        throw Exception('Failed to load sub categories');
      }
    } catch (e) {
      logger.e('Error fetching sub categories: $e');
      rethrow;
    }
  }

  /// Get all available sections, optionally filtered by main and sub category
  Future<List<String>> getSections({
    String? mainCategory, 
    String? subCategory, 
    bool useCache = true
  }) async {
    try {
      final queryParams = <String, String>{};
      if (mainCategory != null && mainCategory.isNotEmpty) {
        queryParams['mainCategory'] = mainCategory;
      }
      if (subCategory != null && subCategory.isNotEmpty) {
        queryParams['subCategory'] = subCategory;
      }
      
      final uri = Uri.parse('$baseUrl/products/sections').replace(
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load sections: ${response.statusCode}');
        throw Exception('Failed to load sections');
      }
    } catch (e) {
      logger.e('Error fetching sections: $e');
      rethrow;
    }
  }

  /// Get all available styles
  Future<List<String>> getStyles({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/styles');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load styles: ${response.statusCode}');
        throw Exception('Failed to load styles');
      }
    } catch (e) {
      logger.e('Error fetching styles: $e');
      rethrow;
    }
  }

  /// Get all available occasions
  Future<List<String>> getOccasions({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/occasions');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load occasions: ${response.statusCode}');
        throw Exception('Failed to load occasions');
      }
    } catch (e) {
      logger.e('Error fetching occasions: $e');
      rethrow;
    }
  }

  /// Get all available tags
  Future<List<String>> getTags({bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/tags');

      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return (cachedData as List).map((item) => item.toString()).toList();
        }
      }

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        return (data as List).map((item) => item.toString()).toList();
      } else {
        logger.e('Failed to load tags: ${response.statusCode}');
        throw Exception('Failed to load tags');
      }
    } catch (e) {
      logger.e('Error fetching tags: $e');
      rethrow;
    }
  }
}