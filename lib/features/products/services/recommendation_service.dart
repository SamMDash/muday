import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/constants/app_constants.dart';
import 'package:zemen/features/products/data/models/recommendation.dart';
import 'package:zemen/core/services/http/default_http_client.dart';
import 'package:zemen/core/services/cache/cache_service.dart';

/// Service for fetching personalized product recommendations
class RecommendationService {
  final String _baseUrl = '${ApiConstants.baseUrl}/recommendations';
  final _httpClient = DefaultHttpClient.instance;
  static const String _cacheKeyPrefix = 'recommendation_cache_';
  static const Duration _cacheExpiration = CacheService.defaultExpiration;

  /// Fetch personalized recommendations for the current user
  Future<List<RecommendedProduct>> fetchRecommendations({
    String? token,
    int limit = 20,
    bool useCache = true,
  }) async {
    final cacheKey = token != null 
        ? '${_cacheKeyPrefix}user_$limit'
        : '${_cacheKeyPrefix}guest_$limit';
    
    // Try to get recommendations from cache first
    if (useCache) {
      final cachedRecommendations = await CacheService.get<List<RecommendedProduct>>(
        cacheKey,
        fromJson: (json) => (json['recommendations'] as List)
            .map((item) => RecommendedProduct.fromJson(item))
            .toList(),
        logExpiration: false,
      );
      
      if (cachedRecommendations != null) {
        debugPrint('Retrieved recommendations from cache for key: $cacheKey');
        return cachedRecommendations;
      }
    }
    
    try {
      // If no token, use guest recommendations
      final endpoint = token != null ? '' : '/guest';
      
      final response = await _httpClient.get(
        '$_baseUrl$endpoint?limit=$limit',
        options: token != null 
            ? Options(headers: {'Authorization': 'Bearer $token'})
            : null,
      );

      if (response.statusCode == 401) {
        debugPrint('Authentication failed when fetching recommendations');
        // Fallback to guest recommendations if authentication fails
        return _fetchGuestRecommendations(limit, useCache: useCache);
      }
      
      if (response.statusCode != 200) {
        throw Exception('Error fetching recommendations: ${response.statusCode}');
      }

      final data = response.data;
      final List<dynamic> recommendationsJson = data['recommendations'] ?? [];
      final recommendations = recommendationsJson.map((json) => RecommendedProduct.fromJson(json)).toList();
      
      // Cache the recommendations
      if (useCache && recommendations.isNotEmpty) {
        await CacheService.set(
          cacheKey,
          {'recommendations': recommendationsJson},
          expiration: _cacheExpiration,
        );
        debugPrint('Cached recommendations with key: $cacheKey');
      }
      
      return recommendations;
    } catch (e) {
      debugPrint('Error in RecommendationService: $e');
      
      // Try to get expired cache as fallback
      final expiredRecommendations = await CacheService.get<List<RecommendedProduct>>(
        cacheKey,
        fromJson: (json) => (json['recommendations'] as List)
            .map((item) => RecommendedProduct.fromJson(item))
            .toList(),
        ignoreExpiration: true,
      );
      
      if (expiredRecommendations != null && expiredRecommendations.isNotEmpty) {
        debugPrint('Using expired cache as fallback for recommendations');
        return expiredRecommendations;
      }
      
      // If that fails, try guest recommendations
      if (token != null) {
        try {
          return _fetchGuestRecommendations(limit, useCache: useCache);
        } catch (_) {
          // If even guest recommendations fail, use mock data
          return _getMockRecommendations(limit);
        }
      }
      
      // As a last resort, return mock recommendations
      return _getMockRecommendations(limit);
    }
  }

  /// Fetch recommendations for guests (non-personalized)
  Future<List<RecommendedProduct>> _fetchGuestRecommendations(int limit, {bool useCache = true}) async {
    final cacheKey = '${_cacheKeyPrefix}guest_$limit';
    
    // Check cache first for guest recommendations
    if (useCache) {
      final cachedRecommendations = await CacheService.get<List<RecommendedProduct>>(
        cacheKey,
        fromJson: (json) => (json['recommendations'] as List)
            .map((item) => RecommendedProduct.fromJson(item))
            .toList(),
        logExpiration: false,
      );
      
      if (cachedRecommendations != null) {
        debugPrint('Retrieved guest recommendations from cache');
        return cachedRecommendations;
      }
    }
    
    try {
      final response = await _httpClient.get(
        '$_baseUrl/guest?limit=$limit',
      );
      
      if (response.statusCode != 200) {
        throw Exception('Error fetching guest recommendations: ${response.statusCode}');
      }

      final data = response.data;
      final List<dynamic> recommendationsJson = data['recommendations'] ?? [];
      final recommendations = recommendationsJson.map((json) => RecommendedProduct.fromJson(json)).toList();
      
      // Cache the guest recommendations
      if (useCache && recommendations.isNotEmpty) {
        await CacheService.set(
          cacheKey,
          {'recommendations': recommendationsJson},
          expiration: _cacheExpiration,
        );
        debugPrint('Cached guest recommendations');
      }
      
      return recommendations;
    } catch (e) {
      debugPrint('Error fetching guest recommendations: $e');
      
      // Try to get expired cache as fallback
      final expiredRecommendations = await CacheService.get<List<RecommendedProduct>>(
        cacheKey,
        fromJson: (json) => (json['recommendations'] as List)
            .map((item) => RecommendedProduct.fromJson(item))
            .toList(),
        ignoreExpiration: true,
      );
      
      if (expiredRecommendations != null && expiredRecommendations.isNotEmpty) {
        debugPrint('Using expired guest recommendations cache as fallback');
        return expiredRecommendations;
      }
      
      // Last resort, use mock data
      return _getMockRecommendations(limit);
    }
  }

  /// Generate mock recommendations for offline fallback
  List<RecommendedProduct> _getMockRecommendations(int limit) {
    debugPrint('Generating mock recommendations for offline use');
    return List.generate(
      limit > 10 ? 10 : limit,
      (index) => RecommendedProduct(
        id: 'mock-${index + 1}',
        name: 'Mock Product ${index + 1}',
        description: 'This is a locally generated mock recommendation for offline use',
        price: (29.99 + index).toDouble(),
        images: [],
        category: index % 3 == 0 ? 'Clothing' : (index % 3 == 1 ? 'Accessories' : 'Footwear'),
        brand: 'Zemen',
        discount: index % 4 == 0 ? 0.15 : null,
        rating: 4.0 + (index % 10) / 10,
        numReviews: 10 + index,
        countInStock: 50,
        color: ['Black', 'White'],
        material: 'Cotton',
        recommendationReason: index % 5 == 0 ? 'trending' : 
                            (index % 5 == 1 ? 'similar' : 
                            (index % 5 == 2 ? 'newArrival' : 
                            (index % 5 == 3 ? 'categoryInterest' : 'viewed'))),
        recommendationScore: 0.85 - (index * 0.05),
      ),
    );
  }

  /// Record a product view for recommendation engine
  Future<void> recordProductView({
    required String productId,
    required String token,
  }) async {
    try {
      final response = await _httpClient.post(
        '$_baseUrl/record-view',
        data: {
          'productId': productId,
          'eventType': 'view',
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'}
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        debugPrint('Failed to record product view: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error recording product view: $e');
      // We don't throw here because this is analytics and shouldn't disrupt the user experience
    }
  }
  
  /// Clear recommendation cache
  Future<void> clearCache() async {
    try {
      await CacheService.clearWithPrefix(_cacheKeyPrefix);
      debugPrint('Recommendation cache cleared');
    } catch (e) {
      debugPrint('Error clearing recommendation cache: $e');
    }
  }
}