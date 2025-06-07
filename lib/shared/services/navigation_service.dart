import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/navigation_models.dart';
import '../../app/config/config.dart';

/// Service for fetching navigation data from the backend API
class NavigationService {
  static const String _baseUrl = ApiConfig.baseUrl;
  static const String _navigationEndpoint = '/api/navigation';
  
  // Cache for navigation data
  static NavigationResponse? _cachedNavigation;
  static DateTime? _cacheTimestamp;
  static const Duration _cacheExpiry = Duration(hours: 2);
  
  /// Fetch complete navigation structure from the server
  static Future<NavigationResponse> getCompleteNavigation() async {
    // Check if cache is valid
    if (_cachedNavigation != null && 
        _cacheTimestamp != null && 
        DateTime.now().difference(_cacheTimestamp!) < _cacheExpiry) {
      return _cachedNavigation!;
    }
    
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$_navigationEndpoint'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final navigationResponse = NavigationResponse.fromJson(jsonData);
        
        // Cache the successful response
        _cachedNavigation = navigationResponse;
        _cacheTimestamp = DateTime.now();
        
        return navigationResponse;
      } else {
        throw NavigationException(
          'Failed to fetch navigation data: ${response.statusCode} ${response.reasonPhrase}'
        );
      }
    } catch (e) {
      if (e is NavigationException) {
        rethrow;
      }
      throw NavigationException('Network error: $e');
    }
  }
  
  /// Fetch navigation for a specific brand/category
  static Future<BrandNavigation> getBrandNavigation(String brand) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$_navigationEndpoint/${brand.toLowerCase()}'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return BrandNavigation.fromJson(jsonData['data']);
      } else {
        throw NavigationException(
          'Failed to fetch brand navigation: ${response.statusCode} ${response.reasonPhrase}'
        );
      }
    } catch (e) {
      if (e is NavigationException) {
        rethrow;
      }
      throw NavigationException('Network error: $e');
    }
  }
    /// Fetch all available brands
  static Future<List<Brand>> getBrands() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$_navigationEndpoint/brands'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final List<dynamic> brandsData = jsonData['data'];
        
        // Convert string array to Brand objects
        return brandsData.asMap().entries.map((entry) {
          final index = entry.key;
          final brandName = entry.value.toString();
          return Brand(
            category: brandName.toLowerCase().replaceAll('+', ''),
            name: brandName,
            displayName: brandName,
            isSelected: index == 0, // First brand is selected by default
          );
        }).toList();
      } else {
        throw NavigationException(
          'Failed to fetch brands: ${response.statusCode} ${response.reasonPhrase}'
        );
      }
    } catch (e) {
      if (e is NavigationException) {
        rethrow;
      }
      throw NavigationException('Network error: $e');
    }
  }
  
  /// Search navigation items
  static Future<List<SearchResult>> searchNavigation(String query, {
    String? brand,
    int limit = 10,
  }) async {
    try {
      final queryParams = {
        'q': query,
        'limit': limit.toString(),
        if (brand != null) 'brand': brand,
      };
      
      final uri = Uri.parse('$_baseUrl$_navigationEndpoint/search')
          .replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final List<dynamic> resultsData = jsonData['data'];
        return resultsData.map((result) => SearchResult.fromJson(result)).toList();
      } else {
        throw NavigationException(
          'Failed to search navigation: ${response.statusCode} ${response.reasonPhrase}'
        );
      }
    } catch (e) {
      if (e is NavigationException) {
        rethrow;
      }
      throw NavigationException('Network error: $e');
    }
  }
  
  /// Clear cache (useful for forcing refresh)
  static void clearCache() {
    _cachedNavigation = null;
    _cacheTimestamp = null;
  }
  
  /// Get cache status
  static bool get isCacheValid {
    return _cachedNavigation != null && 
           _cacheTimestamp != null && 
           DateTime.now().difference(_cacheTimestamp!) < _cacheExpiry;
  }
  
  /// Get cache age in minutes
  static int? get cacheAgeMinutes {
    if (_cacheTimestamp == null) return null;
    return DateTime.now().difference(_cacheTimestamp!).inMinutes;
  }
}

/// Custom exception for navigation-related errors
class NavigationException implements Exception {
  final String message;
  NavigationException(this.message);
  
  @override
  String toString() => 'NavigationException: $message';
}
