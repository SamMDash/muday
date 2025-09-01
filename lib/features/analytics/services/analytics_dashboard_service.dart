import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/analytics/data/models/analytics_data.dart';

class AnalyticsDashboardService {
  final http.Client _client;
  final Logger _logger = Logger();

  static Future<AnalyticsDashboardService> create({
    http.Client? client,
  }) async {
    return AnalyticsDashboardService._internal(
      client: client ?? http.Client(),
    );
  }

  AnalyticsDashboardService._internal({
    required http.Client client,
  }) : _client = client;

  /// Get sales analytics
  Future<SalesAnalytics> getSalesAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final params = {
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
      };

      final uri = Uri.parse('${ApiConfig.apiUrl}/analytics/sales')
          .replace(queryParameters: params);

      final response = await _client.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['analytics'] != null) {
          return SalesAnalytics.fromJson(data['analytics']);
        }
      }

      // Fallback to mock data if API fails
      return _getMockSalesAnalytics();
    } catch (e) {
      _logger.e('Error fetching sales analytics: $e');
      return _getMockSalesAnalytics();
    }
  }

  /// Get user analytics
  Future<UserAnalytics> getUserAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final params = {
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
      };

      final uri = Uri.parse('${ApiConfig.apiUrl}/analytics/users')
          .replace(queryParameters: params);

      final response = await _client.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['analytics'] != null) {
          return UserAnalytics.fromJson(data['analytics']);
        }
      }

      return _getMockUserAnalytics();
    } catch (e) {
      _logger.e('Error fetching user analytics: $e');
      return _getMockUserAnalytics();
    }
  }

  /// Get inventory analytics
  Future<InventoryAnalytics> getInventoryAnalytics() async {
    try {
      final response = await _client.get(
        Uri.parse('${ApiConfig.apiUrl}/analytics/inventory'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['analytics'] != null) {
          return InventoryAnalytics.fromJson(data['analytics']);
        }
      }

      return _getMockInventoryAnalytics();
    } catch (e) {
      _logger.e('Error fetching inventory analytics: $e');
      return _getMockInventoryAnalytics();
    }
  }

  // Mock data generators for development/fallback
  SalesAnalytics _getMockSalesAnalytics() {
    final random = Random();
    final now = DateTime.now();
    
    // Generate daily sales for last 30 days
    final dailySales = List.generate(30, (index) {
      final date = now.subtract(Duration(days: 29 - index));
      return DailySales(
        date: date,
        revenue: 500 + random.nextDouble() * 2000,
        orders: 5 + random.nextInt(25),
      );
    });

    final totalRevenue = dailySales.fold(0.0, (sum, day) => sum + day.revenue);
    final totalOrders = dailySales.fold(0, (sum, day) => sum + day.orders);

    return SalesAnalytics(
      totalRevenue: totalRevenue,
      dailyRevenue: dailySales.last.revenue,
      weeklyRevenue: dailySales.takeLast(7).fold(0.0, (sum, day) => sum + day.revenue),
      monthlyRevenue: totalRevenue,
      totalOrders: totalOrders,
      dailyOrders: dailySales.last.orders,
      weeklyOrders: dailySales.takeLast(7).fold(0, (sum, day) => sum + day.orders),
      monthlyOrders: totalOrders,
      averageOrderValue: totalRevenue / totalOrders,
      dailySales: dailySales,
      categorySales: [
        CategorySales(category: 'Women', revenue: totalRevenue * 0.4, orders: (totalOrders * 0.4).round(), percentage: 40.0),
        CategorySales(category: 'Men', revenue: totalRevenue * 0.3, orders: (totalOrders * 0.3).round(), percentage: 30.0),
        CategorySales(category: 'Kids', revenue: totalRevenue * 0.2, orders: (totalOrders * 0.2).round(), percentage: 20.0),
        CategorySales(category: 'Beauty', revenue: totalRevenue * 0.1, orders: (totalOrders * 0.1).round(), percentage: 10.0),
      ],
      topProducts: [
        TopProduct(id: '1', name: 'Summer Dress', imageUrl: '', revenue: 2500, orders: 45, views: 1200),
        TopProduct(id: '2', name: 'Business Suit', imageUrl: '', revenue: 1800, orders: 12, views: 800),
        TopProduct(id: '3', name: 'Casual Sneakers', imageUrl: '', revenue: 1600, orders: 32, views: 950),
        TopProduct(id: '4', name: 'Evening Gown', imageUrl: '', revenue: 1400, orders: 8, views: 600),
        TopProduct(id: '5', name: 'Kids T-Shirt', imageUrl: '', revenue: 1200, orders: 60, views: 1500),
      ],
    );
  }

  UserAnalytics _getMockUserAnalytics() {
    final random = Random();
    final now = DateTime.now();

    // Generate user activity for last 30 days
    final userActivity = List.generate(30, (index) {
      final date = now.subtract(Duration(days: 29 - index));
      return UserActivity(
        date: date,
        activeUsers: 50 + random.nextInt(200),
        sessions: 100 + random.nextInt(500),
        avgSessionDuration: 5 + random.nextDouble() * 15, // minutes
      );
    });

    return UserAnalytics(
      totalUsers: 5420,
      activeUsers: 1250,
      newUsersToday: 45,
      newUsersWeek: 312,
      newUsersMonth: 1180,
      userRetentionRate: 0.68,
      userActivity: userActivity,
      userLocations: [
        UserLocation(country: 'United States', city: 'New York', users: 850, percentage: 15.7),
        UserLocation(country: 'United States', city: 'Los Angeles', users: 720, percentage: 13.3),
        UserLocation(country: 'Canada', city: 'Toronto', users: 560, percentage: 10.3),
        UserLocation(country: 'United Kingdom', city: 'London', users: 480, percentage: 8.9),
        UserLocation(country: 'Australia', city: 'Sydney', users: 340, percentage: 6.3),
      ],
    );
  }

  InventoryAnalytics _getMockInventoryAnalytics() {
    final random = Random();

    return InventoryAnalytics(
      totalProducts: 1247,
      lowStockProducts: 23,
      outOfStockProducts: 8,
      totalInventoryValue: 125000.00,
      lowStockItems: [
        LowStockProduct(id: '1', name: 'Popular Dress', imageUrl: '', currentStock: 3, minStock: 10, category: 'Women'),
        LowStockProduct(id: '2', name: 'Trending Shoes', imageUrl: '', currentStock: 2, minStock: 15, category: 'Men'),
        LowStockProduct(id: '3', name: 'Kids Jacket', imageUrl: '', currentStock: 5, minStock: 12, category: 'Kids'),
      ],
      productPerformance: List.generate(10, (index) => ProductPerformance(
        id: 'prod_$index',
        name: 'Product ${index + 1}',
        revenue: 1000 + random.nextDouble() * 5000,
        orders: 10 + random.nextInt(100),
        views: 100 + random.nextInt(2000),
        conversionRate: 0.02 + random.nextDouble() * 0.08,
        rating: 3.5 + random.nextDouble() * 1.5,
      )),
    );
  }
}

extension ListExtension<T> on List<T> {
  List<T> takeLast(int count) {
    return length <= count ? this : sublist(length - count);
  }
}