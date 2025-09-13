import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:flutter/material.dart';
import '../data/models/analytics_models.dart';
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

  // Helper methods to reduce code duplication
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

  Map<String, String> _buildDateQueryParams(
    DateTime? startDate,
    DateTime? endDate,
  ) {
    final queryParams = <String, String>{};
    if (startDate != null) {
      queryParams['startDate'] = startDate.toIso8601String();
    }
    if (endDate != null) {
      queryParams['endDate'] = endDate.toIso8601String();
    }
    return queryParams;
  }

  Future<T> _performApiRequest<T>(
    String endpoint,
    T Function(Map<String, dynamic>) fromJson,
    T Function() getMockData,
    String operationName, {
    Map<String, String>? queryParams,
  }) async {
    try {
      final token = await _getAuthToken();
      final headers = _buildHeaders(token);

      final uri =
          queryParams != null
              ? Uri.parse(
                '$_baseUrl/$endpoint',
              ).replace(queryParameters: queryParams)
              : Uri.parse('$_baseUrl/$endpoint');

      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return fromJson(data);
      } else if (response.statusCode == 404) {
        _logger.w('$operationName endpoint not found, returning mock data');
        return getMockData();
      } else {
        throw Exception(
          'Failed to fetch $operationName: ${response.statusCode}',
        );
      }
    } catch (e) {
      _logger.e('Error fetching $operationName: $e');
      return getMockData();
    }
  }

  /// Get comprehensive sales analytics
  Future<SalesAnalytics> getSalesAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = _buildDateQueryParams(startDate, endDate);
    return _performApiRequest<SalesAnalytics>(
      'sales',
      (data) => SalesAnalytics.fromJson(data),
      _getMockSalesAnalytics,
      'sales analytics',
      queryParams: queryParams,
    );
  }

  /// Get user behavior analytics
  Future<UserAnalytics> getUserAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = _buildDateQueryParams(startDate, endDate);
    return _performApiRequest<UserAnalytics>(
      'users',
      (data) => UserAnalytics.fromJson(data),
      _getMockUserAnalytics,
      'user analytics',
      queryParams: queryParams,
    );
  }

  /// Get inventory analytics
  Future<InventoryAnalytics> getInventoryAnalytics() async {
    return _performApiRequest<InventoryAnalytics>(
      'inventory',
      (data) => InventoryAnalytics.fromJson(data),
      _getMockInventoryAnalytics,
      'inventory analytics',
    );
  }

  /// Get overview dashboard data
  Future<Map<String, dynamic>> getDashboardOverview() async {
    return _performApiRequest<Map<String, dynamic>>(
      'overview',
      (data) => data,
      _getMockDashboardOverview,
      'dashboard overview',
    );
  }

  // MARK: - Mock Data Methods (for development and fallback)

  // Helper methods to break down large mock data creation
  List<DailySales> _generateDailySalesHistory() {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    return List.generate(30, (index) {
      final date = thirtyDaysAgo.add(Duration(days: index));
      return DailySales(
        date: date,
        revenue: 800 + (index * 50) + (index % 7) * 200,
        orders: 4 + (index % 5),
      );
    });
  }

  List<MonthlySales> _generateMonthlySalesHistory() {
    final now = DateTime.now();

    return List.generate(12, (index) {
      return MonthlySales(
        month: _getMonthName(index + 1),
        year: now.year,
        revenue: 20000 + (index * 2500) + (index % 3) * 5000,
        orders: 100 + (index * 15),
        growthRate: -10 + (index * 3.5),
      );
    });
  }

  List<TopProduct> _generateTopProducts() {
    return [
      TopProduct(
        id: 'p1',
        name: 'Summer Floral Dress',
        imageUrl: 'https://example.com/dress1.jpg',
        revenue: 15420.00,
        unitsSold: 87,
        averageRating: 4.8,
      ),
      TopProduct(
        id: 'p2',
        name: 'Classic Denim Jacket',
        imageUrl: 'https://example.com/jacket1.jpg',
        revenue: 12380.00,
        unitsSold: 62,
        averageRating: 4.6,
      ),
      TopProduct(
        id: 'p3',
        name: 'Elegant Evening Gown',
        imageUrl: 'https://example.com/gown1.jpg',
        revenue: 9850.00,
        unitsSold: 19,
        averageRating: 4.9,
      ),
    ];
  }

  List<CategorySales> _generateCategorySales() {
    return [
      CategorySales(
        categoryName: 'Habesha Kemis',
        revenue: 125000,
        orders: 680,
        percentage: 50.8,
        color: Colors.pink.shade400,
      ),
      CategorySales(
        categoryName: 'Chiffon',
        revenue: 85000,
        orders: 420,
        percentage: 34.6,
        color: Colors.blue.shade400,
      ),
      CategorySales(
        categoryName: 'Children',
        revenue: 25000,
        orders: 180,
        percentage: 10.2,
        color: Colors.orange.shade400,
      ),
      CategorySales(
        categoryName: 'Accessories',
        revenue: 11000,
        orders: 95,
        percentage: 4.4,
        color: Colors.purple.shade400,
      ),
    ];
  }

  SalesAnalytics _getMockSalesAnalytics() {
    return SalesAnalytics(
      totalRevenue: 245689.50,
      monthlyRevenue: 45689.50,
      dailyRevenue: 1523.30,
      totalOrders: 1247,
      monthlyOrders: 234,
      dailyOrders: 8,
      averageOrderValue: 195.20,
      conversionRate: 3.2,
      dailySalesHistory: _generateDailySalesHistory(),
      monthlySalesHistory: _generateMonthlySalesHistory(),
      topProducts: _generateTopProducts(),
      categorySales: _generateCategorySales(),
    );
  }

  UserAnalytics _getMockUserAnalytics() {
    final now = DateTime.now();

    return UserAnalytics(
      totalUsers: 15420,
      activeUsers: 3240,
      newUsers: 456,
      retentionRate: 68.5,
      bounceRate: 23.4,
      averageSessionDuration: const Duration(minutes: 8, seconds: 34),
      engagementData: List.generate(30, (index) {
        final date = now.subtract(Duration(days: 29 - index));
        return UserEngagement(
          date: date,
          pageViews: 450 + (index * 25) + (index % 7) * 100,
          uniqueUsers: 120 + (index * 8) + (index % 5) * 15,
          averageTime: Duration(
            minutes: 5 + (index % 4),
            seconds: 15 + (index % 60),
          ),
        );
      }),
      trafficSources: [
        TrafficSource(
          source: 'Direct',
          users: 5420,
          percentage: 35.2,
          color: Colors.blue.shade400,
        ),
        TrafficSource(
          source: 'Search',
          users: 4630,
          percentage: 30.0,
          color: Colors.green.shade400,
        ),
        TrafficSource(
          source: 'Social',
          users: 3210,
          percentage: 20.8,
          color: Colors.purple.shade400,
        ),
        TrafficSource(
          source: 'Email',
          users: 1540,
          percentage: 10.0,
          color: Colors.orange.shade400,
        ),
        TrafficSource(
          source: 'Referral',
          users: 620,
          percentage: 4.0,
          color: Colors.teal.shade400,
        ),
      ],
    );
  }

  InventoryAnalytics _getMockInventoryAnalytics() {
    final now = DateTime.now();

    return InventoryAnalytics(
      totalProducts: 1542,
      lowStockProducts: 23,
      outOfStockProducts: 8,
      totalInventoryValue: 285420.50,
      alerts: [
        InventoryAlert(
          productId: 'p101',
          productName: 'Summer Floral Dress - Size M',
          currentStock: 3,
          reorderLevel: 10,
          severity: AlertSeverity.high,
        ),
        InventoryAlert(
          productId: 'p203',
          productName: 'Classic Denim Jacket - Size L',
          currentStock: 0,
          reorderLevel: 5,
          severity: AlertSeverity.critical,
        ),
        InventoryAlert(
          productId: 'p305',
          productName: 'Cotton T-Shirt - Blue',
          currentStock: 7,
          reorderLevel: 15,
          severity: AlertSeverity.medium,
        ),
      ],
      recentMovements: [
        StockMovement(
          productName: 'Summer Floral Dress',
          quantity: 2,
          type: MovementType.sale,
          timestamp: now.subtract(const Duration(hours: 2)),
        ),
        StockMovement(
          productName: 'Classic Denim Jacket',
          quantity: 50,
          type: MovementType.restock,
          timestamp: now.subtract(const Duration(hours: 4)),
        ),
        StockMovement(
          productName: 'Elegant Evening Gown',
          quantity: 1,
          type: MovementType.sale,
          timestamp: now.subtract(const Duration(hours: 6)),
        ),
      ],
    );
  }

  Map<String, dynamic> _getMockDashboardOverview() {
    return {
      'totalRevenue': 245689.50,
      'totalOrders': 1247,
      'totalUsers': 15420,
      'conversionRate': 3.2,
      'revenueGrowth': 12.5,
      'orderGrowth': 8.3,
      'userGrowth': 15.7,
      'topSellingCategory': 'Habesha Kemis',
      'averageOrderValue': 195.20,
      'totalProducts': 1542,
      'lowStockAlerts': 23,
      'recentActivity': [
        {
          'type': 'order',
          'message': 'New order #1248 received',
          'timestamp':
              DateTime.now()
                  .subtract(const Duration(minutes: 5))
                  .toIso8601String(),
        },
        {
          'type': 'user',
          'message': '3 new users registered',
          'timestamp':
              DateTime.now()
                  .subtract(const Duration(minutes: 15))
                  .toIso8601String(),
        },
        {
          'type': 'inventory',
          'message': 'Low stock alert for Summer Dress',
          'timestamp':
              DateTime.now()
                  .subtract(const Duration(hours: 1))
                  .toIso8601String(),
        },
      ],
    };
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }
}
