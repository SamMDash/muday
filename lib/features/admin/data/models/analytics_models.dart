import 'package:flutter/material.dart';

/// Model for sales analytics data
/// Comprehensive sales analytics data model
@immutable
class SalesAnalytics {
  final double totalRevenue;
  final double monthlyRevenue;
  final double dailyRevenue;
  final int totalOrders;
  final int monthlyOrders;
  final int dailyOrders;
  final double averageOrderValue;
  final double conversionRate;
  final List<DailySales> dailySalesHistory;
  final List<MonthlySales> monthlySalesHistory;
  final List<TopProduct> topProducts;
  final List<CategorySales> categorySales;

  const SalesAnalytics({
    required this.totalRevenue,
    required this.monthlyRevenue,
    required this.dailyRevenue,
    required this.totalOrders,
    required this.monthlyOrders,
    required this.dailyOrders,
    required this.averageOrderValue,
    required this.conversionRate,
    required this.dailySalesHistory,
    required this.monthlySalesHistory,
    required this.topProducts,
    required this.categorySales,
  });

  /// Creates a copy of this SalesAnalytics with optional new values
  SalesAnalytics copyWith({
    double? totalRevenue,
    double? monthlyRevenue,
    double? dailyRevenue,
    int? totalOrders,
    int? monthlyOrders,
    int? dailyOrders,
    double? averageOrderValue,
    double? conversionRate,
    List<DailySales>? dailySalesHistory,
    List<MonthlySales>? monthlySalesHistory,
    List<TopProduct>? topProducts,
    List<CategorySales>? categorySales,
  }) {
    return SalesAnalytics(
      totalRevenue: totalRevenue ?? this.totalRevenue,
      monthlyRevenue: monthlyRevenue ?? this.monthlyRevenue,
      dailyRevenue: dailyRevenue ?? this.dailyRevenue,
      totalOrders: totalOrders ?? this.totalOrders,
      monthlyOrders: monthlyOrders ?? this.monthlyOrders,
      dailyOrders: dailyOrders ?? this.dailyOrders,
      averageOrderValue: averageOrderValue ?? this.averageOrderValue,
      conversionRate: conversionRate ?? this.conversionRate,
      dailySalesHistory: dailySalesHistory ?? this.dailySalesHistory,
      monthlySalesHistory: monthlySalesHistory ?? this.monthlySalesHistory,
      topProducts: topProducts ?? this.topProducts,
      categorySales: categorySales ?? this.categorySales,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SalesAnalytics &&
          runtimeType == other.runtimeType &&
          totalRevenue == other.totalRevenue &&
          monthlyRevenue == other.monthlyRevenue &&
          dailyRevenue == other.dailyRevenue &&
          totalOrders == other.totalOrders &&
          monthlyOrders == other.monthlyOrders &&
          dailyOrders == other.dailyOrders &&
          averageOrderValue == other.averageOrderValue &&
          conversionRate == other.conversionRate &&
          dailySalesHistory == other.dailySalesHistory &&
          monthlySalesHistory == other.monthlySalesHistory &&
          topProducts == other.topProducts &&
          categorySales == other.categorySales;

  @override
  int get hashCode => Object.hash(
    totalRevenue,
    monthlyRevenue,
    dailyRevenue,
    totalOrders,
    monthlyOrders,
    dailyOrders,
    averageOrderValue,
    conversionRate,
    dailySalesHistory,
    monthlySalesHistory,
    topProducts,
    categorySales,
  );
  factory SalesAnalytics.fromJson(Map<String, dynamic> json) {
    return SalesAnalytics(
      totalRevenue: (json['totalRevenue'] ?? 0).toDouble(),
      monthlyRevenue: (json['monthlyRevenue'] ?? 0).toDouble(),
      dailyRevenue: (json['dailyRevenue'] ?? 0).toDouble(),
      totalOrders: json['totalOrders'] ?? 0,
      monthlyOrders: json['monthlyOrders'] ?? 0,
      dailyOrders: json['dailyOrders'] ?? 0,
      averageOrderValue: (json['averageOrderValue'] ?? 0).toDouble(),
      conversionRate: (json['conversionRate'] ?? 0).toDouble(),
      dailySalesHistory:
          (json['dailySalesHistory'] as List? ?? [])
              .map((e) => DailySales.fromJson(e))
              .toList(),
      monthlySalesHistory:
          (json['monthlySalesHistory'] as List? ?? [])
              .map((e) => MonthlySales.fromJson(e))
              .toList(),
      topProducts:
          (json['topProducts'] as List? ?? [])
              .map((e) => TopProduct.fromJson(e))
              .toList(),
      categorySales:
          (json['categorySales'] as List? ?? [])
              .map((e) => CategorySales.fromJson(e))
              .toList(),
    );
  }
}

/// Model for daily sales data
class DailySales {
  final DateTime date;
  final double revenue;
  final int orders;

  DailySales({required this.date, required this.revenue, required this.orders});

  factory DailySales.fromJson(Map<String, dynamic> json) {
    return DailySales(
      date: DateTime.parse(json['date']),
      revenue: (json['revenue'] ?? 0).toDouble(),
      orders: json['orders'] ?? 0,
    );
  }
}

/// Model for monthly sales data
class MonthlySales {
  final String month;
  final int year;
  final double revenue;
  final int orders;
  final double growthRate;

  MonthlySales({
    required this.month,
    required this.year,
    required this.revenue,
    required this.orders,
    required this.growthRate,
  });

  factory MonthlySales.fromJson(Map<String, dynamic> json) {
    return MonthlySales(
      month: json['month'] ?? '',
      year: json['year'] ?? DateTime.now().year,
      revenue: (json['revenue'] ?? 0).toDouble(),
      orders: json['orders'] ?? 0,
      growthRate: (json['growthRate'] ?? 0).toDouble(),
    );
  }
}

/// Model for top-selling products
class TopProduct {
  final String id;
  final String name;
  final String imageUrl;
  final double revenue;
  final int unitsSold;
  final double averageRating;

  TopProduct({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.revenue,
    required this.unitsSold,
    required this.averageRating,
  });

  factory TopProduct.fromJson(Map<String, dynamic> json) {
    return TopProduct(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      revenue: (json['revenue'] ?? 0).toDouble(),
      unitsSold: json['unitsSold'] ?? 0,
      averageRating: (json['averageRating'] ?? 0).toDouble(),
    );
  }
}

/// Model for category sales data
class CategorySales {
  final String categoryName;
  final double revenue;
  final int orders;
  final double percentage;
  final Color color;

  CategorySales({
    required this.categoryName,
    required this.revenue,
    required this.orders,
    required this.percentage,
    required this.color,
  });

  factory CategorySales.fromJson(Map<String, dynamic> json) {
    return CategorySales(
      categoryName: json['categoryName'] ?? '',
      revenue: (json['revenue'] ?? 0).toDouble(),
      orders: json['orders'] ?? 0,
      percentage: (json['percentage'] ?? 0).toDouble(),
      color: _getCategoryColor(json['categoryName'] ?? ''),
    );
  }

  static Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'habesha-kemis':
        return Colors.pink.shade400;
      case 'chiffon':
        return Colors.blue.shade400;
      case 'children':
        return Colors.orange.shade400;
      case 'accessories':
        return Colors.purple.shade400;
      case 'electronics':
        return Colors.teal.shade400;
      default:
        return Colors.grey.shade400;
    }
  }
}

/// Model for user behavior analytics
class UserAnalytics {
  final int totalUsers;
  final int activeUsers;
  final int newUsers;
  final double retentionRate;
  final double bounceRate;
  final Duration averageSessionDuration;
  final List<UserEngagement> engagementData;
  final List<TrafficSource> trafficSources;

  UserAnalytics({
    required this.totalUsers,
    required this.activeUsers,
    required this.newUsers,
    required this.retentionRate,
    required this.bounceRate,
    required this.averageSessionDuration,
    required this.engagementData,
    required this.trafficSources,
  });

  factory UserAnalytics.fromJson(Map<String, dynamic> json) {
    return UserAnalytics(
      totalUsers: json['totalUsers'] ?? 0,
      activeUsers: json['activeUsers'] ?? 0,
      newUsers: json['newUsers'] ?? 0,
      retentionRate: (json['retentionRate'] ?? 0).toDouble(),
      bounceRate: (json['bounceRate'] ?? 0).toDouble(),
      averageSessionDuration: Duration(
        seconds: json['averageSessionDuration'] ?? 0,
      ),
      engagementData:
          (json['engagementData'] as List? ?? [])
              .map((e) => UserEngagement.fromJson(e))
              .toList(),
      trafficSources:
          (json['trafficSources'] as List? ?? [])
              .map((e) => TrafficSource.fromJson(e))
              .toList(),
    );
  }
}

/// Model for user engagement metrics
class UserEngagement {
  final DateTime date;
  final int pageViews;
  final int uniqueUsers;
  final Duration averageTime;

  UserEngagement({
    required this.date,
    required this.pageViews,
    required this.uniqueUsers,
    required this.averageTime,
  });

  factory UserEngagement.fromJson(Map<String, dynamic> json) {
    return UserEngagement(
      date: DateTime.parse(json['date']),
      pageViews: json['pageViews'] ?? 0,
      uniqueUsers: json['uniqueUsers'] ?? 0,
      averageTime: Duration(seconds: json['averageTime'] ?? 0),
    );
  }
}

/// Model for traffic source analytics
class TrafficSource {
  final String source;
  final int users;
  final double percentage;
  final Color color;

  TrafficSource({
    required this.source,
    required this.users,
    required this.percentage,
    required this.color,
  });

  factory TrafficSource.fromJson(Map<String, dynamic> json) {
    return TrafficSource(
      source: json['source'] ?? '',
      users: json['users'] ?? 0,
      percentage: (json['percentage'] ?? 0).toDouble(),
      color: _getSourceColor(json['source'] ?? ''),
    );
  }

  static Color _getSourceColor(String source) {
    switch (source.toLowerCase()) {
      case 'direct':
        return Colors.blue.shade400;
      case 'search':
        return Colors.green.shade400;
      case 'social':
        return Colors.purple.shade400;
      case 'email':
        return Colors.orange.shade400;
      case 'referral':
        return Colors.teal.shade400;
      default:
        return Colors.grey.shade400;
    }
  }
}

/// Model for inventory analytics
class InventoryAnalytics {
  final int totalProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final double totalInventoryValue;
  final List<InventoryAlert> alerts;
  final List<StockMovement> recentMovements;

  InventoryAnalytics({
    required this.totalProducts,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.totalInventoryValue,
    required this.alerts,
    required this.recentMovements,
  });

  factory InventoryAnalytics.fromJson(Map<String, dynamic> json) {
    return InventoryAnalytics(
      totalProducts: json['totalProducts'] ?? 0,
      lowStockProducts: json['lowStockProducts'] ?? 0,
      outOfStockProducts: json['outOfStockProducts'] ?? 0,
      totalInventoryValue: (json['totalInventoryValue'] ?? 0).toDouble(),
      alerts:
          (json['alerts'] as List? ?? [])
              .map((e) => InventoryAlert.fromJson(e))
              .toList(),
      recentMovements:
          (json['recentMovements'] as List? ?? [])
              .map((e) => StockMovement.fromJson(e))
              .toList(),
    );
  }
}

/// Model for inventory alerts
class InventoryAlert {
  final String productId;
  final String productName;
  final int currentStock;
  final int reorderLevel;
  final AlertSeverity severity;

  InventoryAlert({
    required this.productId,
    required this.productName,
    required this.currentStock,
    required this.reorderLevel,
    required this.severity,
  });

  factory InventoryAlert.fromJson(Map<String, dynamic> json) {
    return InventoryAlert(
      productId: json['productId'] ?? '',
      productName: json['productName'] ?? '',
      currentStock: json['currentStock'] ?? 0,
      reorderLevel: json['reorderLevel'] ?? 0,
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
        orElse: () => AlertSeverity.medium,
      ),
    );
  }
}

/// Model for stock movements
class StockMovement {
  final String productName;
  final int quantity;
  final MovementType type;
  final DateTime timestamp;

  StockMovement({
    required this.productName,
    required this.quantity,
    required this.type,
    required this.timestamp,
  });

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    return StockMovement(
      productName: json['productName'] ?? '',
      quantity: json['quantity'] ?? 0,
      type: MovementType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MovementType.sale,
      ),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

/// Enums for analytics models
enum AlertSeverity { low, medium, high, critical }

enum MovementType { sale, restock, adjustment, returned }
