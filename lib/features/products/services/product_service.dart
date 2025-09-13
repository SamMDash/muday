import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/shared/services/navigation_service.dart';

final logger = AppLogger.getModuleLogger('ProductService');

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

  /// Search products with comprehensive parameters (for advanced search)
  Future<Map<String, dynamic>> searchProductsAdvanced(Map<String, dynamic> searchParams) async {
    try {
      // Convert all parameters to strings for the query
      final queryParameters = <String, String>{};
      searchParams.forEach((key, value) {
        if (value != null) {
          queryParameters[key] = value.toString();
        }
      });

      final uri = Uri.parse('$baseUrl/products/search').replace(
        queryParameters: queryParameters
      );

      final response = await _client.get(uri, headers: {'Content-Type': 'application/json'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Ensure we return the expected format
        if (data is Map<String, dynamic>) {
          return data;
        } else if (data is List) {
          // If server returns just a list, wrap it in the expected format
          return {
            'products': data,
            'total': data.length,
            'page': searchParams['page'] ?? 1,
            'limit': searchParams['limit'] ?? 20,
          };
        }
        return data;
      } else {
        logger.e('Failed to search products: ${response.statusCode}');
        throw Exception('Failed to search products: ${response.statusCode}');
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
        logger.w('Failed to load product options from main endpoint: ${response.statusCode}. Falling back to individual endpoints.');
        // Fallback to individual endpoints
        return await _getProductOptionsFallback(useCache: useCache);
      }
    } catch (e) {
      logger.w('Error fetching product options from main endpoint: $e. Falling back to individual endpoints.');
      // Fallback to individual endpoints
      return await _getProductOptionsFallback(useCache: useCache);
    }
  }
  /// Fallback method to get product options from individual endpoints
  Future<Map<String, dynamic>> _getProductOptionsFallback({bool useCache = true}) async {
    try {
      logger.i('Loading product options from individual endpoints...');
      
      // Use Future.wait to fetch all options concurrently for better performance
      final results = await Future.wait([
        getCategories(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch categories: $e');
          return _getDefaultCategories();
        }),
        getBrands(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch brands: $e');
          return _getDefaultBrands();
        }),
        getSizes(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch sizes: $e');
          return _getDefaultSizes();
        }),
        getColors(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch colors: $e');
          return _getDefaultColors();
        }),
        getMaterials(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch materials: $e');
          return _getDefaultMaterials();
        }),
        getMainCategories(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch main categories: $e');
          return _getDefaultMainCategories();
        }),
        getSubCategories(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch sub categories: $e');
          return _getDefaultSubCategories();
        }),
        getSections(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch sections: $e');
          return _getDefaultSections();
        }),
        getStyles(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch styles: $e');
          return _getDefaultStyles();
        }),
        getOccasions(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch occasions: $e');
          return _getDefaultOccasions();
        }),
        getTags(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch tags: $e');
          return _getDefaultTags();
        }),
        getHierarchicalCategories(useCache: useCache).catchError((e) {
          logger.w('Failed to fetch hierarchical categories: $e');
          return _getDefaultHierarchicalCategories();
        }),
      ]);

      final productOptions = {
        'categories': results[0],
        'brands': results[1],
        'sizes': results[2],
        'colors': results[3],
        'materials': results[4],
        'mainCategories': results[5],
        'subCategories': results[6],
        'sections': results[7],
        'styles': results[8],
        'occasions': results[9],
        'tags': results[10],
        'hierarchicalCategories': results[11],
      };

      // Cache the aggregated result
      if (useCache) {
        await _cacheData('product_options_fallback', productOptions);
      }

      logger.i('Successfully loaded product options from individual endpoints');
      return productOptions;
    } catch (e) {
      logger.e('Error in product options fallback: $e');
      // Return default empty options to prevent complete failure
      return _getDefaultProductOptions();
    }
  }

  /// Get default categories as fallback
  List<String> _getDefaultCategories() {
    return [
      'Men\'s Clothing',
      'Women\'s Clothing',
      'Children\'s Clothing',
      'Shoes',
      'Accessories',
      'Electronics',
      'Home & Garden',
      'Sports & Outdoors',
      'Beauty & Personal Care',
      'Books & Media',
      'Toys & Games',
      'Health & Wellness',
    ];
  }

  /// Get default brands as fallback
  List<String> _getDefaultBrands() {
    return [
      'Nike',
      'Adidas',
      'H&M',
      'Zara',
      'Uniqlo',
      'Gap',
      'Levi\'s',
      'Calvin Klein',
      'Tommy Hilfiger',
      'Puma',
      'Reebok',
      'Under Armour',
      'The North Face',
      'Patagonia',
      'Columbia',
      'Generic Brand',
      'Local Brand',
      'Other',
    ];
  }

  /// Get default sizes as fallback
  List<String> _getDefaultSizes() {
    return [
      'XXS',
      'XS',
      'S',
      'M',
      'L',
      'XL',
      'XXL',
      'XXXL',
      '28',
      '30',
      '32',
      '34',
      '36',
      '38',
      '40',
      '42',
      '44',
      '46',
      '48',
      '50',
      'One Size',
      'Free Size',
    ];
  }

  /// Get default colors as fallback
  List<String> _getDefaultColors() {
    return [
      'Black',
      'White',
      'Red',
      'Blue',
      'Green',
      'Yellow',
      'Orange',
      'Purple',
      'Pink',
      'Brown',
      'Gray',
      'Navy',
      'Beige',
      'Khaki',
      'Maroon',
      'Turquoise',
      'Lavender',
      'Gold',
      'Silver',
      'Multi-color',
    ];
  }

  /// Get default materials as fallback
  List<String> _getDefaultMaterials() {
    return [
      'Cotton',
      'Polyester',
      'Denim',
      'Leather',
      'Silk',
      'Wool',
      'Linen',
      'Spandex',
      'Nylon',
      'Rayon',
      'Cashmere',
      'Velvet',
      'Chiffon',
      'Satin',
      'Canvas',
      'Fleece',
      'Mesh',
      'Synthetic',
      'Blend',
      'Other',
    ];
  }

  /// Get default main categories as fallback
  List<String> _getDefaultMainCategories() {
    return [
      'Chiffon',
      'Habesha Kemis',
      'Leather',
      'Unisex',
    ];
  }

  /// Get default sub categories as fallback
  List<String> _getDefaultSubCategories() {
    return [
      'Clothing',
      'Shoes',
      'Accessories',
      'Bags',
      'Jewelry',
      'Watches',
      'Sunglasses',
      'Hats',
      'Belts',
      'Scarves',
    ];
  }

  /// Get default sections as fallback
  List<String> _getDefaultSections() {
    return [
      'Tops',
      'Bottoms',
      'Dresses',
      'Outerwear',
      'Underwear',
      'Sleepwear',
      'Activewear',
      'Swimwear',
      'Formal',
      'Casual',
    ];
  }

  /// Get default styles as fallback
  List<String> _getDefaultStyles() {
    return [
      'Casual',
      'Formal',
      'Business',
      'Sporty',
      'Trendy',
      'Classic',
      'Vintage',
      'Bohemian',
      'Minimalist',
      'Edgy',
      'Romantic',
      'Urban',
      'Preppy',
      'Gothic',
      'Hip Hop',
    ];
  }

  /// Get default occasions as fallback
  List<String> _getDefaultOccasions() {
    return [
      'Everyday',
      'Work',
      'Party',
      'Wedding',
      'Date Night',
      'Vacation',
      'Sports',
      'Gym',
      'Beach',
      'Shopping',
      'School',
      'Travel',
      'Festival',
      'Holiday',
      'Special Event',
    ];
  }
  /// Get default tags as fallback
  List<String> _getDefaultTags() {
    return [
      'new',
      'bestseller',
      'sale',
      'limited edition',
      'eco-friendly',
      'organic',
      'handmade',
      'imported',
      'local',
      'premium',
      'budget-friendly',
      'designer',
      'vintage',
      'seasonal',
    ];
  }

  /// Get default hierarchical categories as fallback
  Map<String, dynamic> _getDefaultHierarchicalCategories() {
    return {
      'Chiffon': {
        'Clothing': ['Shirts', 'Pants', 'Suits', 'Outerwear', 'Underwear'],
        'Shoes': ['Sneakers', 'Dress Shoes', 'Boots', 'Sandals'],
        'Accessories': ['Watches', 'Belts', 'Wallets', 'Ties'],
      },
      'Habesha Kemis': {
        'Clothing': ['Tops', 'Dresses', 'Skirts', 'Pants', 'Outerwear'],
        'Shoes': ['Heels', 'Flats', 'Sneakers', 'Boots', 'Sandals'],
        'Accessories': ['Jewelry', 'Bags', 'Scarves', 'Sunglasses'],
      },
      'Leather': {
        'Clothing': ['Tops', 'Bottoms', 'Outerwear', 'Underwear'],
        'Shoes': ['Sneakers', 'Sandals', 'Boots'],
        'Accessories': ['Hats', 'Bags', 'Toys'],
      },
    };
  }

  /// Get complete default product options
  Map<String, dynamic> _getDefaultProductOptions() {
    return {
      'categories': _getDefaultCategories(),
      'brands': _getDefaultBrands(),
      'sizes': _getDefaultSizes(),
      'colors': _getDefaultColors(),
      'materials': _getDefaultMaterials(),
      'mainCategories': _getDefaultMainCategories(),
      'subCategories': _getDefaultSubCategories(),
      'sections': _getDefaultSections(),
      'styles': _getDefaultStyles(),
      'occasions': _getDefaultOccasions(),
      'tags': _getDefaultTags(),
      'hierarchicalCategories': _getDefaultHierarchicalCategories(),
    };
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
      logger.i('Updating product $productId status to: $status');
      final headers = await _getAuthHeaders();
      final body = {
        'status': status,
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      };
      
      logger.i('Request body: $body');
      logger.i('Request URL: $baseUrl/products/$productId/status');
      
      final response = await _client.put(
        Uri.parse('$baseUrl/products/$productId/status'),
        headers: headers,
        body: json.encode(body),
      );

      logger.i('Response status: ${response.statusCode}');
      logger.i('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final product = Product.fromJson(json.decode(response.body));
        logger.i('Successfully updated product status to: ${product.status}');
        return product;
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

  /// Clear all cached product data
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      // Remove all product cache entries
      for (final key in keys) {
        if (key.startsWith('product_cache_')) {
          await prefs.remove(key);
        }
      }
      
      logger.i('Product cache cleared');
    } catch (e) {
      logger.e('Error clearing cache: $e');
    }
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
      }    } catch (e) {
      logger.e('Error fetching main categories: $e');
      rethrow;
    }
  }
  /// Get all available categories for a specific brand from the catalog service
  Future<List<String>> getSubCategories({String? brand, bool useCache = true}) async {
    try {
      // Use NavigationService to get categories for the brand
      if (brand != null && brand.isNotEmpty) {
        final categories = await NavigationService.getSecondaryCategories(brand);
        return categories.map((cat) => cat.name).toList();
      } else {
        // If no brand specified, get all brands' categories
        final brands = await NavigationService.getPrimaryCategoryNavigationItems();
        final allCategories = <String>{};
        
        for (final brandItem in brands) {
          final categories = await NavigationService.getSecondaryCategories(brandItem.name);
          allCategories.addAll(categories.map((cat) => cat.name));
        }
        
        return allCategories.toList();
      }
    } catch (e) {
      logger.e('Error fetching categories: $e');
      rethrow;
    }
  }
  /// Get all available sections, optionally filtered by brand and category
  Future<List<String>> getSections({
    String? brand, 
    String? category, 
    bool useCache = true  }) async {
    try {
      if (brand != null && category != null) {
        // Get sections for specific brand and category
        final sections = await NavigationService.getTertiaryCategories(brand, category);
        return sections.map((section) => section.name).toList();
      } else if (brand != null) {
        // Get all sections for a brand
        final categories = await NavigationService.getSecondaryCategories(brand);
        final allSections = <String>{};
        
        for (final cat in categories) {
          final sections = await NavigationService.getTertiaryCategories(brand, cat.name);
          allSections.addAll(sections.map((section) => section.name));
        }
        
        return allSections.toList();
      } else {
        // Get all sections across all brands
        final brands = await NavigationService.getPrimaryCategoryNavigationItems();
        final allSections = <String>{};
        
        for (final brandItem in brands) {
          final categories = await NavigationService.getSecondaryCategories(brandItem.name);
          for (final cat in categories) {
            final sections = await NavigationService.getTertiaryCategories(brandItem.name, cat.name);
            allSections.addAll(sections.map((section) => section.name));
          }
        }
        return allSections.toList();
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