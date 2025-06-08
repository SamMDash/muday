import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/navigation_models.dart';

/// Navigation service that integrates with the backend navigation API
/// Provides methods to fetch hierarchical navigation structure, brands, and search functionality
class NavigationService {
  static const String baseUrl = 'http://localhost:5000/api/navigation';
  
  // Cache for navigation data
  static NavigationResponse? _cachedCompleteNavigation;
  static List<Brand>? _cachedBrands;
  static DateTime? _lastFetched;
  static const Duration _cacheExpiration = Duration(hours: 1);

  /// Check if cached data is still valid
  static bool _isCacheValid() {
    if (_lastFetched == null) return false;
    return DateTime.now().difference(_lastFetched!) < _cacheExpiration;
  }

  /// Get complete navigation structure from backend
  static Future<NavigationResponse> getCompleteNavigation({bool useCache = true}) async {
    if (_cachedCompleteNavigation != null && useCache && _isCacheValid()) {
      return _cachedCompleteNavigation!;
    }

    try {
      final response = await http.get(Uri.parse(baseUrl));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          final navigationResponse = NavigationResponse.fromJson(jsonData);
          
          // Cache the result
          _cachedCompleteNavigation = navigationResponse;
          _lastFetched = DateTime.now();
          
          return navigationResponse;
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      // Return cached data if available, otherwise throw
      if (_cachedCompleteNavigation != null && useCache) {
        return _cachedCompleteNavigation!;
      }
      throw Exception('Failed to fetch navigation: $e');
    }
  }

  /// Get all available brands from backend
  static Future<List<Brand>> getBrands({bool useCache = true}) async {
    if (_cachedBrands != null && useCache && _isCacheValid()) {
      return _cachedBrands!;
    }

    try {
      final response = await http.get(Uri.parse('$baseUrl/brands'));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          final brandNames = List<String>.from(jsonData['data']);
          final brands = brandNames.map((name) => Brand(
            name: name,
            category: name.toLowerCase(),
            displayName: name.toUpperCase(),
          )).toList();
          
          // Cache the result
          _cachedBrands = brands;
          _lastFetched = DateTime.now();
          
          return brands;
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      // Return cached data if available, otherwise throw
      if (_cachedBrands != null && useCache) {
        return _cachedBrands!;
      }
      throw Exception('Failed to fetch brands: $e');
    }
  }

  /// Get navigation data for a specific primary category (brand)
  static Future<BrandNavigation> getPrimaryCategory(String primaryCategory) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/$primaryCategory'));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          return BrandNavigation.fromJson(jsonData['data'], primaryCategory);
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to fetch primary category $primaryCategory: $e');
    }
  }

  /// Get navigation data for a specific secondary category
  static Future<SecondaryCategory> getSecondaryCategory(
    String primaryCategory, 
    String secondaryCategory
  ) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/$primaryCategory/$secondaryCategory'));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          return SecondaryCategory.fromJson(jsonData['data']);
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to fetch secondary category $primaryCategory/$secondaryCategory: $e');
    }
  }

  /// Get navigation data for a specific tertiary category
  static Future<TertiaryCategory> getTertiaryCategory(
    String primaryCategory, 
    String secondaryCategory,
    String tertiaryCategory
  ) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/$primaryCategory/$secondaryCategory/$tertiaryCategory'));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          return TertiaryCategory.fromJson(jsonData['data']);
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to fetch tertiary category $primaryCategory/$secondaryCategory/$tertiaryCategory: $e');
    }
  }

  /// Search navigation items
  static Future<List<SearchResult>> searchNavigation(
    String query, {
    String? brand,
    int limit = 20
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/search').replace(queryParameters: {
        'q': query,
        if (brand != null) 'brand': brand,
        'limit': limit.toString(),
      });
      
      final response = await http.get(uri);
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          final searchData = List<Map<String, dynamic>>.from(jsonData['data']);
          return searchData.map((item) => SearchResult.fromJson(item)).toList();
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to search navigation: $e');
    }
  }

  /// Get sitemap data
  static Future<List<SitemapItem>> getSitemap() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/sitemap'));
      
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        
        if (jsonData['success'] == true) {
          final sitemapData = List<Map<String, dynamic>>.from(jsonData['data']);
          return sitemapData.map((item) => SitemapItem.fromJson(item)).toList();
        } else {
          throw Exception('API returned success: false - ${jsonData['message']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to fetch sitemap: $e');
    }
  }

  /// Clear all cached data
  static void clearCache() {
    _cachedCompleteNavigation = null;
    _cachedBrands = null;
    _lastFetched = null;
  }

  /// Utility method to get brands list from complete navigation
  static Future<List<Brand>> getBrandsFromNavigation() async {
    try {
      final navigation = await getCompleteNavigation();
      return navigation.data.getBrandsList();
    } catch (e) {
      // Fallback to direct brands endpoint
      return await getBrands();
    }
  }

  /// Utility method to get secondary categories for a brand
  static Future<List<SecondaryCategory>> getCategoriesForBrand(String brand) async {
    try {
      final brandNavigation = await getPrimaryCategory(brand.toLowerCase());
      return brandNavigation.secondaryCategories;
    } catch (e) {
      throw Exception('Failed to get categories for brand $brand: $e');
    }
  }

  /// Check if the navigation service is available
  static Future<bool> isServiceAvailable() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/brands'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
