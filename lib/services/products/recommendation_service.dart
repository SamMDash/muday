import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:zemen/constants/api.dart';
import 'package:zemen/models/recommendation.dart';

/// Service for fetching personalized product recommendations
class RecommendationService {
  final String _baseUrl = '${ApiConstants.baseUrl}/recommendations';

  /// Fetch personalized recommendations for the current user
  Future<List<RecommendedProduct>> fetchRecommendations({
    required String token,
    int limit = 20,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl?limit=$limit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 401) {
        throw Exception('Failed to fetch recommendations: 401');
      }
      
      if (response.statusCode != 200) {
        throw Exception('Error fetching recommendations: ${response.statusCode}');
      }

      final data = json.decode(response.body);
      final List<dynamic> recommendationsJson = data['recommendations'] ?? [];
      
      return recommendationsJson.map((json) => RecommendedProduct.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error in RecommendationService: $e');
      throw Exception('Error fetching recommendations: $e');
    }
  }

  /// Record a product view for recommendation engine
  Future<void> recordProductView({
    required String productId,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/record-view'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'productId': productId,
          'eventType': 'view',
        }),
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