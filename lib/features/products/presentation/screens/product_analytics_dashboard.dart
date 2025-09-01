import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProductAnalytics');

/// Professional Product Analytics Dashboard
/// Provides comprehensive insights into product performance, inventory, and trends
class ProductAnalyticsDashboard extends ConsumerStatefulWidget {
  const ProductAnalyticsDashboard({super.key});

  @override
  ConsumerState<ProductAnalyticsDashboard> createState() => _ProductAnalyticsDashboardState();
}

class _ProductAnalyticsDashboardState extends ConsumerState<ProductAnalyticsDashboard> {
  bool _isLoading = true;
  List<Product> _products = [];
  Map<String, dynamic> _analytics = {};
  String _selectedTimeRange = '30d'; // 7d, 30d, 90d, 1y
  final ProductService _productService = ProductService();

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load all products for analysis
      final result = await _productService.fetchProducts(
        filter: ProductFilter.empty(),
        limit: 1000,
        useCache: false,
      );
      
      _products = (result['products'] as List<dynamic>?)
          ?.map((item) => Product.fromJson(item))
          .toList() ?? [];

      // Calculate analytics
      _calculateAnalytics();
      
    } catch (e) {
      logger.e('Error loading analytics: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _calculateAnalytics() {
    if (_products.isEmpty) return;

    // Basic metrics
    final totalProducts = _products.length;
    final inStockProducts = _products.where((p) => p.countInStock > 0).length;
    final outOfStockProducts = totalProducts - inStockProducts;
    final lowStockProducts = _products.where((p) => p.countInStock > 0 && p.countInStock <= 5).length;

    // Category analysis
    final categoryDistribution = <String, int>{};
    final categoryValues = <String, double>{};
    for (final product in _products) {
      categoryDistribution[product.category] = (categoryDistribution[product.category] ?? 0) + 1;
      categoryValues[product.category] = (categoryValues[product.category] ?? 0) + (product.price * product.countInStock);
    }

    // Price analysis
    final prices = _products.map((p) => p.price).toList()..sort();
    final avgPrice = prices.isNotEmpty ? prices.reduce((a, b) => a + b) / prices.length : 0.0;
    final medianPrice = prices.isNotEmpty ? prices[prices.length ~/ 2] : 0.0;

    // Rating analysis
    final ratedProducts = _products.where((p) => p.rating > 0).toList();
    final avgRating = ratedProducts.isNotEmpty 
        ? ratedProducts.map((p) => p.rating).reduce((a, b) => a + b) / ratedProducts.length 
        : 0.0;

    // Inventory value
    final totalInventoryValue = _products.fold<double>(0, (sum, product) => sum + (product.price * product.countInStock));

    // Top performers
    final topRatedProducts = _products.where((p) => p.rating >= 4.5).toList()..sort((a, b) => b.rating.compareTo(a.rating));
    final mostReviewedProducts = _products.where((p) => p.numReviews > 0).toList()..sort((a, b) => b.numReviews.compareTo(a.numReviews));

    _analytics = {
      'totalProducts': totalProducts,
      'inStockProducts': inStockProducts,
      'outOfStockProducts': outOfStockProducts,
      'lowStockProducts': lowStockProducts,
      'categoryDistribution': categoryDistribution,
      'categoryValues': categoryValues,
      'avgPrice': avgPrice,
      'medianPrice': medianPrice,
      'avgRating': avgRating,
      'totalInventoryValue': totalInventoryValue,
      'topRatedProducts': topRatedProducts.take(5).toList(),
      'mostReviewedProducts': mostReviewedProducts.take(5).toList(),
      'stockAlerts': _generateStockAlerts(),
      'recommendations': _generateRecommendations(),
    };
  }

  List<Map<String, dynamic>> _generateStockAlerts() {
    final alerts = <Map<String, dynamic>>[];
    
    // Out of stock alerts
    for (final product in _products.where((p) => p.countInStock == 0)) {
      alerts.add({
        'type': 'out_of_stock',
        'severity': 'high',
        'product': product,
        'message': '${product.name} is out of stock',
      });
    }
    
    // Low stock alerts
    for (final product in _products.where((p) => p.countInStock > 0 && p.countInStock <= 5)) {
      alerts.add({
        'type': 'low_stock',
        'severity': 'medium',
        'product': product,
        'message': '${product.name} has only ${product.countInStock} items left',
      });
    }
    
    return alerts;
  }

  List<Map<String, dynamic>> _generateRecommendations() {
    final recommendations = <Map<String, dynamic>>[];
    
    // Products with no reviews that need attention
    final noReviewProducts = _products.where((p) => p.numReviews == 0).length;
    if (noReviewProducts > 0) {
      recommendations.add({
        'type': 'marketing',
        'title': 'Encourage Reviews',
        'description': '$noReviewProducts products have no reviews. Consider email campaigns to encourage customer feedback.',
      });
    }
    
    // High-rated products that could be promoted
    final highRatedProducts = _products.where((p) => p.rating >= 4.5 && p.numReviews >= 10).length;
    if (highRatedProducts > 0) {
      recommendations.add({
        'type': 'promotion',
        'title': 'Feature Top Products',
        'description': '$highRatedProducts products have excellent ratings. Consider featuring them prominently.',
      });
    }
    
    // Price optimization suggestions
    final categoryAverages = <String, double>{};
    _products.fold<Map<String, List<double>>>({}, (map, product) {
      map[product.category] = (map[product.category] ?? [])..add(product.price);
      return map;
    }).forEach((category, prices) {
      categoryAverages[category] = prices.reduce((a, b) => a + b) / prices.length;
    });
    
    return recommendations;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Analytics Dashboard'),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            initialValue: _selectedTimeRange,
            onSelected: (String timeRange) {
              setState(() {
                _selectedTimeRange = timeRange;
              });
              _loadAnalytics();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: '7d', child: Text('Last 7 days')),
              const PopupMenuItem(value: '30d', child: Text('Last 30 days')),
              const PopupMenuItem(value: '90d', child: Text('Last 90 days')),
              const PopupMenuItem(value: '1y', child: Text('Last year')),
            ],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_getTimeRangeLabel(_selectedTimeRange)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAnalytics,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Key Metrics Cards
                    _buildMetricsGrid(),
                    const SizedBox(height: 24),
                    
                    // Stock Alerts
                    _buildStockAlerts(),
                    const SizedBox(height: 24),
                    
                    // Category Distribution
                    _buildCategoryAnalysis(),
                    const SizedBox(height: 24),
                    
                    // Top Performers
                    _buildTopPerformers(),
                    const SizedBox(height: 24),
                    
                    // Recommendations
                    _buildRecommendations(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildMetricsGrid() {
    if (_analytics.isEmpty) return const SizedBox.shrink();
    
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildMetricCard(
          'Total Products',
          '${_analytics['totalProducts']}',
          Icons.inventory_2_outlined,
          Colors.blue,
        ),
        _buildMetricCard(
          'In Stock',
          '${_analytics['inStockProducts']}',
          Icons.check_circle_outline,
          Colors.green,
        ),
        _buildMetricCard(
          'Out of Stock',
          '${_analytics['outOfStockProducts']}',
          Icons.warning_outlined,
          Colors.red,
        ),
        _buildMetricCard(
          'Low Stock',
          '${_analytics['lowStockProducts']}',
          Icons.priority_high_outlined,
          Colors.orange,
        ),
        _buildMetricCard(
          'Avg Price',
          '\$${_analytics['avgPrice'].toStringAsFixed(2)}',
          Icons.attach_money_outlined,
          Colors.purple,
        ),
        _buildMetricCard(
          'Inventory Value',
          '\$${(_analytics['totalInventoryValue'] as double).toStringAsFixed(0)}',
          Icons.account_balance_outlined,
          Colors.teal,
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockAlerts() {
    final alerts = _analytics['stockAlerts'] as List<Map<String, dynamic>>? ?? [];
    if (alerts.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_outlined, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Stock Alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${alerts.length} alerts',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...alerts.take(5).map((alert) => _buildAlertItem(alert)),
            if (alerts.length > 5)
              TextButton(
                onPressed: () {
                  // Navigate to full alerts view
                },
                child: Text('View all ${alerts.length} alerts'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertItem(Map<String, dynamic> alert) {
    final product = alert['product'] as Product;
    final severity = alert['severity'] as String;
    Color color;
    IconData icon;

    switch (severity) {
      case 'high':
        color = Colors.red;
        icon = Icons.error_outline;
        break;
      case 'medium':
        color = Colors.orange;
        icon = Icons.warning_outlined;
        break;
      default:
        color = Colors.blue;
        icon = Icons.info_outline;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              alert['message'],
              style: const TextStyle(fontSize: 14),
            ),
          ),
          TextButton(
            onPressed: () {
              // Navigate to product detail
            },
            child: const Text('View', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryAnalysis() {
    final distribution = _analytics['categoryDistribution'] as Map<String, int>? ?? {};
    if (distribution.isEmpty) return const SizedBox.shrink();

    final sortedCategories = distribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Category Distribution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...sortedCategories.take(10).map((entry) => _buildCategoryItem(entry)),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryItem(MapEntry<String, int> category) {
    final total = _analytics['totalProducts'] as int;
    final percentage = (category.value / total * 100);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  category.key,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '${category.value} (${percentage.toStringAsFixed(1)}%)',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformers() {
    final topRated = _analytics['topRatedProducts'] as List<Product>? ?? [];
    if (topRated.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Top Rated Products',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...topRated.map((product) => _buildProductItem(product)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductItem(Product product) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 50,
              height: 50,
              color: Colors.grey[200],
              child: product.images.isNotEmpty
                  ? Image.network(
                      product.images.first,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image_not_supported),
                    )
                  : const Icon(Icons.inventory_2_outlined),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${product.rating.toStringAsFixed(1)} (${product.numReviews} reviews)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '\$${product.price.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations() {
    final recommendations = _analytics['recommendations'] as List<Map<String, dynamic>>? ?? [];
    if (recommendations.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recommendations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...recommendations.map((rec) => _buildRecommendationItem(rec)),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationItem(Map<String, dynamic> recommendation) {
    IconData icon;
    Color color;

    switch (recommendation['type']) {
      case 'marketing':
        icon = Icons.campaign_outlined;
        color = Colors.blue;
        break;
      case 'promotion':
        icon = Icons.trending_up_outlined;
        color = Colors.green;
        break;
      default:
        icon = Icons.lightbulb_outlined;
        color = Colors.orange;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recommendation['title'],
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  recommendation['description'],
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeRangeLabel(String timeRange) {
    switch (timeRange) {
      case '7d':
        return 'Last 7 days';
      case '30d':
        return 'Last 30 days';
      case '90d':
        return 'Last 90 days';
      case '1y':
        return 'Last year';
      default:
        return 'Last 30 days';
    }
  }
}