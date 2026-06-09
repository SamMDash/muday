import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zemen/core/design/app_design_system.dart';
import '../../data/models/analytics_models.dart';
import '../../services/business_analytics_service.dart';

/// Professional Analytics Dashboard Screen
class ProfessionalAnalyticsDashboard extends ConsumerStatefulWidget {
  const ProfessionalAnalyticsDashboard({super.key});

  @override
  ConsumerState<ProfessionalAnalyticsDashboard> createState() =>
      _ProfessionalAnalyticsDashboardState();
}

class _ProfessionalAnalyticsDashboardState
    extends ConsumerState<ProfessionalAnalyticsDashboard>
    with TickerProviderStateMixin {
  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.data_usage_outlined,
            size: 64,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text('No data available', style: AppDesignSystem.bodyLarge),
        ],
      ),
    );
  }

  late TabController _tabController;
  bool _isLoading = true;
  String? _errorMessage;

  // Data storage
  SalesAnalytics? _salesAnalytics;
  UserAnalytics? _userAnalytics;
  InventoryAnalytics? _inventoryAnalytics;
  Map<String, dynamic>? _dashboardOverview;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalyticsData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalyticsData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = BusinessAnalyticsService.instance;
      
      // Load all required data in parallel
      final results = await Future.wait([
        service.getDashboardData(),
        service.getSalesTrends(),
        service.getTopSellingProducts(),
      ]);
      
      final data = results[0] as Map<String, dynamic>;
      final salesTrends = results[1] as List<DailySales>;
      final topProducts = results[2] as List<TopProduct>;

      // Parse dashboard data
      final summary = data['summary'] ?? {};
      
      final salesAnalytics = SalesAnalytics(
        totalRevenue: summary['totalRevenue']?.toDouble() ?? 0,
        monthlyRevenue: summary['monthlyRevenue']?.toDouble() ?? 0,
        dailyRevenue: summary['dailyRevenue']?.toDouble() ?? 0,
        totalOrders: summary['totalOrders'] ?? 0,
        monthlyOrders: summary['monthlyOrders'] ?? 0,
        dailyOrders: summary['dailyOrders'] ?? 0,
        averageOrderValue: summary['avgOrderValue']?.toDouble() ?? 0,
        conversionRate:
            double.tryParse(summary['conversionRate']?.toString() ?? '') ?? 0,
        dailySalesHistory: salesTrends,
        monthlySalesHistory: [],
        topProducts: topProducts.isNotEmpty ? topProducts : (data['topProducts'] as List?)?.map((e) => TopProduct.fromJson(e)).toList() ?? [],
        categorySales: [],
      );
      // Calculate traffic source percentages
      final userAcquisition = data['userAcquisition'] as Map? ?? {};
      final totalTraffic = userAcquisition.values.fold<int>(0, (sum, val) => sum + (val as int));
      final trafficSources = userAcquisition.entries.map(
        (e) => TrafficSource(
          source: e.key,
          users: e.value as int,
          percentage: totalTraffic > 0 ? (e.value as int) / totalTraffic * 100 : 0,
          color: _getTrafficColor(e.key),
        ),
      ).toList();
      
      final userAnalytics = UserAnalytics(
        totalUsers: summary['totalUsers'] ?? 0,
        activeUsers: summary['activeUsers'] ?? 0,
        newUsers: 0,
        retentionRate: 0,
        bounceRate: 0,
        averageSessionDuration: Duration.zero,
        engagementData: [],
        trafficSources: trafficSources,
      );
      final inventoryAnalytics = InventoryAnalytics(
        totalProducts: summary['totalProducts'] ?? 0,
        lowStockProducts: summary['lowStockAlerts'] ?? 0,
        outOfStockProducts: 0,
        totalInventoryValue: 0,
        alerts: [],
        recentMovements: [],
      );
      final dashboardOverview = summary;

      setState(() {
        _salesAnalytics = salesAnalytics;
        _userAnalytics = userAnalytics;
        _inventoryAnalytics = inventoryAnalytics;
        _dashboardOverview = dashboardOverview;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load analytics data: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.backgroundVariant,
      appBar: _buildAppBar(),
      body:
          _isLoading
              ? _buildLoadingState()
              : _errorMessage != null
              ? _buildErrorState()
              : _buildDashboardContent(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'Business Analytics',
        style: AppDesignSystem.headlineMedium,
      ),
      backgroundColor: AppDesignSystem.surface,
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _loadAnalyticsData,
          tooltip: 'Refresh Data',
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            // Handle menu actions
            switch (value) {
              case 'export':
                _showExportOptions();
                break;
              case 'settings':
                _showAnalyticsSettings();
                break;
            }
          },
          itemBuilder:
              (context) => [
                const PopupMenuItem(
                  value: 'export',
                  child: Row(
                    children: [
                      Icon(Icons.download),
                      SizedBox(width: AppDesignSystem.spaceSM),
                      Text('Export Data'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings),
                      SizedBox(width: AppDesignSystem.spaceSM),
                      Text('Settings'),
                    ],
                  ),
                ),
              ],
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
      ],
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Sales'),
          Tab(text: 'Users'),
          Tab(text: 'Inventory'),
        ],
        labelColor: AppDesignSystem.primary,
        unselectedLabelColor: AppDesignSystem.onSurfaceVariant,
        indicatorColor: AppDesignSystem.primary,
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: AppDesignSystem.spaceMD),
          Text('Loading analytics data...', style: AppDesignSystem.bodyLarge),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: AppDesignSystem.iconSize2XL * 2,
            color: AppDesignSystem.error,
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            'Failed to Load Analytics',
            style: AppDesignSystem.headlineSmall,
          ),
          const SizedBox(height: AppDesignSystem.spaceSM),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceLG,
            ),
            child: Text(
              _errorMessage ?? 'An unknown error occurred',
              style: AppDesignSystem.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppDesignSystem.spaceLG),
          ElevatedButton.icon(
            onPressed: _loadAnalyticsData,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab(),
        _buildSalesTab(),
        _buildUsersTab(),
        _buildInventoryTab(),
      ],
    );
  }

  Widget _buildOverviewTab() {
    if (_dashboardOverview == null) return _buildNoDataWidget();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Key Metrics Row
          _buildKeyMetricsRow(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Quick Stats Grid
          Text('Quick Stats', style: AppDesignSystem.headlineSmall),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildQuickStatsGrid(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Recent Activity
          Text('Recent Activity', style: AppDesignSystem.headlineSmall),
          const SizedBox(height: AppDesignSystem.spaceMD),
          _buildRecentActivity(),
        ],
      ),
    );
  }

  Widget _buildSalesTab() {
    if (_salesAnalytics == null) return _buildNoDataWidget();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sales metrics cards
          _buildSalesMetricsCards(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Sales chart placeholder (would normally use a charting library)
          _buildSalesChart(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Top products
          _buildTopProducts(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Category breakdown
          _buildCategoryBreakdown(),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    if (_userAnalytics == null) return _buildNoDataWidget();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User metrics
          _buildUserMetricsCards(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Traffic sources
          _buildTrafficSources(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Engagement metrics
          _buildEngagementMetrics(),
        ],
      ),
    );
  }

  Widget _buildInventoryTab() {
    if (_inventoryAnalytics == null) return _buildNoDataWidget();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Inventory overview
          _buildInventoryOverview(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Stock alerts
          _buildStockAlerts(),
          const SizedBox(height: AppDesignSystem.spaceLG),

          // Recent movements
          _buildRecentMovements(),
        ],
      ),
    );
  }

  Widget _buildKeyMetricsRow() {
    final overview = _dashboardOverview ?? {};
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Total Revenue',
            value: '\$${_formatNumber(overview['totalRevenue'] ?? 0)}',
            icon: Icons.attach_money,
            color: Colors.green,
            growth: overview['revenueGrowth'] ?? 0,
          ),
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: _buildMetricCard(
            title: 'Total Orders',
            value: _formatNumber(overview['totalOrders'] ?? 0),
            icon: Icons.shopping_cart,
            color: Colors.blue,
            growth: overview['orderGrowth'] ?? 0,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStatsGrid() {
    final overview = _dashboardOverview ?? {};
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: AppDesignSystem.spaceMD,
      crossAxisSpacing: AppDesignSystem.spaceMD,
      childAspectRatio: 1.5,
      children: [
        _buildQuickStatCard(
          title: 'Total Users',
          value: _formatNumber(overview['totalUsers'] ?? 0),
          icon: Icons.people,
          color: Colors.purple,
        ),
        _buildQuickStatCard(
          title: 'Conversion Rate',
          value: '${overview['conversionRate'] ?? 0}%',
          icon: Icons.trending_up,
          color: Colors.orange,
        ),
        _buildQuickStatCard(
          title: 'Avg Order Value',
          value: '\$${_formatNumber(overview['averageOrderValue'] ?? 0)}',
          icon: Icons.shopping_bag,
          color: Colors.teal,
        ),
        _buildQuickStatCard(
          title: 'Stock Alerts',
          value: _formatNumber(overview['lowStockAlerts'] ?? 0),
          icon: Icons.warning,
          color: Colors.red,
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    double? growth,
  }) {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusSM,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: AppDesignSystem.iconSizeLG,
                  ),
                ),
                const Spacer(),
                if (growth != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceSM,
                      vertical: AppDesignSystem.spaceXS,
                    ),
                    decoration: BoxDecoration(
                      color:
                          growth >= 0
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusXS,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          growth >= 0 ? Icons.trending_up : Icons.trending_down,
                          size: AppDesignSystem.iconSizeSM,
                          color: growth >= 0 ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${growth.abs().toStringAsFixed(1)}%',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: growth >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              title,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppDesignSystem.headlineMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: AppDesignSystem.iconSizeXL),
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              title,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    final activities = (_dashboardOverview?['recentActivity'] as List?) ?? [];
    if (activities.isEmpty) {
      return _buildNoDataWidget();
    }
    return Card(
      elevation: AppDesignSystem.cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: activities.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final activity = activities[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: _getActivityColor(
                activity['type'],
              ).withValues(alpha: 0.1),
              child: Icon(
                _getActivityIcon(activity['type']),
                color: _getActivityColor(activity['type']),
                size: AppDesignSystem.iconSizeMD,
              ),
            ),
            title: Text(
              activity['message'] ?? '',
              style: AppDesignSystem.bodyMedium,
            ),
            subtitle: Text(
              _formatTimestamp(activity['timestamp'] ?? ''),
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          );
        },
      ),
    );
  }

  // Placeholder methods for other sections (would be fully implemented)
  Widget _buildSalesMetricsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Monthly Revenue',
            value: '\$${_formatNumber(_salesAnalytics!.monthlyRevenue)}',
            icon: Icons.trending_up,
            color: Colors.green,
          ),
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: _buildMetricCard(
            title: 'Avg Order Value',
            value: '\$${_formatNumber(_salesAnalytics!.averageOrderValue)}',
            icon: Icons.shopping_cart,
            color: Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildSalesChart() {
    if (_salesAnalytics?.dailySalesHistory.isEmpty ?? true) {
      return Card(
        child: Container(
          height: 300,
          padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
          child: Center(
            child: Text(
              'No sales data available',
              style: AppDesignSystem.bodyLarge.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      child: Container(
        height: 300,
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: SfCartesianChart(
          title: ChartTitle(text: 'Sales Trend'),
          legend: const Legend(isVisible: true),
          primaryXAxis: DateTimeAxis(
            title: AxisTitle(text: 'Date'),
            dateFormat: DateFormat.MMMd(),
            intervalType: DateTimeIntervalType.days,
            majorGridLines: const MajorGridLines(width: 0),
          ),
          primaryYAxis: NumericAxis(
            title: AxisTitle(text: 'Revenue'),
            numberFormat: NumberFormat.simpleCurrency(decimalDigits: 0),
          ),
          tooltipBehavior: TooltipBehavior(enable: true),
          series: <CartesianSeries>[
            LineSeries<DailySales, DateTime>(
              name: 'Revenue',
              dataSource: _salesAnalytics!.dailySalesHistory,
              xValueMapper: (DailySales sales, _) => sales.date,
              yValueMapper: (DailySales sales, _) => sales.revenue,
              color: AppDesignSystem.primary,
              markerSettings: const MarkerSettings(isVisible: true),
            ),
            ColumnSeries<DailySales, DateTime>(
              name: 'Orders',
              dataSource: _salesAnalytics!.dailySalesHistory,
              xValueMapper: (DailySales sales, _) => sales.date,
              yValueMapper: (DailySales sales, _) => sales.orders,
              color: Colors.green.shade400,
              opacity: 0.7,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProducts() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Top Products', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            ...(_salesAnalytics?.topProducts.take(5) ?? []).map(
              (product) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(product.name),
                subtitle: Text(
                  '${product.unitsSold} sold • ⭐ ${product.averageRating}',
                ),
                trailing: Text(
                  '\$${_formatNumber(product.revenue)}',
                  style: AppDesignSystem.titleSmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBreakdown() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sales by Category', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            ...(_salesAnalytics?.categorySales ?? []).map(
              (category) => Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceXS,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: category.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppDesignSystem.spaceSM),
                    Expanded(child: Text(category.categoryName)),
                    Text('${category.percentage.toStringAsFixed(1)}%'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserMetricsCards() {
    final user = _userAnalytics;
    if (user == null) return _buildNoDataWidget();
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Active Users',
            value: _formatNumber(user.activeUsers),
            icon: Icons.people,
            color: Colors.purple,
          ),
        ),
        const SizedBox(width: AppDesignSystem.spaceMD),
        Expanded(
          child: _buildMetricCard(
            title: 'New Users',
            value: _formatNumber(user.newUsers),
            icon: Icons.person_add,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildTrafficSources() {
    final sources = _userAnalytics?.trafficSources ?? [];
    if (sources.isEmpty) return _buildNoDataWidget();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Traffic Sources', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            ...sources.map(
              (source) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: source.color.withValues(alpha: 0.2),
                  child: Icon(
                    _getTrafficIcon(source.source),
                    color: source.color,
                    size: AppDesignSystem.iconSizeMD,
                  ),
                ),
                title: Text(source.source),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatNumber(source.users),
                      style: AppDesignSystem.titleSmall,
                    ),
                    Text(
                      '${source.percentage.toStringAsFixed(1)}%',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEngagementMetrics() {
    return Card(
      child: Container(
        height: 200,
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: const Center(
          child: Text(
            'User Engagement Chart\n(Integration with charting library needed)',
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodyLarge,
          ),
        ),
      ),
    );
  }

  Widget _buildInventoryOverview() {
    final inv = _inventoryAnalytics;
    if (inv == null) return _buildNoDataWidget();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Inventory Overview', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            Row(
              children: [
                Expanded(
                  child: _buildInventoryMetric(
                    'Total Products',
                    _formatNumber(inv.totalProducts),
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildInventoryMetric(
                    'Low Stock',
                    _formatNumber(inv.lowStockProducts),
                    Colors.orange,
                  ),
                ),
                Expanded(
                  child: _buildInventoryMetric(
                    'Out of Stock',
                    _formatNumber(inv.outOfStockProducts),
                    Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryMetric(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppDesignSystem.headlineMedium.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStockAlerts() {
    final alerts = _inventoryAnalytics?.alerts ?? [];
    if (alerts.isEmpty) return _buildNoDataWidget();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stock Alerts', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            ...alerts
                .take(5)
                .map(
                  (alert) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: _getAlertColor(
                        alert.severity,
                      ).withValues(alpha: 0.2),
                      child: Icon(
                        Icons.warning,
                        color: _getAlertColor(alert.severity),
                        size: AppDesignSystem.iconSizeMD,
                      ),
                    ),
                    title: Text(alert.productName),
                    subtitle: Text(
                      'Stock: ${alert.currentStock} (Reorder at: ${alert.reorderLevel})',
                    ),
                    trailing: Chip(
                      label: Text(
                        alert.severity.name.toUpperCase(),
                        style: AppDesignSystem.labelSmall,
                      ),
                      backgroundColor: _getAlertColor(
                        alert.severity,
                      ).withValues(alpha: 0.1),
                      side: BorderSide.none,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentMovements() {
    final movements = _inventoryAnalytics?.recentMovements ?? [];
    if (movements.isEmpty) {
      return _buildNoDataWidget();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Stock Movements', style: AppDesignSystem.titleMedium),
            const SizedBox(height: AppDesignSystem.spaceMD),
            ...movements
                .take(5)
                .map(
                  (movement) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: _getMovementColor(
                        movement.type,
                      ).withValues(alpha: 0.2),
                      child: Icon(
                        _getMovementIcon(movement.type),
                        color: _getMovementColor(movement.type),
                        size: AppDesignSystem.iconSizeMD,
                      ),
                    ),
                    title: Text(movement.productName),
                    subtitle: Text(
                      '${movement.type.name} • ${_formatTimestamp(movement.timestamp.toIso8601String())}',
                    ),
                    trailing: Text(
                      movement.quantity > 0
                          ? '+${movement.quantity}'
                          : '${movement.quantity}',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color:
                            movement.quantity > 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  // Helper methods
  String _formatNumber(dynamic number) {
    if (number == null) return '0';
    final numValue =
        number is double || number is int
            ? number
            : double.tryParse(number.toString()) ?? 0;
    if (numValue >= 1000000) {
      return '${(numValue / 1000000).toStringAsFixed(1)}M';
    } else if (numValue >= 1000) {
      return '${(numValue / 1000).toStringAsFixed(1)}K';
    }
    return numValue.toStringAsFixed(numValue % 1 == 0 ? 0 : 2);
  }

  String _formatTimestamp(String timestamp) {
    final date = DateTime.parse(timestamp);
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  Color _getActivityColor(String type) {
    switch (type) {
      case 'order':
        return Colors.green;
      case 'user':
        return Colors.blue;
      case 'inventory':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type) {
      case 'order':
        return Icons.shopping_cart;
      case 'user':
        return Icons.person_add;
      case 'inventory':
        return Icons.inventory;
      default:
        return Icons.notifications;
    }
  }

  IconData _getTrafficIcon(String source) {
    switch (source.toLowerCase()) {
      case 'direct':
        return Icons.traffic;
      case 'search':
        return Icons.search;
      case 'social':
        return Icons.share;
      case 'email':
        return Icons.email;
      case 'referral':
        return Icons.link;
      default:
        return Icons.public;
    }
  }

  Color _getTrafficColor(String source) {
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

  Color _getAlertColor(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.critical:
        return Colors.red;
      case AlertSeverity.high:
        return Colors.orange;
      case AlertSeverity.medium:
        return Colors.yellow.shade700;
      case AlertSeverity.low:
        return Colors.blue;
    }
  }

  Color _getMovementColor(MovementType type) {
    switch (type) {
      case MovementType.sale:
        return Colors.red;
      case MovementType.restock:
        return Colors.green;
      case MovementType.adjustment:
        return Colors.blue;
      case MovementType.returned:
        return Colors.orange;
    }
  }

  IconData _getMovementIcon(MovementType type) {
    switch (type) {
      case MovementType.sale:
        return Icons.remove_shopping_cart;
      case MovementType.restock:
        return Icons.add_shopping_cart;
      case MovementType.adjustment:
        return Icons.edit;
      case MovementType.returned:
        return Icons.keyboard_return;
    }
  }

  void _showExportOptions() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Export Analytics Data'),
            content: const Text(
              'Export functionality will be implemented in the next phase.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _showAnalyticsSettings() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Analytics Settings'),
            content: const Text(
              'Settings functionality will be implemented in the next phase.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }
}
