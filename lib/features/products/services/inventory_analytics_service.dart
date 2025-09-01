import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('InventoryAnalytics');

/// Professional Inventory Analytics Service
/// Provides advanced inventory tracking, forecasting, and optimization
class InventoryAnalyticsService {
  final String baseUrl;
  final http.Client _client;
  final ProductService _productService;

  InventoryAnalyticsService({
    String? baseUrl,
    http.Client? client,
    ProductService? productService,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.apiUrl,
    _client = client ?? http.Client(),
    _productService = productService ?? ProductService();

  /// Get comprehensive inventory analytics
  Future<Map<String, dynamic>> getInventoryAnalytics({
    String timeRange = '30d',
    String? categoryId,
    String? brandId,
  }) async {
    try {
      // Get all products for analysis
      final products = await _getAllProducts();
      
      // Calculate various analytics
      final analytics = {
        'summary': _calculateSummaryMetrics(products),
        'stockLevels': _analyzeStockLevels(products),
        'turnoverAnalysis': _analyzeTurnover(products),
        'categoryBreakdown': _analyzeCategoryBreakdown(products),
        'reorderRecommendations': _generateReorderRecommendations(products),
        'deadStock': _identifyDeadStock(products),
        'topMovers': _identifyTopMovers(products),
        'stockAlerts': _generateStockAlerts(products),
        'demandForecasting': await _generateDemandForecast(products),
        'profitabilityAnalysis': _analyzeProfitability(products),
        'seasonalTrends': _analyzeSeasonalTrends(products),
      };

      // Cache the results
      await _cacheAnalytics(analytics);
      
      return analytics;
    } catch (e) {
      logger.e('Error calculating inventory analytics: $e');
      
      // Return cached data if available
      return await _getCachedAnalytics() ?? _getEmptyAnalytics();
    }
  }

  /// Get real-time stock levels for critical monitoring
  Future<Map<String, dynamic>> getRealTimeStockLevels() async {
    try {
      final products = await _getAllProducts();
      
      return {
        'outOfStock': products.where((p) => p.countInStock == 0).length,
        'lowStock': products.where((p) => p.countInStock > 0 && p.countInStock <= _getLowStockThreshold(p)).length,
        'adequate': products.where((p) => p.countInStock > _getLowStockThreshold(p)).length,
        'criticalItems': products
            .where((p) => p.countInStock <= 5)
            .map((p) => {
                'id': p.id,
                'name': p.name,
                'stock': p.countInStock,
                'category': p.category,
                'rating': p.rating,
                'salesVelocity': _calculateSalesVelocity(p),
              })
            .toList(),
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      logger.e('Error getting real-time stock levels: $e');
      return {};
    }
  }

  /// Generate intelligent reorder recommendations
  Future<List<Map<String, dynamic>>> generateReorderRecommendations() async {
    try {
      final products = await _getAllProducts();
      final recommendations = <Map<String, dynamic>>[];

      for (final product in products) {
        final reorderPoint = _calculateReorderPoint(product);
        final recommendedQuantity = _calculateRecommendedOrderQuantity(product);
        
        if (product.countInStock <= reorderPoint) {
          recommendations.add({
            'productId': product.id,
            'productName': product.name,
            'currentStock': product.countInStock,
            'reorderPoint': reorderPoint,
            'recommendedQuantity': recommendedQuantity,
            'priority': _calculateReorderPriority(product),
            'estimatedCost': product.price * recommendedQuantity,
            'leadTime': _estimateLeadTime(product),
            'salesVelocity': _calculateSalesVelocity(product),
            'reasoning': _generateReorderReasoning(product, reorderPoint, recommendedQuantity),
          });
        }
      }

      // Sort by priority (high to low)
      recommendations.sort((a, b) => b['priority'].compareTo(a['priority']));
      
      return recommendations;
    } catch (e) {
      logger.e('Error generating reorder recommendations: $e');
      return [];
    }
  }

  /// Analyze inventory turnover and efficiency
  Map<String, dynamic> _analyzeTurnover(List<Product> products) {
    final turnoverData = <String, dynamic>{};
    final categoryTurnover = <String, double>{};
    
    for (final product in products) {
      final velocity = _calculateSalesVelocity(product);
      final turnover = product.countInStock > 0 ? velocity / product.countInStock : 0.0;
      
      categoryTurnover[product.category] = 
          (categoryTurnover[product.category] ?? 0.0) + turnover;
    }

    // Calculate average turnover by category
    categoryTurnover.forEach((category, totalTurnover) {
      final categoryProducts = products.where((p) => p.category == category).length;
      categoryTurnover[category] = categoryProducts > 0 ? totalTurnover / categoryProducts : 0.0;
    });

    return {
      'categoryTurnover': categoryTurnover,
      'fastMoving': products.where((p) => _calculateSalesVelocity(p) > 10).length,
      'slowMoving': products.where((p) => _calculateSalesVelocity(p) < 1 && p.countInStock > 0).length,
      'averageTurnover': _calculateAverageTurnover(products),
    };
  }

  /// Generate demand forecasting using historical patterns
  Future<Map<String, dynamic>> _generateDemandForecast(List<Product> products) async {
    final forecasts = <String, dynamic>{};
    
    for (final product in products) {
      final historicalData = await _getHistoricalSalesData(product.id);
      final forecast = _predictFutureDemand(historicalData, product);
      
      forecasts[product.id] = {
        'productName': product.name,
        'next7Days': forecast['next7Days'],
        'next30Days': forecast['next30Days'],
        'next90Days': forecast['next90Days'],
        'confidence': forecast['confidence'],
        'trend': forecast['trend'], // 'increasing', 'decreasing', 'stable'
      };
    }
    
    return forecasts;
  }

  /// Analyze profitability by product and category
  Map<String, dynamic> _analyzeProfitability(List<Product> products) {
    final categoryProfits = <String, double>{};
    final categoryMargins = <String, double>{};
    
    for (final product in products) {
      final estimatedCost = product.price * 0.6; // Assume 40% margin
      final profit = (product.price - estimatedCost) * product.countInStock;
      final margin = ((product.price - estimatedCost) / product.price) * 100;
      
      categoryProfits[product.category] = 
          (categoryProfits[product.category] ?? 0.0) + profit;
      categoryMargins[product.category] = 
          (categoryMargins[product.category] ?? 0.0) + margin;
    }

    // Calculate average margins
    categoryMargins.forEach((category, totalMargin) {
      final categoryProducts = products.where((p) => p.category == category).length;
      categoryMargins[category] = categoryProducts > 0 ? totalMargin / categoryProducts : 0.0;
    });

    return {
      'categoryProfits': categoryProfits,
      'categoryMargins': categoryMargins,
      'topProfitableCategories': _sortMapByValue(categoryProfits).take(5).toList(),
      'highestMarginProducts': products
          .where((p) => p.discount == null || p.discount! < 0.1)
          .toList()
        ..sort((a, b) => b.price.compareTo(a.price)),
    };
  }

  /// Analyze seasonal trends and patterns
  Map<String, dynamic> _analyzeSeasonalTrends(List<Product> products) {
    final seasonalData = <String, Map<String, dynamic>>{};
    
    // Group by category and analyze seasonal patterns
    final categoryGroups = _groupProductsByCategory(products);
    
    categoryGroups.forEach((category, categoryProducts) {
      final trends = _detectSeasonalTrends(categoryProducts);
      seasonalData[category] = {
        'peakSeason': trends['peakSeason'],
        'lowSeason': trends['lowSeason'],
        'yearRoundDemand': trends['yearRoundDemand'],
        'recommendations': trends['recommendations'],
      };
    });

    return {
      'categoryTrends': seasonalData,
      'upcomingPeakCategories': _identifyUpcomingPeakCategories(seasonalData),
      'preparationRecommendations': _generateSeasonalRecommendations(seasonalData),
    };
  }

  /// Calculate summary metrics
  Map<String, dynamic> _calculateSummaryMetrics(List<Product> products) {
    final totalProducts = products.length;
    final totalValue = products.fold<double>(0, (sum, p) => sum + (p.price * p.countInStock));
    final averageStockLevel = products.isNotEmpty 
        ? products.fold<int>(0, (sum, p) => sum + p.countInStock) / totalProducts 
        : 0.0;

    return {
      'totalProducts': totalProducts,
      'totalInventoryValue': totalValue,
      'averageStockLevel': averageStockLevel,
      'stockValue': _calculateStockValueDistribution(products),
      'lastUpdated': DateTime.now().toIso8601String(),
    };
  }

  /// Analyze stock levels across different categories
  Map<String, dynamic> _analyzeStockLevels(List<Product> products) {
    final stockLevels = <String, Map<String, int>>{};
    
    for (final product in products) {
      final category = product.category;
      stockLevels[category] ??= {'outOfStock': 0, 'lowStock': 0, 'adequate': 0, 'overstock': 0};
      
      if (product.countInStock == 0) {
        stockLevels[category]!['outOfStock'] = stockLevels[category]!['outOfStock']! + 1;
      } else if (product.countInStock <= _getLowStockThreshold(product)) {
        stockLevels[category]!['lowStock'] = stockLevels[category]!['lowStock']! + 1;
      } else if (product.countInStock >= _getOverstockThreshold(product)) {
        stockLevels[category]!['overstock'] = stockLevels[category]!['overstock']! + 1;
      } else {
        stockLevels[category]!['adequate'] = stockLevels[category]!['adequate']! + 1;
      }
    }

    return stockLevels;
  }

  /// Generate stock alerts for critical situations
  List<Map<String, dynamic>> _generateStockAlerts(List<Product> products) {
    final alerts = <Map<String, dynamic>>[];
    
    for (final product in products) {
      // Out of stock alert
      if (product.countInStock == 0) {
        alerts.add({
          'type': 'out_of_stock',
          'severity': 'critical',
          'productId': product.id,
          'productName': product.name,
          'category': product.category,
          'message': 'Product is completely out of stock',
          'recommendedAction': 'Immediate reorder required',
          'estimatedLostSales': _calculateEstimatedLostSales(product),
        });
      }
      // Low stock alert
      else if (product.countInStock <= _getLowStockThreshold(product)) {
        alerts.add({
          'type': 'low_stock',
          'severity': 'high',
          'productId': product.id,
          'productName': product.name,
          'category': product.category,
          'currentStock': product.countInStock,
          'threshold': _getLowStockThreshold(product),
          'message': 'Stock level below safety threshold',
          'recommendedAction': 'Schedule reorder within 7 days',
          'daysUntilStockout': _calculateDaysUntilStockout(product),
        });
      }
      // Overstock alert
      else if (product.countInStock >= _getOverstockThreshold(product)) {
        alerts.add({
          'type': 'overstock',
          'severity': 'medium',
          'productId': product.id,
          'productName': product.name,
          'category': product.category,
          'currentStock': product.countInStock,
          'optimalStock': _getOptimalStockLevel(product),
          'message': 'Stock level significantly above optimal',
          'recommendedAction': 'Consider promotional pricing or reduce future orders',
          'tiedUpCapital': (product.countInStock - _getOptimalStockLevel(product)) * product.price * 0.6,
        });
      }
    }
    
    // Sort by severity
    alerts.sort((a, b) {
      const severityOrder = {'critical': 3, 'high': 2, 'medium': 1, 'low': 0};
      return (severityOrder[b['severity']] ?? 0).compareTo(severityOrder[a['severity']] ?? 0);
    });
    
    return alerts;
  }

  /// Helper methods for calculations

  Future<List<Product>> _getAllProducts() async {
    try {
      final result = await _productService.getProducts(page: 1, limit: 1000);
      return result;
    } catch (e) {
      logger.e('Error getting products: $e');
      return [];
    }
  }

  int _getLowStockThreshold(Product product) {
    // Calculate based on sales velocity and lead time
    final velocity = _calculateSalesVelocity(product);
    final leadTime = _estimateLeadTime(product);
    return max(5, (velocity * leadTime / 7).ceil()); // Convert daily to weekly
  }

  int _getOverstockThreshold(Product product) {
    final optimalLevel = _getOptimalStockLevel(product);
    return (optimalLevel * 2.5).ceil(); // 2.5x optimal is considered overstock
  }

  int _getOptimalStockLevel(Product product) {
    final velocity = _calculateSalesVelocity(product);
    final leadTime = _estimateLeadTime(product);
    final safetyStock = (velocity * 0.5 * leadTime / 7).ceil(); // 50% safety margin
    return (velocity * leadTime / 7).ceil() + safetyStock;
  }

  double _calculateSalesVelocity(Product product) {
    // Estimate sales velocity based on reviews and rating
    // In a real app, this would use actual sales data
    final popularity = product.numReviews * (product.rating / 5.0);
    return max(0.1, popularity * 0.1); // Convert to daily sales estimate
  }

  int _estimateLeadTime(Product product) {
    // Estimate lead time based on category
    const leadTimes = {
      'Electronics': 14,
      'Clothing': 10,
      'Beauty': 7,
      'Home': 12,
    };
    return leadTimes[product.category] ?? 10; // Default 10 days
  }

  int _calculateReorderPoint(Product product) {
    final velocity = _calculateSalesVelocity(product);
    final leadTime = _estimateLeadTime(product);
    final safetyStock = (velocity * 0.3 * leadTime / 7).ceil(); // 30% safety margin
    return (velocity * leadTime / 7).ceil() + safetyStock;
  }

  int _calculateRecommendedOrderQuantity(Product product) {
    // Economic Order Quantity (EOQ) simplified
    final annualDemand = _calculateSalesVelocity(product) * 365;
    final orderCost = 50.0; // Estimated order cost
    final holdingCost = product.price * 0.1; // 10% holding cost
    
    if (holdingCost <= 0) return 50; // Minimum order
    
    final eoq = sqrt((2 * annualDemand * orderCost) / holdingCost);
    return max(10, eoq.ceil()); // Minimum 10 units
  }

  double _calculateReorderPriority(Product product) {
    final stockRatio = product.countInStock / max(1, _getOptimalStockLevel(product));
    final velocityScore = _calculateSalesVelocity(product) / 10.0; // Normalize
    final ratingScore = product.rating / 5.0;
    
    // Lower stock ratio = higher priority
    final priority = (1.0 - stockRatio) * 0.5 + velocityScore * 0.3 + ratingScore * 0.2;
    return max(0.0, min(1.0, priority)); // Normalize to 0-1
  }

  String _generateReorderReasoning(Product product, int reorderPoint, int recommendedQuantity) {
    final reasons = <String>[];
    
    if (product.countInStock == 0) {
      reasons.add('Out of stock - immediate action required');
    } else if (product.countInStock <= reorderPoint * 0.5) {
      reasons.add('Critical stock level reached');
    } else {
      reasons.add('Approaching reorder point');
    }
    
    final velocity = _calculateSalesVelocity(product);
    if (velocity > 5) {
      reasons.add('High sales velocity');
    }
    
    if (product.rating >= 4.5) {
      reasons.add('Popular product with high ratings');
    }
    
    return reasons.join(', ');
  }

  double _calculateEstimatedLostSales(Product product) {
    final dailyVelocity = _calculateSalesVelocity(product);
    final daysOutOfStock = 7; // Assume 7 days to restock
    return dailyVelocity * daysOutOfStock * product.price;
  }

  int _calculateDaysUntilStockout(Product product) {
    final velocity = _calculateSalesVelocity(product);
    return velocity > 0 ? (product.countInStock / velocity).ceil() : 999;
  }

  List<Map<String, dynamic>> _generateReorderRecommendations(List<Product> products) {
    return products
        .where((p) => p.countInStock <= _calculateReorderPoint(p))
        .map((p) => {
              'productId': p.id,
              'productName': p.name,
              'currentStock': p.countInStock,
              'recommendedQuantity': _calculateRecommendedOrderQuantity(p),
              'priority': _calculateReorderPriority(p),
            })
        .toList();
  }

  List<Map<String, dynamic>> _identifyDeadStock(List<Product> products) {
    return products
        .where((p) => 
            p.countInStock > 0 && 
            _calculateSalesVelocity(p) < 0.1 && 
            p.numReviews < 5)
        .map((p) => {
              'productId': p.id,
              'productName': p.name,
              'stock': p.countInStock,
              'daysOfSupply': _calculateDaysUntilStockout(p),
              'tiedUpValue': p.countInStock * p.price * 0.6, // Estimated cost
            })
        .toList();
  }

  List<Map<String, dynamic>> _identifyTopMovers(List<Product> products) {
    return products
        .where((p) => _calculateSalesVelocity(p) > 2)
        .toList()
      ..sort((a, b) => _calculateSalesVelocity(b).compareTo(_calculateSalesVelocity(a)))
      ..take(10)
        .map((p) => {
              'productId': p.id,
              'productName': p.name,
              'velocity': _calculateSalesVelocity(p),
              'currentStock': p.countInStock,
              'category': p.category,
            })
        .toList();
  }

  Map<String, dynamic> _calculateStockValueDistribution(List<Product> products) {
    final distribution = <String, double>{};
    final ranges = ['0-100', '100-500', '500-1000', '1000-5000', '5000+'];
    
    for (final range in ranges) {
      distribution[range] = 0.0;
    }
    
    for (final product in products) {
      final value = product.price * product.countInStock;
      if (value <= 100) {
        distribution['0-100'] = distribution['0-100']! + value;
      } else if (value <= 500) {
        distribution['100-500'] = distribution['100-500']! + value;
      } else if (value <= 1000) {
        distribution['500-1000'] = distribution['500-1000']! + value;
      } else if (value <= 5000) {
        distribution['1000-5000'] = distribution['1000-5000']! + value;
      } else {
        distribution['5000+'] = distribution['5000+']! + value;
      }
    }
    
    return distribution;
  }

  Map<String, List<Product>> _groupProductsByCategory(List<Product> products) {
    final groups = <String, List<Product>>{};
    for (final product in products) {
      groups[product.category] ??= [];
      groups[product.category]!.add(product);
    }
    return groups;
  }

  Map<String, dynamic> _detectSeasonalTrends(List<Product> products) {
    // Simplified seasonal analysis based on category patterns
    // In a real app, this would analyze historical sales data
    return {
      'peakSeason': 'Q4', // Holiday season
      'lowSeason': 'Q1',
      'yearRoundDemand': products.length > 50,
      'recommendations': ['Increase inventory before Q4', 'Consider promotions in Q1'],
    };
  }

  List<String> _identifyUpcomingPeakCategories(Map<String, dynamic> seasonalData) {
    // Simplified logic - in reality would check current date and seasonal patterns
    return ['Electronics', 'Clothing', 'Beauty'];
  }

  List<String> _generateSeasonalRecommendations(Map<String, dynamic> seasonalData) {
    return [
      'Prepare for holiday season inventory increase',
      'Plan promotional campaigns for slow-moving categories',
      'Review supplier lead times for peak season',
    ];
  }

  double _calculateAverageTurnover(List<Product> products) {
    if (products.isEmpty) return 0.0;
    
    final turnovers = products.map((p) {
      final velocity = _calculateSalesVelocity(p);
      return p.countInStock > 0 ? velocity / p.countInStock : 0.0;
    }).toList();
    
    return turnovers.reduce((a, b) => a + b) / turnovers.length;
  }

  List<MapEntry<String, double>> _sortMapByValue(Map<String, double> map) {
    final entries = map.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  Future<Map<String, dynamic>> _getHistoricalSalesData(String productId) async {
    // Placeholder for historical sales data
    // In a real app, this would fetch actual sales history
    return {
      'daily': List.generate(30, (i) => Random().nextDouble() * 10),
      'weekly': List.generate(12, (i) => Random().nextDouble() * 50),
      'monthly': List.generate(6, (i) => Random().nextDouble() * 200),
    };
  }

  Map<String, dynamic> _predictFutureDemand(Map<String, dynamic> historicalData, Product product) {
    // Simplified demand prediction
    // In a real app, this would use more sophisticated ML algorithms
    final dailyData = historicalData['daily'] as List<double>;
    final averageDaily = dailyData.reduce((a, b) => a + b) / dailyData.length;
    
    return {
      'next7Days': (averageDaily * 7).ceil(),
      'next30Days': (averageDaily * 30).ceil(),
      'next90Days': (averageDaily * 90).ceil(),
      'confidence': 0.75, // 75% confidence
      'trend': averageDaily > 5 ? 'increasing' : averageDaily < 2 ? 'decreasing' : 'stable',
    };
  }

  /// Cache and retrieve analytics data
  Future<void> _cacheAnalytics(Map<String, dynamic> analytics) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('inventory_analytics_cache', json.encode({
        'data': analytics,
        'timestamp': DateTime.now().toIso8601String(),
      }));
    } catch (e) {
      logger.e('Error caching analytics: $e');
    }
  }

  Future<Map<String, dynamic>?> _getCachedAnalytics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString('inventory_analytics_cache');
      if (cachedData == null) return null;
      
      final cache = json.decode(cachedData);
      final timestamp = DateTime.parse(cache['timestamp']);
      
      // Return cached data if less than 1 hour old
      if (DateTime.now().difference(timestamp).inHours < 1) {
        return cache['data'];
      }
    } catch (e) {
      logger.e('Error retrieving cached analytics: $e');
    }
    return null;
  }

  Map<String, dynamic> _getEmptyAnalytics() {
    return {
      'summary': {},
      'stockLevels': {},
      'turnoverAnalysis': {},
      'categoryBreakdown': {},
      'reorderRecommendations': [],
      'deadStock': [],
      'topMovers': [],
      'stockAlerts': [],
      'demandForecasting': {},
      'profitabilityAnalysis': {},
      'seasonalTrends': {},
    };
  }
}