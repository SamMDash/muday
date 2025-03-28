import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../filter/product_filter.dart';
import 'package:flutter/foundation.dart';

/// Service class for fetching products with filtering and pagination
class ProductService {
  final String baseUrl;
  final http.Client _client = http.Client();
  
  // Cache management
  final Map<String, _CachedProductResponse> _cache = {};
  final Duration _cacheDuration = const Duration(minutes: 15);
  
  // Pagination
  static const int defaultPageSize = 20;
  
  ProductService({required this.baseUrl});
  
  /// Fetches products with filtering and pagination support
  Future<ProductResponse> getProducts({
    required ProductFilter filter,
    int page = 1,
    int pageSize = defaultPageSize,
  }) async {
    try {
      // Build request parameters including pagination
      final Map<String, dynamic> queryParams = {
        ...filter.filterParams,
        'page': page.toString(),
        'limit': pageSize.toString(),
      };
      
      // Check cache first
      final cacheKey = _generateCacheKey(queryParams);
      final cachedResponse = _getFromCache(cacheKey);
      
      if (cachedResponse != null) {
        return cachedResponse.response;
      }
      
      // Make API request if not cached or cache expired
      final uri = Uri.parse('$baseUrl/api/products').replace(
        queryParameters: queryParams.map((key, value) => MapEntry(key, value.toString())),
      );
      
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        
        // Parse response
        final productResponse = ProductResponse.fromJson(jsonResponse);
        
        // Cache the response
        _addToCache(cacheKey, productResponse);
        
        return productResponse;
      } else if (response.statusCode == 404) {
        return ProductResponse(
          products: [],
          totalProducts: 0,
          currentPage: page,
          totalPages: 0,
        );
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      rethrow;
    }
  }
  
  /// Get product details by ID
  Future<Product> getProductById(String productId) async {
    try {
      // Check cache first
      final cacheKey = 'product_$productId';
      final cachedProduct = _getFromCache(cacheKey);
      
      if (cachedProduct != null) {
        return cachedProduct.response.products.first;
      }
      
      final response = await _client.get(
        Uri.parse('$baseUrl/api/products/$productId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final product = Product.fromJson(jsonResponse);
        
        // Cache the product
        _addToCache(cacheKey, ProductResponse(
          products: [product],
          totalProducts: 1,
          currentPage: 1,
          totalPages: 1,
        ));
        
        return product;
      } else {
        throw Exception('Failed to load product details: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching product details: $e');
      rethrow;
    }
  }
  
  /// Get available categories for filtering
  Future<List<String>> getCategories() async {
    try {
      // Check cache first
      final cacheKey = 'categories';
      final cachedCategories = _getFromCache(cacheKey);
      
      if (cachedCategories != null) {
        return List<String>.from(json.decode(cachedCategories.response.rawJson)['categories']);
      }
      
      final response = await _client.get(
        Uri.parse('$baseUrl/api/products/categories'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final categories = List<String>.from(jsonResponse['categories']);
        
        // Cache the categories
        _addToCache(cacheKey, ProductResponse(
          products: [],
          totalProducts: 0,
          currentPage: 1,
          totalPages: 1,
          rawJson: response.body,
        ));
        
        return categories;
      } else {
        throw Exception('Failed to load categories: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      rethrow;
    }
  }
  
  /// Get available brands for filtering
  Future<List<String>> getBrands() async {
    try {
      // Check cache first
      final cacheKey = 'brands';
      final cachedBrands = _getFromCache(cacheKey);
      
      if (cachedBrands != null) {
        return List<String>.from(json.decode(cachedBrands.response.rawJson)['brands']);
      }
      
      final response = await _client.get(
        Uri.parse('$baseUrl/api/products/brands'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final brands = List<String>.from(jsonResponse['brands']);
        
        // Cache the brands
        _addToCache(cacheKey, ProductResponse(
          products: [],
          totalProducts: 0,
          currentPage: 1,
          totalPages: 1,
          rawJson: response.body,
        ));
        
        return brands;
      } else {
        throw Exception('Failed to load brands: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching brands: $e');
      rethrow;
    }
  }
  
  /// Get price range limits for filtering
  Future<RangeValues> getPriceRange() async {
    try {
      // Check cache first
      final cacheKey = 'price_range';
      final cachedPriceRange = _getFromCache(cacheKey);
      
      if (cachedPriceRange != null) {
        final data = json.decode(cachedPriceRange.response.rawJson);
        return RangeValues(
          data['minPrice'].toDouble(),
          data['maxPrice'].toDouble(),
        );
      }
      
      final response = await _client.get(
        Uri.parse('$baseUrl/api/products/price-range'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final minPrice = jsonResponse['minPrice'].toDouble();
        final maxPrice = jsonResponse['maxPrice'].toDouble();
        
        // Cache the price range
        _addToCache(cacheKey, ProductResponse(
          products: [],
          totalProducts: 0,
          currentPage: 1,
          totalPages: 1,
          rawJson: response.body,
        ));
        
        return RangeValues(minPrice, maxPrice);
      } else {
        // Default values if API fails
        return const RangeValues(0, 1000);
      }
    } catch (e) {
      debugPrint('Error fetching price range: $e');
      // Default values on error
      return const RangeValues(0, 1000);
    }
  }
  
  /// Clear all cached data
  void clearCache() {
    _cache.clear();
  }
  
  /// Add response to cache
  void _addToCache(String key, ProductResponse response) {
    _cache[key] = _CachedProductResponse(
      response: response,
      timestamp: DateTime.now(),
    );
  }
  
  /// Get response from cache if valid
  _CachedProductResponse? _getFromCache(String key) {
    final cachedResponse = _cache[key];
    
    if (cachedResponse != null) {
      final now = DateTime.now();
      if (now.difference(cachedResponse.timestamp) < _cacheDuration) {
        return cachedResponse;
      } else {
        // Remove expired cache
        _cache.remove(key);
      }
    }
    
    return null;
  }
  
  /// Generate a unique cache key for a query
  String _generateCacheKey(Map<String, dynamic> params) {
    final sortedKeys = params.keys.toList()..sort();
    final keyParts = sortedKeys.map((key) => '$key=${params[key]}');
    return keyParts.join('&');
  }
  
  /// Clean up resources
  void dispose() {
    _client.close();
  }
}

/// Model class for product response
class ProductResponse {
  final List<Product> products;
  final int totalProducts;
  final int currentPage;
  final int totalPages;
  final String rawJson;

  ProductResponse({
    required this.products,
    required this.totalProducts,
    required this.currentPage,
    required this.totalPages,
    this.rawJson = '',
  });

  factory ProductResponse.fromJson(Map<String, dynamic> json) {
    return ProductResponse(
      products: (json['products'] as List)
          .map((item) => Product.fromJson(item))
          .toList(),
      totalProducts: json['totalProducts'] ?? 0,
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      rawJson: jsonEncode(json),
    );
  }
}

/// Model class for a product
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final double rating;
  final int reviewCount;
  final String category;
  final String brand;
  final bool inStock;
  final bool onSale;
  final double? salePrice;
  final List<String>? imageUrls;
  final Map<String, dynamic>? attributes;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.category,
    required this.brand,
    required this.inStock,
    required this.onSale,
    this.salePrice,
    this.imageUrls,
    this.attributes,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      price: (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'],
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['reviewCount'] ?? 0,
      category: json['category'],
      brand: json['brand'],
      inStock: json['inStock'] ?? false,
      onSale: json['onSale'] ?? false,
      salePrice: (json['salePrice'] as num?)?.toDouble(),
      imageUrls: json['imageUrls'] != null
          ? List<String>.from(json['imageUrls'])
          : null,
      attributes: json['attributes'],
    );
  }
}

/// Class to hold cached responses with timestamps
class _CachedProductResponse {
  final ProductResponse response;
  final DateTime timestamp;

  _CachedProductResponse({
    required this.response,
    required this.timestamp,
  });
}