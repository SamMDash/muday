import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/utils/product_filter.dart';
import 'package:logger/logger.dart';
import 'package:zemen/constants/config.dart';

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

  /// Cache API response data
  Future<void> _cacheData(String url, Map<String, dynamic> data) async {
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
  Future<Map<String, dynamic>?> _getCachedData(String url) async {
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
}