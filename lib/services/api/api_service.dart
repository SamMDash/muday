import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:zemen/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/constants/config.dart';

class ApiService {
  static final String _baseUrl = ApiConfig.productsUrl + '/';
  static const String _cacheKeyPrefix = 'product_cache_';
  
  // Cache expiration time - 1 hour
  static const int _cacheExpirationMinutes = 60;
  
  // Method to get products with pagination and caching
  static Future<List<Product>> getProducts({
    int page = 1, 
    int limit = 10, 
    String keyword = '',
    String category = '',
    String sortBy = '',
    bool useCache = true
  }) async {
    final cacheKey = '${_cacheKeyPrefix}page=${page}_limit=${limit}_keyword=${keyword}_category=${category}_sortBy=$sortBy';
    
    // Try to get data from cache if useCache is true
    if (useCache) {
      final cachedProducts = await _getCachedProducts(cacheKey);
      if (cachedProducts != null) {
        log('Retrieved products from cache for key: $cacheKey');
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
    
    final uri = Uri.parse(_baseUrl).replace(queryParameters: queryParams);
    log('API URL: $uri');
    
    final response = await http.get(uri);
    log('Status code: ${response.statusCode}');

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      log('Raw API Response: ${response.body}');
      
      // Handle both formats of API response (with or without a 'products' wrapper)
      List<dynamic> productsList;
      if (jsonResponse is List) {
        log('Response is a direct List of ${jsonResponse.length} products');
        productsList = jsonResponse;
      } else if (jsonResponse is Map && jsonResponse.containsKey('products')) {
        log('Response is a Map with a products key');
        productsList = jsonResponse['products'] as List;
      } else {
        log('ERROR: Unexpected response format: ${jsonResponse.runtimeType}');
        throw Exception('Unexpected API response format');
      }
      
      try {
        final products = productsList.map((product) => Product.fromJson(product)).toList();
        log('Successfully parsed ${products.length} products');
        
        // Save to cache
        if (useCache) {
          await _cacheProducts(cacheKey, productsList);
        }
        
        return products;
      } catch (e) {
        log('Error parsing products: $e');
        throw Exception('Failed to parse products: $e');
      }
    } else {
      log('Failed to load products: ${response.statusCode} - ${response.body}');
      throw Exception('Failed to load products: ${response.statusCode}');
    }
  }
  
  // Method to get a single product by ID with caching
  static Future<Product> getProductById(String id, {bool useCache = true}) async {
    final cacheKey = '${_cacheKeyPrefix}product_$id';
    
    // Try to get data from cache
    if (useCache) {
      final cachedProduct = await _getCachedProduct(cacheKey);
      if (cachedProduct != null) {
        log('Retrieved product from cache for ID: $id');
        return cachedProduct;
      }
    }
    
    final response = await http.get(Uri.parse('$_baseUrl$id'));
    log('API URL: $_baseUrl$id');
    log('Status code: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      log('Raw API Response: ${response.body}');
      
      try {
        final product = Product.fromJson(jsonResponse);
        
        // Save to cache
        if (useCache) {
          await _cacheProduct(cacheKey, jsonResponse);
        }
        
        return product;
      } catch (e) {
        log('Error parsing product: $e');
        throw Exception('Failed to parse product: $e');
      }
    } else {
      log('Failed to load product: ${response.statusCode} - ${response.body}');
      throw Exception('Failed to load product: ${response.statusCode}');
    }
  }
  
  // Cache products list
  static Future<void> _cacheProducts(String key, List<dynamic> products) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      
      // Store the data along with timestamp
      final cacheData = {
        'timestamp': now.millisecondsSinceEpoch,
        'products': products,
      };
      
      await prefs.setString(key, json.encode(cacheData));
      log('Products cached with key: $key');
    } catch (e) {
      log('Error caching products: $e');
    }
  }
  
  // Cache a single product
  static Future<void> _cacheProduct(String key, Map<String, dynamic> product) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      
      // Store the data along with timestamp
      final cacheData = {
        'timestamp': now.millisecondsSinceEpoch,
        'product': product,
      };
      
      await prefs.setString(key, json.encode(cacheData));
      log('Product cached with key: $key');
    } catch (e) {
      log('Error caching product: $e');
    }
  }
  
  // Get cached products
  static Future<List<Product>?> _getCachedProducts(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(key);
      
      if (cachedData != null) {
        final decodedData = json.decode(cachedData);
        final timestamp = decodedData['timestamp'] as int;
        final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        
        // Check if cache is expired
        final now = DateTime.now();
        if (now.difference(cachedTime).inMinutes < _cacheExpirationMinutes) {
          log('Cache hit for key: $key');
          
          final productsList = decodedData['products'] as List;
          return productsList.map((product) => Product.fromJson(product)).toList();
        } else {
          log('Cache expired for key: $key');
          return null;
        }
      }
    } catch (e) {
      log('Error retrieving cached products: $e');
    }
    
    return null;
  }
  
  // Get cached single product
  static Future<Product?> _getCachedProduct(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(key);
      
      if (cachedData != null) {
        final decodedData = json.decode(cachedData);
        final timestamp = decodedData['timestamp'] as int;
        final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        
        // Check if cache is expired
        final now = DateTime.now();
        if (now.difference(cachedTime).inMinutes < _cacheExpirationMinutes) {
          log('Cache hit for key: $key');
          
          final productData = decodedData['product'] as Map<String, dynamic>;
          return Product.fromJson(productData);
        } else {
          log('Cache expired for key: $key');
          return null;
        }
      }
    } catch (e) {
      log('Error retrieving cached product: $e');
    }
    
    return null;
  }
  
  // Clear cache
  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      for (final key in keys) {
        if (key.startsWith(_cacheKeyPrefix)) {
          await prefs.remove(key);
        }
      }
      
      log('Product cache cleared');
    } catch (e) {
      log('Error clearing cache: $e');
    }
  }
}