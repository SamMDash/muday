import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:zemen/utils/product_filter.dart';
import 'package:zemen/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for fetching and managing product data from the API
class ProductService {
  /// Base API URL for product endpoints
  final String baseUrl;
  
  /// Cache expiration time (in minutes)
  final int cacheExpiryMinutes;

  /// HTTP client for API requests
  final http.Client _client;

  /// Constructor with default values
  ProductService({
    this.baseUrl = 'https://api.zemen.com/api/v1',
    this.cacheExpiryMinutes = 15,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Fetch products with optional filtering, pagination, and caching
  Future<Map<String, dynamic>> fetchProducts({
    ProductFilter? filter,
    int page = 1,
    int limit = 20,
    bool useCache = true,
  }) async {
    try {
      // Build query parameters
      final Map<String, dynamic> queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
      };

      // Add filter parameters if provided
      if (filter != null) {
        queryParams.addAll(filter.toQueryParameters());
      }

      // Create URL with query parameters
      final uri = Uri.parse('$baseUrl/products').replace(
        queryParameters: queryParams,
      );

      // Try to get cached response if useCache is true
      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return cachedData;
        }
      }

      // Make API request
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      // Check for successful response
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        
        // Cache the response
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        
        return data;
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching products: $e');
    }
  }

  /// Get a single product by ID with optional caching
  Future<Product> fetchProductById(String id, {bool useCache = true}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/$id');

      // Try to get cached response if useCache is true
      if (useCache) {
        final cachedData = await _getCachedData(uri.toString());
        if (cachedData != null) {
          return Product.fromJson(cachedData);
        }
      }

      // Make API request
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      // Check for successful response
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Cache the response
        if (useCache) {
          await _cacheData(uri.toString(), data);
        }
        
        return Product.fromJson(data);
      } else {
        throw Exception('Failed to load product: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching product: $e');
    }
  }

  /// Get featured products
  Future<List<Product>> fetchFeaturedProducts({int limit = 10}) async {
    final filter = ProductFilter(featuredOnly: true);
    final result = await fetchProducts(filter: filter, limit: limit);
    
    // Extract products from the response
    final List<dynamic> productsJson = result['products'];
    return productsJson.map((json) => Product.fromJson(json)).toList();
  }

  /// Get products on sale
  Future<List<Product>> fetchOnSaleProducts({int limit = 10}) async {
    final filter = ProductFilter(onSaleOnly: true);
    final result = await fetchProducts(filter: filter, limit: limit);
    
    // Extract products from the response
    final List<dynamic> productsJson = result['products'];
    return productsJson.map((json) => Product.fromJson(json)).toList();
  }

  /// Get products by category
  Future<List<Product>> fetchProductsByCategory(String categoryId, {int page = 1, int limit = 20}) async {
    final filter = ProductFilter(categoryIds: [categoryId]);
    final result = await fetchProducts(filter: filter, page: page, limit: limit);
    
    // Extract products from the response
    final List<dynamic> productsJson = result['products'];
    return productsJson.map((json) => Product.fromJson(json)).toList();
  }

  /// Search products by keyword
  Future<List<Product>> searchProducts(String keyword, {int page = 1, int limit = 20}) async {
    final filter = ProductFilter(searchQuery: keyword);
    final result = await fetchProducts(filter: filter, page: page, limit: limit);
    
    // Extract products from the response
    final List<dynamic> productsJson = result['products'];
    return productsJson.map((json) => Product.fromJson(json)).toList();
  }

  /// Get related products for a given product
  Future<List<Product>> fetchRelatedProducts(String productId, {int limit = 8}) async {
    try {
      final uri = Uri.parse('$baseUrl/products/$productId/related').replace(
        queryParameters: {'limit': limit.toString()},
      );

      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> productsJson = data['products'];
        return productsJson.map((json) => Product.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load related products: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching related products: $e');
    }
  }

  /// Get recently viewed products (stored locally)
  Future<List<Product>> getRecentlyViewedProducts({int limit = 10}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? recentlyViewedJson = prefs.getString('recently_viewed_products');
      
      if (recentlyViewedJson == null) {
        return [];
      }
      
      final List<dynamic> recentlyViewedIds = json.decode(recentlyViewedJson);
      final List<Product> products = [];
      
      // Fetch each product by ID
      for (String id in recentlyViewedIds.take(limit)) {
        try {
          final product = await fetchProductById(id);
          products.add(product);
        } catch (e) {
          // Skip products that fail to load
          continue;
        }
      }
      
      return products;
    } catch (e) {
      return [];
    }
  }

  /// Add a product to recently viewed
  Future<void> addToRecentlyViewed(String productId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? recentlyViewedJson = prefs.getString('recently_viewed_products');
      
      List<String> recentlyViewedIds = [];
      
      if (recentlyViewedJson != null) {
        recentlyViewedIds = List<String>.from(json.decode(recentlyViewedJson));
      }
      
      // Remove the product if it already exists in the list
      recentlyViewedIds.remove(productId);
      
      // Add the product at the beginning of the list
      recentlyViewedIds.insert(0, productId);
      
      // Keep only the last 50 products
      if (recentlyViewedIds.length > 50) {
        recentlyViewedIds = recentlyViewedIds.sublist(0, 50);
      }
      
      // Save the updated list
      await prefs.setString('recently_viewed_products', json.encode(recentlyViewedIds));
    } catch (e) {
      // Ignore errors saving recently viewed products
    }
  }

  /// Clear the product cache
  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    
    for (String key in keys) {
      if (key.startsWith('product_cache_')) {
        await prefs.remove(key);
      }
    }
  }

  /// Private method to cache API response data
  Future<void> _cacheData(String url, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Create cache entry with data and timestamp
      final cacheEntry = {
        'data': data,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      
      // Save to cache using URL as key (with prefix to avoid conflicts)
      final cacheKey = 'product_cache_${url.hashCode}';
      await prefs.setString(cacheKey, json.encode(cacheEntry));
    } catch (e) {
      // Silently fail if caching doesn't work
    }
  }

  /// Private method to get cached API response data
  Future<Map<String, dynamic>?> _getCachedData(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'product_cache_${url.hashCode}';
      final String? cachedJson = prefs.getString(cacheKey);
      
      if (cachedJson == null) {
        return null;
      }
      
      final Map<String, dynamic> cacheEntry = json.decode(cachedJson);
      final int timestamp = cacheEntry['timestamp'];
      final Map<String, dynamic> data = cacheEntry['data'];
      
      // Check if cache is still valid
      final cacheAgeMinutes = (DateTime.now().millisecondsSinceEpoch - timestamp) / (60 * 1000);
      
      if (cacheAgeMinutes <= cacheExpiryMinutes) {
        return data;
      } else {
        // Cache expired, remove it
        await prefs.remove(cacheKey);
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  /// Close the HTTP client when done
  void dispose() {
    _client.close();
  }
}