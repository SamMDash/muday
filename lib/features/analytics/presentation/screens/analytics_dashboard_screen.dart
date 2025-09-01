import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/analytics/data/models/analytics_data.dart';
import 'package:zemen/features/analytics/services/analytics_dashboard_service.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';

// Analytics service provider
final analyticsServiceProvider = FutureProvider<AnalyticsDashboardService>((ref) async {
  return await AnalyticsDashboardService.create();
});

// Sales analytics provider
final salesAnalyticsProvider = FutureProvider<SalesAnalytics>((ref) async {
  final service = await ref.watch(analyticsServiceProvider.future);
  return await service.getSalesAnalytics();
});

// User analytics provider
final userAnalyticsProvider = FutureProvider<UserAnalytics>((ref) async {
  final service = await ref.watch(analyticsServiceProvider.future);
  return await service.getUserAnalytics();
});

// Inventory analytics provider
final inventoryAnalyticsProvider = FutureProvider<InventoryAnalytics>((ref) async {
  final service = await ref.watch(analyticsServiceProvider.future);
  return await service.getInventoryAnalytics();
});

class AnalyticsDashboardScreen extends ConsumerWidget {
  static const routeName = '/analytics-dashboard';

  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const AppBarWidget(title: 'Analytics Dashboard'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(salesAnalyticsProvider);
          ref.invalidate(userAnalyticsProvider);
          ref.invalidate(inventoryAnalyticsProvider);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Key Metrics Cards
              _buildKeyMetricsSection(context, ref),
              const SizedBox(height: 24),
              
              // Sales Analytics
              _buildSalesAnalyticsSection(context, ref),
              const SizedBox(height: 24),
              
              // User Analytics
              _buildUserAnalyticsSection(context, ref),
              const SizedBox(height: 24),
              
              // Inventory Analytics
              _buildInventoryAnalyticsSection(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeyMetricsSection(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Key Metrics',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                context,
                'Today\'s Revenue',
                ref.watch(salesAnalyticsProvider).when(
                  data: (sales) => '\$${sales.dailyRevenue.toStringAsFixed(0)}',
                  loading: () => '...',
                  error: (_, __) => 'Error',
                ),
                Icons.attach_money,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildMetricCard(
                context,
                'Today\'s Orders',
                ref.watch(salesAnalyticsProvider).when(
                  data: (sales) => '${sales.dailyOrders}',
                  loading: () => '...',
                  error: (_, __) => 'Error',
                ),
                Icons.shopping_cart,
                Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                context,
                'Active Users',
                ref.watch(userAnalyticsProvider).when(
                  data: (users) => '${users.activeUsers}',
                  loading: () => '...',
                  error: (_, __) => 'Error',
                ),
                Icons.people,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildMetricCard(
                context,
                'Low Stock',
                ref.watch(inventoryAnalyticsProvider).when(
                  data: (inventory) => '${inventory.lowStockProducts}',
                  loading: () => '...',
                  error: (_, __) => 'Error',
                ),
                Icons.warning,
                Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(height: 16),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesAnalyticsSection(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sales Performance',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ref.watch(salesAnalyticsProvider).when(
          data: (sales) => _buildSalesCards(context, sales),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _buildErrorWidget('Failed to load sales data'),
        ),
      ],
    );
  }

  Widget _buildSalesCards(BuildContext context, SalesAnalytics sales) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                context,
                'Total Revenue',
                '\$${sales.totalRevenue.toStringAsFixed(0)}',
                'This month',
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                context,
                'Avg Order Value',
                '\$${sales.averageOrderValue.toStringAsFixed(2)}',
                'Current average',
                Colors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildTopProductsWidget(context, sales.topProducts),
      ],
    );
  }

  Widget _buildUserAnalyticsSection(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'User Analytics',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ref.watch(userAnalyticsProvider).when(
          data: (users) => _buildUserCards(context, users),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _buildErrorWidget('Failed to load user data'),
        ),
      ],
    );
  }

  Widget _buildUserCards(BuildContext context, UserAnalytics users) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                context,
                'Total Users',
                '${users.totalUsers}',
                'All time',
                Colors.purple,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                context,
                'Retention Rate',
                '${(users.userRetentionRate * 100).toStringAsFixed(1)}%',
                'User retention',
                Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildUserLocationsWidget(context, users.userLocations),
      ],
    );
  }

  Widget _buildInventoryAnalyticsSection(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Inventory Status',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ref.watch(inventoryAnalyticsProvider).when(
          data: (inventory) => _buildInventoryCards(context, inventory),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _buildErrorWidget('Failed to load inventory data'),
        ),
      ],
    );
  }

  Widget _buildInventoryCards(BuildContext context, InventoryAnalytics inventory) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                context,
                'Total Products',
                '${inventory.totalProducts}',
                'In catalog',
                Colors.indigo,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                context,
                'Inventory Value',
                '\$${inventory.totalInventoryValue.toStringAsFixed(0)}',
                'Total value',
                Colors.teal,
              ),
            ),
          ],
        ),
        if (inventory.lowStockItems.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildLowStockWidget(context, inventory.lowStockItems),
        ],
      ],
    );
  }

  Widget _buildInfoCard(BuildContext context, String title, String value, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopProductsWidget(BuildContext context, List<TopProduct> products) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Products',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...products.take(3).map((product) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shopping_bag, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${product.orders} orders • \$${product.revenue.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildUserLocationsWidget(BuildContext context, List<UserLocation> locations) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top User Locations',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...locations.take(3).map((location) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(Icons.location_on, color: Colors.blue[600], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${location.city}, ${location.country}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${location.users} users',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildLowStockWidget(BuildContext context, List<LowStockProduct> products) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: Colors.red[700], size: 20),
              const SizedBox(width: 8),
              Text(
                'Low Stock Alert',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.red[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...products.take(3).map((product) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.inventory, color: Colors.red[700], size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${product.currentStock} left (min: ${product.minStock})',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.red[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.error, color: Colors.red[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red[700]),
            ),
          ),
        ],
      ),
    );
  }
}