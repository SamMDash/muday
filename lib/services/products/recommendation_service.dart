import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:zemen/constants/api.dart';
import 'package:zemen/models/recommendation.dart';
import 'package:zemen/services/http/default_http_client.dart';

/// Service for fetching personalized product recommendations
class RecommendationService {
  final String _baseUrl = '${ApiConstants.baseUrl}/recommendations';
  final _httpClient = DefaultHttpClient.instance;

  /// Fetch personalized recommendations for the current user
  Future<List<RecommendedProduct>> fetchRecommendations({
    String? token,
    int limit = 20,
  }) async {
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
        return _fetchGuestRecommendations(limit);
      }
      
      if (response.statusCode != 200) {
        throw Exception('Error fetching recommendations: ${response.statusCode}');
      }

      final data = response.data;
      final List<dynamic> recommendationsJson = data['recommendations'] ?? [];
      
      return recommendationsJson.map((json) => RecommendedProduct.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error in RecommendationService: $e');
      // Try guest recommendations as fallback
      return _fetchGuestRecommendations(limit);
    }
  }

  /// Fetch recommendations for guests (non-personalized)
  Future<List<RecommendedProduct>> _fetchGuestRecommendations(int limit) async {
    try {
      final response = await _httpClient.get(
        '$_baseUrl/guest?limit=$limit',
      );
      
      if (response.statusCode != 200) {
        throw Exception('Error fetching guest recommendations: ${response.statusCode}');
      }

      final data = response.data;
      final List<dynamic> recommendationsJson = data['recommendations'] ?? [];
      
      return recommendationsJson.map((json) => RecommendedProduct.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching guest recommendations: $e');
      throw Exception('Failed to load any recommendations');
    }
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
}