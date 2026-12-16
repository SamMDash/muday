import 'package:flutter/material.dart';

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
  final bool conversionRateAvailable;
  final double revenueGrowth;
  final double orderGrowth;
  final List<DailySales> dailySalesHistory;
  final List<MonthlySales> monthlySalesHistory;
  final List<TopProduct> topProducts;
  final List<CategorySales> categorySales;
  final List<PaymentMethodMetric> paymentMethods;

  const SalesAnalytics({
    required this.totalRevenue,
    required this.monthlyRevenue,
    required this.dailyRevenue,
    required this.totalOrders,
    required this.monthlyOrders,
    required this.dailyOrders,
    required this.averageOrderValue,
    required this.conversionRate,
    this.conversionRateAvailable = false,
    this.revenueGrowth = 0.0,
    this.orderGrowth = 0.0,
    required this.dailySalesHistory,
    required this.monthlySalesHistory,
    required this.topProducts,
    required this.categorySales,
    this.paymentMethods = const [],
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
    bool? conversionRateAvailable,
    double? revenueGrowth,
    double? orderGrowth,
    List<DailySales>? dailySalesHistory,
    List<MonthlySales>? monthlySalesHistory,
    List<TopProduct>? topProducts,
    List<CategorySales>? categorySales,
    List<PaymentMethodMetric>? paymentMethods,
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
      conversionRateAvailable: conversionRateAvailable ?? this.conversionRateAvailable,
      revenueGrowth: revenueGrowth ?? this.revenueGrowth,
      orderGrowth: orderGrowth ?? this.orderGrowth,
      dailySalesHistory: dailySalesHistory ?? this.dailySalesHistory,
      monthlySalesHistory: monthlySalesHistory ?? this.monthlySalesHistory,
      topProducts: topProducts ?? this.topProducts,
      categorySales: categorySales ?? this.categorySales,
      paymentMethods: paymentMethods ?? this.paymentMethods,
    );
  }

  factory SalesAnalytics.fromJson(Map<String, dynamic> json) {
    return SalesAnalytics(
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      monthlyRevenue: (json['monthlyRevenue'] as num?)?.toDouble() ?? 0.0,
      dailyRevenue: (json['dailyRevenue'] as num?)?.toDouble() ?? 0.0,
      totalOrders: json['totalOrders'] is int ? json['totalOrders'] : int.tryParse(json['totalOrders']?.toString() ?? '') ?? 0,
      monthlyOrders: json['monthlyOrders'] is int ? json['monthlyOrders'] : int.tryParse(json['monthlyOrders']?.toString() ?? '') ?? 0,
      dailyOrders: json['dailyOrders'] is int ? json['dailyOrders'] : int.tryParse(json['dailyOrders']?.toString() ?? '') ?? 0,
      averageOrderValue: (json['averageOrderValue'] as num?)?.toDouble() ?? 0.0,
      conversionRate: (json['conversionRate'] as num?)?.toDouble() ?? 0.0,
      conversionRateAvailable: json['conversionRateAvailable'] == true,
      revenueGrowth: (json['revenueGrowth'] as num?)?.toDouble() ?? 0.0,
      orderGrowth: (json['orderGrowth'] as num?)?.toDouble() ?? 0.0,
      dailySalesHistory: (json['dailySalesHistory'] as List? ?? [])
          .map((e) => DailySales.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      monthlySalesHistory: (json['monthlySalesHistory'] as List? ?? [])
          .map((e) => MonthlySales.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      topProducts: (json['topProducts'] as List? ?? [])
          .map((e) => TopProduct.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      categorySales: (json['categorySales'] as List? ?? [])
          .map((e) => CategorySales.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      paymentMethods: (json['paymentMethods'] as List? ?? [])
          .map((e) => PaymentMethodMetric.fromJson(Map<String, dynamic>.from(e)))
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
      date: json['date'] is DateTime
          ? json['date']
          : DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      orders: json['orders'] is int ? json['orders'] : int.tryParse(json['orders']?.toString() ?? '') ?? 0,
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
      month: json['month']?.toString() ?? '',
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '') ?? DateTime.now().year,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      orders: json['orders'] is int ? json['orders'] : int.tryParse(json['orders']?.toString() ?? '') ?? 0,
      growthRate: (json['growthRate'] as num?)?.toDouble() ?? 0.0,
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
  final double price;

  TopProduct({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.revenue,
    required this.unitsSold,
    required this.averageRating,
    this.price = 0.0,
    this.currency = 'ETB',
  });

  factory TopProduct.fromJson(Map<String, dynamic> json) {
    return TopProduct(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString() ?? '',
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      unitsSold: json['unitsSold'] is int ? json['unitsSold'] : int.tryParse(json['unitsSold']?.toString() ?? '') ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString().toUpperCase() ?? 'ETB',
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
    final cat = json['categoryName']?.toString() ?? 'Other';
    return CategorySales(
      categoryName: cat,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      orders: json['orders'] is int ? json['orders'] : int.tryParse(json['orders']?.toString() ?? '') ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      color: _getCategoryColor(cat),
    );
  }

  static Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'habesha-kemis':
      case 'habesha kemis':
      case 'traditional':
        return const Color(0xFFD4AF37); // Warm Gold
      case 'women':
      case 'chiffon':
        return const Color(0xFFE91E63);
      case 'men':
        return const Color(0xFF1976D2);
      case 'children':
      case 'kids':
        return const Color(0xFFFF9800);
      case 'accessories':
      case 'jewelry':
        return const Color(0xFF9C27B0);
      case 'shoes':
      case 'footwear':
        return const Color(0xFF009688);
      case 'leather':
        return const Color(0xFF795548);
      default:
        return const Color(0xFF607D8B);
    }
  }
}

/// Model for payment method breakdown
class PaymentMethodMetric {
  final String method;
  final int count;
  final double totalAmount;
  final double percentage;
  final Color color;

  PaymentMethodMetric({
    required this.method,
    required this.count,
    required this.totalAmount,
    required this.percentage,
    required this.color,
  });

  factory PaymentMethodMetric.fromJson(Map<String, dynamic> json) {
    final method = json['method']?.toString() ?? 'Other';
    return PaymentMethodMetric(
      method: method,
      count: json['count'] is int ? json['count'] : int.tryParse(json['count']?.toString() ?? '') ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      color: _getMethodColor(method),
    );
  }

  static Color _getMethodColor(String method) {
    final m = method.toLowerCase();
    if (m.contains('telebirr')) return const Color(0xFF0088CC);
    if (m.contains('cbe') || m.contains('birr')) return const Color(0xFF6A1B9A);
    if (m.contains('stripe') || m.contains('card') || m.contains('credit')) return const Color(0xFF635BFF);
    if (m.contains('cash') || m.contains('delivery') || m.contains('cod')) return const Color(0xFF2E7D32);
    if (m.contains('paypal')) return const Color(0xFF003087);
    return const Color(0xFF757575);
  }
}

/// Model for user behavior analytics
class UserAnalytics {
  final int totalUsers;
  final int activeUsers;
  final int newUsers;
  final int buyerCount;
  final int sellerCount;
  final int verifiedSellerCount;
  final int adminCount;
  final double retentionRate;
  final double userGrowth;
  final double bounceRate;
  final Duration averageSessionDuration;
  final List<UserEngagement> engagementData;
  final List<TrafficSource> trafficSources;

  UserAnalytics({
    required this.totalUsers,
    required this.activeUsers,
    required this.newUsers,
    this.buyerCount = 0,
    this.sellerCount = 0,
    this.verifiedSellerCount = 0,
    this.adminCount = 0,
    required this.retentionRate,
    this.userGrowth = 0.0,
    required this.bounceRate,
    required this.averageSessionDuration,
    required this.engagementData,
    required this.trafficSources,
  });

  factory UserAnalytics.fromJson(Map<String, dynamic> json) {
    return UserAnalytics(
      totalUsers: json['totalUsers'] is int ? json['totalUsers'] : int.tryParse(json['totalUsers']?.toString() ?? '') ?? 0,
      activeUsers: json['activeUsers'] is int ? json['activeUsers'] : int.tryParse(json['activeUsers']?.toString() ?? '') ?? 0,
      newUsers: json['newUsers'] is int ? json['newUsers'] : int.tryParse(json['newUsers']?.toString() ?? '') ?? 0,
      buyerCount: json['buyerCount'] is int ? json['buyerCount'] : int.tryParse(json['buyerCount']?.toString() ?? '') ?? 0,
      sellerCount: json['sellerCount'] is int ? json['sellerCount'] : int.tryParse(json['sellerCount']?.toString() ?? '') ?? 0,
      verifiedSellerCount: json['verifiedSellerCount'] is int ? json['verifiedSellerCount'] : int.tryParse(json['verifiedSellerCount']?.toString() ?? '') ?? 0,
      adminCount: json['adminCount'] is int ? json['adminCount'] : int.tryParse(json['adminCount']?.toString() ?? '') ?? 0,
      retentionRate: (json['retentionRate'] as num?)?.toDouble() ?? 0.0,
      userGrowth: (json['userGrowth'] as num?)?.toDouble() ?? 0.0,
      bounceRate: (json['bounceRate'] as num?)?.toDouble() ?? 0.0,
      averageSessionDuration: Duration(
        seconds: (json['averageSessionDuration'] as num?)?.toInt() ?? 0,
      ),
      engagementData: (json['engagementData'] as List? ?? [])
          .map((e) => UserEngagement.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      trafficSources: (json['trafficSources'] as List? ?? [])
          .map((e) => TrafficSource.fromJson(Map<String, dynamic>.from(e)))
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
      date: json['date'] is DateTime
          ? json['date']
          : DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      pageViews: json['pageViews'] is int ? json['pageViews'] : int.tryParse(json['pageViews']?.toString() ?? '') ?? 0,
      uniqueUsers: json['uniqueUsers'] is int ? json['uniqueUsers'] : int.tryParse(json['uniqueUsers']?.toString() ?? '') ?? 0,
      averageTime: Duration(seconds: (json['averageTime'] as num?)?.toInt() ?? 0),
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
    final s = json['source']?.toString() ?? 'Direct';
    return TrafficSource(
      source: s,
      users: json['users'] is int ? json['users'] : int.tryParse(json['users']?.toString() ?? '') ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      color: _getSourceColor(s),
    );
  }

  static Color _getSourceColor(String source) {
    switch (source.toLowerCase()) {
      case 'direct':
      case 'mobile app':
        return Colors.blue.shade500;
      case 'search':
      case 'google':
        return Colors.green.shade500;
      case 'social':
      case 'telegram':
      case 'instagram':
        return Colors.purple.shade500;
      case 'email':
      case 'newsletter':
        return Colors.orange.shade500;
      case 'referral':
      case 'affiliate':
        return Colors.teal.shade500;
      default:
        return Colors.grey.shade500;
    }
  }
}

/// Model for inventory analytics
class InventoryAnalytics {
  final int totalProducts;
  final int inStockProducts;
  final int lowStockProducts;
  final int outOfStockProducts;
  final double totalInventoryValue;
  final List<InventoryAlert> alerts;
  final List<StockMovement> recentMovements;
  final Map<String, int> stockByCategory;

  InventoryAnalytics({
    required this.totalProducts,
    this.inStockProducts = 0,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.totalInventoryValue,
    required this.alerts,
    required this.recentMovements,
    this.stockByCategory = const {},
  });

  factory InventoryAnalytics.fromJson(Map<String, dynamic> json) {
    return InventoryAnalytics(
      totalProducts: json['totalProducts'] is int ? json['totalProducts'] : int.tryParse(json['totalProducts']?.toString() ?? '') ?? 0,
      inStockProducts: json['inStockProducts'] is int ? json['inStockProducts'] : int.tryParse(json['inStockProducts']?.toString() ?? '') ?? 0,
      lowStockProducts: json['lowStockProducts'] is int ? json['lowStockProducts'] : int.tryParse(json['lowStockProducts']?.toString() ?? '') ?? 0,
      outOfStockProducts: json['outOfStockProducts'] is int ? json['outOfStockProducts'] : int.tryParse(json['outOfStockProducts']?.toString() ?? '') ?? 0,
      totalInventoryValue: (json['totalInventoryValue'] as num?)?.toDouble() ?? 0.0,
      alerts: (json['alerts'] as List? ?? [])
          .map((e) => InventoryAlert.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      recentMovements: (json['recentMovements'] as List? ?? [])
          .map((e) => StockMovement.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      stockByCategory: (json['stockByCategory'] as Map? ?? {})
          .map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0)),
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
  final String? imageUrl;
  final double price;
  final String currency;

  InventoryAlert({
    required this.productId,
    required this.productName,
    required this.currentStock,
    required this.reorderLevel,
    required this.severity,
    this.imageUrl,
    this.price = 0.0,
  });

  factory InventoryAlert.fromJson(Map<String, dynamic> json) {
    return InventoryAlert(
      productId: json['productId']?.toString() ?? json['product_id']?.toString() ?? '',
      productName: json['productName']?.toString() ?? json['name']?.toString() ?? 'Product',
      currentStock: json['currentStock'] is int ? json['currentStock'] : int.tryParse(json['currentStock']?.toString() ?? '') ?? 0,
      reorderLevel: json['reorderLevel'] is int ? json['reorderLevel'] : int.tryParse(json['reorderLevel']?.toString() ?? '') ?? 5,
      severity: AlertSeverity.values.firstWhere(
        (e) => e.name == json['severity'],
        orElse: () => AlertSeverity.medium,
      ),
      imageUrl: json['imageUrl']?.toString() ?? json['image_url']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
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
      productName: json['productName']?.toString() ?? json['product_name']?.toString() ?? 'Product',
      quantity: json['quantity'] is int ? json['quantity'] : int.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      type: MovementType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MovementType.sale,
      ),
      timestamp: json['timestamp'] is DateTime
          ? json['timestamp']
          : DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Enums for analytics models
enum AlertSeverity { low, medium, high, critical }

enum MovementType { sale, restock, adjustment, returned }
