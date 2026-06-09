import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import '../data/models/analytics_models.dart';

final logger = AppLogger.getModuleLogger('AnalyticsService');

/// Service for fetching business intelligence and analytics data from Supabase
class BusinessAnalyticsService {
  final SupabaseClient _client;

  BusinessAnalyticsService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  // Singleton pattern for efficient resource usage
  static BusinessAnalyticsService? _instance;
  static BusinessAnalyticsService get instance =>
      _instance ??= BusinessAnalyticsService(client: Supabase.instance.client);

  /// Get all analytics dashboard data from Supabase RPC
  Future<Map<String, dynamic>> getDashboardData({String? timeRange}) async {
    try {
      final response = await _client.rpc('get_business_dashboard_data', params: {
        'time_range': timeRange ?? '30d',
      });
      return Map<String, dynamic>.from(response);
    } catch (e) {
      logger.e('Error fetching dashboard from Supabase: $e');
      // Return empty data if backend fails
      return {};
    }
  }

  /// Get sales trends
  Future<List<DailySales>> getSalesTrends({String? timeRange}) async {
    try {
      final response = await _client.rpc('get_sales_trends', params: {
        'time_range': timeRange ?? '30d',
      });
      final List<dynamic> data = List<dynamic>.from(response ?? []);
      return data.map((e) => DailySales.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (e) {
      logger.e('Error fetching sales trends from Supabase: $e');
      return [];
    }
  }

  /// Get top selling products
  Future<List<TopProduct>> getTopSellingProducts({int limit = 5}) async {
    try {
      final response = await _client.rpc('get_top_selling_products', params: {
        'p_limit': limit,
      });
      final List<dynamic> data = List<dynamic>.from(response);
      return data.map((e) => TopProduct.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      logger.e('Error fetching top products from Supabase: $e');
      return [];
    }
  }
}
