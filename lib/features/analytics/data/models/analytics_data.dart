import 'package:json_annotation/json_annotation.dart';

part 'analytics_data.g.dart';

@JsonSerializable()
class SalesAnalytics {
  final double totalRevenue;
  final double dailyRevenue;
  final double weeklyRevenue;
  final double monthlyRevenue;
  final int totalOrders;
  final int dailyOrders;
  final int weeklyOrders;
  final int monthlyOrders;
  final double averageOrderValue;
  final List<DailySales> dailySales;
  final List<CategorySales> categorySales;
  final List<TopProduct> topProducts;

  SalesAnalytics({
    required this.totalRevenue,
    required this.dailyRevenue,
    required this.weeklyRevenue,
    required this.monthlyRevenue,
    required this.totalOrders,
    required this.dailyOrders,
    required this.weeklyOrders,
    required this.monthlyOrders,
    required this.averageOrderValue,
    required this.dailySales,
    required this.categorySales,
    required this.topProducts,
  });

  factory SalesAnalytics.fromJson(Map<String, dynamic> json) => _$SalesAnalyticsFromJson(json);
  Map<String, dynamic> toJson() => _$SalesAnalyticsToJson(this);
}

@JsonSerializable()
class DailySales {
  final DateTime date;
  final double revenue;
  final int orders;

  DailySales({
    required this.date,
    required this.revenue,
    required this.orders,
  });

  factory DailySales.fromJson(Map<String, dynamic> json) => _$DailySalesFromJson(json);
  Map<String, dynamic> toJson() => _$DailySalesToJson(this);
}

@JsonSerializable()
class CategorySales {
  final String category;
  final double revenue;
  final int orders;
  final double percentage;

  CategorySales({
    required this.category,
    required this.revenue,
    required this.orders,
    required this.percentage,
  });

  factory CategorySales.fromJson(Map<String, dynamic> json) => _$CategorySalesFromJson(json);
  Map<String, dynamic> toJson() => _$CategorySalesToJson(this);
}

@JsonSerializable()
class TopProduct {
  final String id;
  final String name;
  final String imageUrl;
  final double revenue;
  final int orders;
  final int views;

  TopProduct({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.revenue,
    required this.orders,
    required this.views,
  });

  factory TopProduct.fromJson(Map<String, dynamic> json) => _$TopProductFromJson(json);
  Map<String, dynamic> toJson() => _$TopProductToJson(this);
}

@JsonSerializable()
class UserAnalytics {
  final int totalUsers;
  final int activeUsers;
  final int newUsersToday;
  final int newUsersWeek;
  final int newUsersMonth;
  final double userRetentionRate;
  final List<UserActivity> userActivity;
  final List<UserLocation> userLocations;

  UserAnalytics({
    required this.totalUsers,
    required this.activeUsers,
    required this.newUsersToday,
    required this.newUsersWeek,
    required this.newUsersMonth,
    required this.userRetentionRate,
    required this.userActivity,
    required this.userLocations,
  });

  factory UserAnalytics.fromJson(Map<String, dynamic> json) => _$UserAnalyticsFromJson(json);
  Map<String, dynamic> toJson() => _$UserAnalyticsToJson(this);
}

@JsonSerializable()
class UserActivity {
  final DateTime date;
  final int activeUsers;
  final int sessions;
  final double avgSessionDuration;

  UserActivity({
    required this.date,
    required this.activeUsers,
    required this.sessions,
    required this.avgSessionDuration,
  });

  factory UserActivity.fromJson(Map<String, dynamic> json) => _$UserActivityFromJson(json);
  Map<String, dynamic> toJson() => _$UserActivityToJson(this);
}

@JsonSerializable()
class UserLocation {
  final String country;
  final String city;
  final int users;
  final double percentage;

  UserLocation({
    required this.country,
    required this.city,
    required this.users,
    required this.percentage,
  });

  factory UserLocation.fromJson(Map<String, dynamic> json) => _$UserLocationFromJson(json);
  Map<String, dynamic> toJson() => _$UserLocationToJson(this);
}

@JsonSerializable()
class InventoryAnalytics {
  final int totalProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final double totalInventoryValue;
  final List<LowStockProduct> lowStockItems;
  final List<ProductPerformance> productPerformance;

  InventoryAnalytics({
    required this.totalProducts,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.totalInventoryValue,
    required this.lowStockItems,
    required this.productPerformance,
  });

  factory InventoryAnalytics.fromJson(Map<String, dynamic> json) => _$InventoryAnalyticsFromJson(json);
  Map<String, dynamic> toJson() => _$InventoryAnalyticsToJson(this);
}

@JsonSerializable()
class LowStockProduct {
  final String id;
  final String name;
  final String imageUrl;
  final int currentStock;
  final int minStock;
  final String category;

  LowStockProduct({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.currentStock,
    required this.minStock,
    required this.category,
  });

  factory LowStockProduct.fromJson(Map<String, dynamic> json) => _$LowStockProductFromJson(json);
  Map<String, dynamic> toJson() => _$LowStockProductToJson(this);
}

@JsonSerializable()
class ProductPerformance {
  final String id;
  final String name;
  final double revenue;
  final int orders;
  final int views;
  final double conversionRate;
  final double rating;

  ProductPerformance({
    required this.id,
    required this.name,
    required this.revenue,
    required this.orders,
    required this.views,
    required this.conversionRate,
    required this.rating,
  });

  factory ProductPerformance.fromJson(Map<String, dynamic> json) => _$ProductPerformanceFromJson(json);
  Map<String, dynamic> toJson() => _$ProductPerformanceToJson(this);
}