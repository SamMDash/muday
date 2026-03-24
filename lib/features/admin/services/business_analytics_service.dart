import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

/// Service for fetching business intelligence and analytics data

class BusinessAnalyticsService {
  static String get _baseUrl => '${ApiConfig.apiUrl}/analytics';
  static final Logger _logger = Logger();

  // Singleton pattern for efficient resource usage
  static BusinessAnalyticsService? _instance;
  static BusinessAnalyticsService get instance =>
      _instance ??= BusinessAnalyticsService._();
  BusinessAnalyticsService._();

  Future<String> _getAuthToken() async {
    final token = await TokenStorage.getToken();
    if (token == null) {
      throw Exception('Authentication required');
    }
    return token;
  }

  Map<String, String> _buildHeaders(String token) {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  /// Get all analytics dashboard data from /dashboard endpoint
  Future<Map<String, dynamic>> getDashboardData({String? timeRange}) async {
    final token = await _getAuthToken();
    final headers = _buildHeaders(token);
    final uri = Uri.parse('$_baseUrl/dashboard').replace(queryParameters: timeRange != null ? {'timeRange': timeRange} : null);
    try {
      final response = await http.get(uri, headers: headers);
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Failed to fetch dashboard: \\${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching dashboard: $e');
      // Return empty data if backend fails
      return {};
    }
  }

  // All mock data methods removed. No fallback/mock data will be used.
}
