import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import '../../data/models/analytics_models.dart';
import '../../services/business_analytics_service.dart';

/// Professional Analytics and Reports Dashboard Screen
class ProfessionalAnalyticsDashboard extends ConsumerStatefulWidget {
  const ProfessionalAnalyticsDashboard({super.key});

  @override
  ConsumerState<ProfessionalAnalyticsDashboard> createState() =>
      _ProfessionalAnalyticsDashboardState();
}

class _ProfessionalAnalyticsDashboardState
    extends ConsumerState<ProfessionalAnalyticsDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _errorMessage;

  // Selected time range: '7d', '30d', '90d', '1y', 'all'
  String _selectedTimeRange = '30d';

  // Analytics data
  SalesAnalytics? _salesAnalytics;
  UserAnalytics? _userAnalytics;
  InventoryAnalytics? _inventoryAnalytics;
  Map<String, dynamic>? _dashboardOverview;
  List<DailySales> _dailySalesHistory = [];
  List<MonthlySales> _monthlySalesHistory = [];
  List<TopProduct> _topProducts = [];
  List<CategorySales> _categorySales = [];
  List<PaymentMethodMetric> _paymentMethods = [];
  List<InventoryAlert> _inventoryAlerts = [];
  List<StockMovement> _recentMovements = [];
  List<Map<String, dynamic>> _recentActivity = [];

  final currencyFormatter = NumberFormat.currency(symbol: 'ETB ', decimalDigits: 2);
  final compactCurrencyFormatter = NumberFormat.compactSimpleCurrency();
  final integerFormatter = NumberFormat('#,##0');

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
      final data = await service.getDashboardData(timeRange: _selectedTimeRange);

      final summary = Map<String, dynamic>.from(data['summary'] ?? {});
      final dailySales = (data['dailySalesHistory'] as List? ?? [])
          .map((e) => DailySales.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final monthlySales = (data['monthlySalesHistory'] as List? ?? [])
          .map((e) => MonthlySales.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final topProds = (data['topProducts'] as List? ?? [])
          .map((e) => TopProduct.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final catSales = (data['categorySales'] as List? ?? [])
          .map((e) => CategorySales.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final paymentM = (data['paymentMethods'] as List? ?? [])
          .map((e) => PaymentMethodMetric.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final invAlerts = (data['inventoryAlerts'] as List? ?? [])
          .map((e) => InventoryAlert.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final stockMovs = (data['recentMovements'] as List? ?? [])
          .map((e) => StockMovement.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final recentActs = List<Map<String, dynamic>>.from(data['recentActivity'] ?? []);

      // Parse User Acquisition
      final userAcquisition = Map<String, dynamic>.from(data['userAcquisition'] ?? {});
      final totalTraffic = userAcquisition.values.fold<int>(
        0,
        (sum, val) => sum + (val is num ? val.toInt() : 0),
      );
      final trafficSources = userAcquisition.entries.map((e) {
        final users = e.value is num ? (e.value as num).toInt() : 0;
        final pct = totalTraffic > 0 ? (users / totalTraffic) * 100 : 0.0;
        return TrafficSource(
          source: e.key,
          users: users,
          percentage: pct,
          color: TrafficSource.fromJson({'source': e.key}).color,
        );
      }).toList();

      // Build typed models
      final salesAnalytics = SalesAnalytics(
        totalRevenue: (summary['totalRevenue'] as num?)?.toDouble() ?? 0.0,
        monthlyRevenue: (summary['monthlyRevenue'] as num?)?.toDouble() ?? 0.0,
        dailyRevenue: (summary['dailyRevenue'] as num?)?.toDouble() ?? 0.0,
        totalOrders: summary['totalOrders'] is int ? summary['totalOrders'] : 0,
        monthlyOrders: summary['monthlyOrders'] is int ? summary['monthlyOrders'] : 0,
        dailyOrders: summary['dailyOrders'] is int ? summary['dailyOrders'] : 0,
        averageOrderValue: (summary['averageOrderValue'] as num?)?.toDouble() ?? 0.0,
        conversionRate: double.tryParse(summary['conversionRate']?.toString() ?? '0') ?? 0.0,
        conversionRateAvailable: summary['conversionRateAvailable'] == true,
        revenueGrowth: (summary['revenueGrowth'] as num?)?.toDouble() ?? 0.0,
        orderGrowth: (summary['orderGrowth'] as num?)?.toDouble() ?? 0.0,
        dailySalesHistory: dailySales,
        monthlySalesHistory: monthlySales,
        topProducts: topProds,
        categorySales: catSales,
        paymentMethods: paymentM,
      );

      final userEngagementList = (data['engagementData'] as List? ?? [])
          .map((e) => UserEngagement.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final userAnalytics = UserAnalytics(
        totalUsers: summary['totalUsers'] is int ? summary['totalUsers'] : 0,
        activeUsers: summary['activeUsers'] is int ? summary['activeUsers'] : 0,
        newUsers: summary['newUsers'] is int ? summary['newUsers'] : 0,
        buyerCount: summary['buyerCount'] is int ? summary['buyerCount'] : 0,
        sellerCount: summary['sellerCount'] is int ? summary['sellerCount'] : 0,
        verifiedSellerCount: summary['verifiedSellerCount'] is int ? summary['verifiedSellerCount'] : 0,
        adminCount: summary['adminCount'] is int ? summary['adminCount'] : 0,
        retentionRate: 0.0,
        userGrowth: 0.0,
        bounceRate: 0.0,
        averageSessionDuration: Duration.zero,
        engagementData: userEngagementList,
        trafficSources: trafficSources,
      );

      final inventoryAnalytics = InventoryAnalytics(
        totalProducts: summary['totalProducts'] is int ? summary['totalProducts'] : 0,
        inStockProducts: summary['inStockProducts'] is int ? summary['inStockProducts'] : 0,
        lowStockProducts: summary['lowStockAlerts'] is int ? summary['lowStockAlerts'] : 0,
        outOfStockProducts: summary['outOfStockAlerts'] is int ? summary['outOfStockAlerts'] : 0,
        totalInventoryValue: (summary['totalInventoryValue'] as num?)?.toDouble() ?? 0.0,
        alerts: invAlerts,
        recentMovements: stockMovs,
        stockByCategory: Map<String, int>.from(summary['stockByCategory'] ?? {}),
      );

      if (mounted) {
        setState(() {
          _dashboardOverview = summary;
          _salesAnalytics = salesAnalytics;
          _userAnalytics = userAnalytics;
          _inventoryAnalytics = inventoryAnalytics;
          _dailySalesHistory = dailySales;
          _monthlySalesHistory = monthlySales;
          _topProducts = topProds;
          _categorySales = catSales;
          _paymentMethods = paymentM;
          _inventoryAlerts = invAlerts;
          _recentMovements = stockMovs;
          _recentActivity = recentActs;
          _isLoading = false;
        });
      }
    } catch (e, stack) {
      logger.e('Failed to load analytics: $e\n$stack');
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load analytics: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _onTimeRangeChanged(String range) {
    if (_selectedTimeRange == range) return;
    setState(() {
      _selectedTimeRange = range;
    });
    _loadAnalyticsData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: _buildAppBar(),
      body: _isLoading
          ? _buildLoadingState()
          : _errorMessage != null
              ? _buildErrorState()
              : WebLayout.constrain(_buildDashboardContent()),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Analytics & reports', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.35)),
          Text('Marketplace performance overview', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
      actions: [
        IconButton.filledTonal(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAnalyticsData, tooltip: 'Refresh'),
        IconButton(icon: const Icon(Icons.ios_share_rounded), onPressed: _showExportReportSheet, tooltip: 'Export report'),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(92),
        child: Column(
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [
                  _buildTimeChip('7D', '7d', 'Last 7 Days'),
                  const SizedBox(width: 7),
                  _buildTimeChip('30D', '30d', 'Last 30 Days'),
                  const SizedBox(width: 7),
                  _buildTimeChip('90D', '90d', 'Last 3 Months'),
                  const SizedBox(width: 7),
                  _buildTimeChip('1Y', '1y', 'Past Year'),
                  const SizedBox(width: 7),
                  _buildTimeChip('ALL', 'all', 'All Time'),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: AppDesignSystem.warmGold,
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Sales'),
                Tab(text: 'Users'),
                Tab(text: 'Inventory'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeChip(String label, String value, String tooltip) {
    final isSelected = _selectedTimeRange == value;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => _onTimeRangeChanged(value),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppDesignSystem.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppDesignSystem.warmGold),
          ),
          SizedBox(height: 16),
          Text(
            'Preparing analytics report...',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface),
          ),
          SizedBox(height: 6),
          Text(
            'Loading orders, products and customer metrics',
            style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
            const SizedBox(height: 16),
            const Text(
              'Failed to Load Analytics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An unexpected error occurred while loading data.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadAnalyticsData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                foregroundColor: AppDesignSystem.onPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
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

  // ===========================================================================
  // 1. OVERVIEW TAB
  // ===========================================================================
  Widget _buildOverviewTab() {
    final ov = _dashboardOverview ?? {};
    final totalRev = (ov['totalRevenue'] as num?)?.toDouble() ?? 0.0;
    final totalOrd = ov['totalOrders'] is int ? ov['totalOrders'] as int : 0;
    final aov = (ov['averageOrderValue'] as num?)?.toDouble() ?? 0.0;
    final totalUsers = ov['totalUsers'] is int ? ov['totalUsers'] as int : 0;
    final revGrowth = (ov['revenueGrowth'] as num?)?.toDouble() ?? 0.0;
    final ordGrowth = (ov['orderGrowth'] as num?)?.toDouble() ?? 0.0;
    final stockAlerts = (ov['lowStockAlerts'] as int? ?? 0) + (ov['outOfStockAlerts'] as int? ?? 0);

    return RefreshIndicator(
      onRefresh: _loadAnalyticsData,
      color: AppDesignSystem.warmGold,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Financial metrics in this Flutter dashboard show paid ETB platform orders only. Direct seller settlements are excluded from these totals.',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
            // Period Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(
                    'Reporting Window: ${_getTimeRangeLabel(_selectedTimeRange)}',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const Spacer(),

                ],
              ),
            ),
            const SizedBox(height: 16),

            // Executive KPI Cards
            Row(
              children: [
                Expanded(
                  child: _buildExecutiveKpiCard(
                    title: 'Paid Revenue (ETB)',
                    value: 'ETB ${_formatCurrency(totalRev)}',
                    icon: Icons.attach_money_rounded,
                    accentColor: AppDesignSystem.primary,
                    growth: revGrowth,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildExecutiveKpiCard(
                    title: 'Paid ETB Orders',
                    value: integerFormatter.format(totalOrd),
                    icon: Icons.shopping_bag_outlined,
                    accentColor: AppDesignSystem.info,
                    growth: ordGrowth,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildExecutiveKpiCard(
                    title: 'Avg Order Value',
                    value: 'ETB ${aov.toStringAsFixed(2)}',
                    icon: Icons.receipt_long_outlined,
                    accentColor: const Color(0xFFE65100),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildExecutiveKpiCard(
                    title: 'Registered Users',
                    value: integerFormatter.format(totalUsers),
                    icon: Icons.people_alt_outlined,
                    accentColor: const Color(0xFF6A1B9A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Revenue Sparkline Chart
            _buildRevenueOverviewChart(),
            const SizedBox(height: 20),

            // Quick Platform Health Card
            _buildPlatformHealthCard(ov, stockAlerts),
            const SizedBox(height: 20),

            // Live Activity Stream
            _buildRecentActivitySection(),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutiveKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    double? growth,
  }) {
    final theme = Theme.of(context);
    final isPositive = (growth ?? 0) >= 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(11)),
                child: Icon(icon, color: accentColor, size: 19),
              ),
              const Spacer(),
              if (growth != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isPositive ? AppDesignSystem.success : AppDesignSystem.error).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text('${isPositive ? '+' : '−'}${growth.abs().toStringAsFixed(1)}%', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isPositive ? AppDesignSystem.success : AppDesignSystem.error)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: theme.colorScheme.onSurface)),
        ],
      ),
    );
  }

  Widget _buildRevenueOverviewChart() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Revenue & Order Trend',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Daily sales volume and transaction cadence',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Sales Curve',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppDesignSystem.warmGold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: _dailySalesHistory.isEmpty
                ? const Center(child: Text('No sales data recorded in this timeframe'))
                : SfCartesianChart(
                    margin: EdgeInsets.zero,
                    plotAreaBorderWidth: 0,
                    primaryXAxis: DateTimeAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      dateFormat: DateFormat('MM/dd'),
                      labelStyle: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    primaryYAxis: NumericAxis(
                      numberFormat: NumberFormat.compactSimpleCurrency(),
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: MajorGridLines(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        dashArray: const <double>[4, 4],
                      ),
                      labelStyle: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    tooltipBehavior: TooltipBehavior(
                      enable: true,
                      header: '',
                      canShowMarker: true,
                      format: 'point.x : point.y',
                    ),
                    series: <CartesianSeries>[
                      SplineAreaSeries<DailySales, DateTime>(
                        name: 'Revenue',
                        dataSource: _dailySalesHistory,
                        xValueMapper: (DailySales s, _) => s.date,
                        yValueMapper: (DailySales s, _) => s.revenue,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppDesignSystem.warmGold.withValues(alpha: 0.4),
                            AppDesignSystem.warmGold.withValues(alpha: 0.0),
                          ],
                        ),
                        borderColor: AppDesignSystem.warmGold,
                        borderWidth: 2.5,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformHealthCard(Map<String, dynamic> ov, int stockAlerts) {
    final totalProds = ov['totalProducts'] is int ? ov['totalProducts'] as int : 0;
    final conversionRateAvailable = ov['conversionRateAvailable'] == true;
    final convRate = ov['conversionRate']?.toString() ?? '0.0';
    final activeUsersAvailable = ov['activeUsersAvailable'] == true;
    final activeUsers = ov['activeUsers'] is int ? ov['activeUsers'] as int : 0;
    final activeUsersLabel = activeUsersAvailable ? integerFormatter.format(activeUsers) : 'Not tracked';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Operational Health Summary',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildHealthIndicator(
                title: 'Conversion',
                value: conversionRateAvailable ? '$convRate%' : 'Not tracked',
                color: Colors.teal,
                icon: Icons.trending_up_rounded,
              ),
              _buildHealthIndicator(
                title: 'Catalog SKUs',
                value: integerFormatter.format(totalProds),
                color: Colors.indigo,
                icon: Icons.category_outlined,
              ),
              _buildHealthIndicator(
                title: 'Stock Alerts',
                value: integerFormatter.format(stockAlerts),
                color: stockAlerts > 0 ? Colors.red : Colors.green,
                icon: Icons.warning_amber_rounded,
              ),
              _buildHealthIndicator(
                title: 'Active Users',
                value: activeUsersLabel,
                color: Colors.purple,
                icon: Icons.person_pin_circle_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHealthIndicator({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Recent Activity',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                '${_recentActivity.length} events',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentActivity.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: Text('No recent activity recorded')),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentActivity.length,
              separatorBuilder: (context, index) => Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              itemBuilder: (context, index) {
                final act = _recentActivity[index];
                final type = act['type']?.toString() ?? 'order';
                final msg = act['message']?.toString() ?? '';
                final time = act['timestamp']?.toString() ?? '';

                Color iconColor = Colors.blue;
                IconData iconData = Icons.receipt_rounded;
                if (type == 'user') {
                  iconColor = Colors.purple;
                  iconData = Icons.person_add_alt_1_rounded;
                } else if (type == 'inventory') {
                  iconColor = Colors.orange;
                  iconData = Icons.inventory_2_outlined;
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: iconColor.withValues(alpha: 0.12),
                        child: Icon(iconData, color: iconColor, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          msg,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatRelativeTime(time),
                        style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. SALES TAB
  // ===========================================================================
  Widget _buildSalesTab() {
    final sales = _salesAnalytics;
    if (sales == null) {
      return const Center(child: Text('No sales data available'));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalyticsData,
      color: AppDesignSystem.warmGold,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sales KPI Summary Cards
            Row(
              children: [
                Expanded(
                  child: _buildSalesStatBox(
                    'Period Revenue',
                    'ETB ${_formatCurrency(sales.totalRevenue)}',
                    Icons.payments_outlined,
                    Colors.green.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSalesStatBox(
                    'Orders Processed',
                    integerFormatter.format(sales.totalOrders),
                    Icons.local_shipping_outlined,
                    Colors.blue.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildSalesStatBox(
                    'Average Ticket',
                    'ETB ${sales.averageOrderValue.toStringAsFixed(2)}',
                    Icons.shopping_cart_checkout_outlined,
                    Colors.orange.shade800,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSalesStatBox(
                    'Conversion Rate',
                    sales.conversionRateAvailable ? '${sales.conversionRate.toStringAsFixed(1)}%' : 'Not tracked',
                    Icons.auto_graph_rounded,
                    Colors.purple.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Revenue & Order Volume Dual Chart
            _buildInteractiveSalesChart(),
            const SizedBox(height: 20),

            // Category Breakdown
            _buildCategorySalesCard(),
            const SizedBox(height: 20),

            // Top Products Leaderboard
            _buildTopProductsCard(),
            const SizedBox(height: 20),

            // Payment Methods Breakdown
            _buildPaymentMethodsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesStatBox(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveSalesChart() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenue & Order Cadence',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Combined analysis of daily gross revenue vs completed transactions',
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: _dailySalesHistory.isEmpty
                ? const Center(child: Text('No daily sales history available'))
                : SfCartesianChart(
                    legend: const Legend(
                      isVisible: true,
                      position: LegendPosition.top,
                      alignment: ChartAlignment.center,
                    ),
                    primaryXAxis: DateTimeAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      dateFormat: DateFormat('MM/dd'),
                    ),
                    primaryYAxis: NumericAxis(
                      name: 'RevenueAxis',
                      numberFormat: NumberFormat.compactSimpleCurrency(),
                      majorGridLines: MajorGridLines(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        dashArray: const [4, 4],
                      ),
                    ),
                    axes: <ChartAxis>[
                      NumericAxis(
                        name: 'OrderAxis',
                        opposedPosition: true,
                        interval: 5,
                        majorGridLines: const MajorGridLines(width: 0),
                        title: AxisTitle(text: 'Orders'),
                      ),
                    ],
                    tooltipBehavior: TooltipBehavior(enable: true),
                    series: <CartesianSeries>[
                      ColumnSeries<DailySales, DateTime>(
                        name: 'Orders',
                        yAxisName: 'OrderAxis',
                        dataSource: _dailySalesHistory,
                        xValueMapper: (DailySales s, _) => s.date,
                        yValueMapper: (DailySales s, _) => s.orders,
                        color: Colors.blue.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      SplineSeries<DailySales, DateTime>(
                        name: 'Revenue (ETB)',
                        yAxisName: 'RevenueAxis',
                        dataSource: _dailySalesHistory,
                        xValueMapper: (DailySales s, _) => s.date,
                        yValueMapper: (DailySales s, _) => s.revenue,
                        color: AppDesignSystem.warmGold,
                        width: 3,
                        markerSettings: const MarkerSettings(isVisible: true, width: 6, height: 6),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySalesCard() {
    final categories = _categorySales;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Category Revenue Share',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                '${categories.length} segments',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (categories.isEmpty)
            const Center(child: Text('No category breakdown available'))
          else ...[
            // Progress Bar Composition
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: categories.map((cat) {
                    final flexVal = (cat.percentage * 10).round().clamp(1, 1000);
                    return Expanded(
                      flex: flexVal,
                      child: Container(color: cat.color),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Category List
            ...categories.map(
              (cat) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        cat.categoryName,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      'ETB ${_formatCurrency(cat.revenue)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 48,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${cat.percentage.toStringAsFixed(1)}%',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopProductsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Top Performing Products',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                'By Gross Sales',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_topProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: Text('No product sales recorded yet')),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _topProducts.length,
              separatorBuilder: (context, index) => Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              itemBuilder: (context, index) {
                final prod = _topProducts[index];
                final rank = index + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        alignment: Alignment.center,
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: rank <= 3 ? AppDesignSystem.warmGold : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 40,
                          height: 40,
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          child: prod.imageUrl.isNotEmpty
                              ? Image.network(
                                  prod.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(Icons.image, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                )
                              : Icon(Icons.shopping_bag_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prod.name,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${prod.unitsSold} units sold • ⭐ ${prod.averageRating.toStringAsFixed(1)}',
                              style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'ETB ${_formatCurrency(prod.revenue)}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Gateway Distribution',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          if (_paymentMethods.isEmpty)
            const Center(child: Text('No payment method data available'))
          else
            ..._paymentMethods.map((pm) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: pm.color.withValues(alpha: 0.15),
                        child: Icon(Icons.credit_card, size: 13, color: pm.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pm.method,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${pm.count} txns',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ETB ${_formatCurrency(pm.totalAmount)}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. USERS TAB
  // ===========================================================================
  Widget _buildUsersTab() {
    final user = _userAnalytics;
    if (user == null) {
      return const Center(child: Text('No user analytics available'));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalyticsData,
      color: AppDesignSystem.warmGold,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User KPI Grid
            Row(
              children: [
                Expanded(
                  child: _buildSalesStatBox(
                    'Total Customers',
                    integerFormatter.format(user.totalUsers),
                    Icons.groups_outlined,
                    Colors.purple.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSalesStatBox(
                    'New Signups',
                    integerFormatter.format(user.newUsers),
                    Icons.person_add_alt_1_outlined,
                    Colors.green.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildSalesStatBox(
                    'Seller Accounts',
                    integerFormatter.format(user.sellerCount),
                    Icons.storefront_outlined,
                    Colors.teal.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSalesStatBox(
                    'Verified Merchants',
                    integerFormatter.format(user.verifiedSellerCount),
                    Icons.verified_outlined,
                    Colors.blue.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // User Registration Growth Chart
            if (user.engagementData.isNotEmpty) ...[
              _buildUserGrowthChart(user),
              const SizedBox(height: 20),
            ],

            // User Role Distribution Card
            _buildUserRolesCard(user),
            const SizedBox(height: 20),

            // Traffic & Acquisition Sources
            _buildTrafficSourcesCard(user),
          ],
        ),
      ),
    );
  }

  Widget _buildUserGrowthChart(UserAnalytics user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'New User Registrations',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Daily customer onboarding and platform adoption',
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: SfCartesianChart(
              margin: EdgeInsets.zero,
              plotAreaBorderWidth: 0,
              primaryXAxis: DateTimeAxis(
                majorGridLines: const MajorGridLines(width: 0),
                dateFormat: DateFormat('MM/dd'),
              ),
              primaryYAxis: NumericAxis(
                interval: 1,
                axisLine: const AxisLine(width: 0),
                majorTickLines: const MajorTickLines(size: 0),
                majorGridLines: MajorGridLines(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  dashArray: const <double>[4, 4],
                ),
              ),
              tooltipBehavior: TooltipBehavior(enable: true),
              series: <CartesianSeries>[
                ColumnSeries<UserEngagement, DateTime>(
                  name: 'Signups',
                  dataSource: user.engagementData,
                  xValueMapper: (UserEngagement e, _) => e.date,
                  yValueMapper: (UserEngagement e, _) => e.uniqueUsers,
                  color: Colors.purple.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserRolesCard(UserAnalytics user) {
    final total = user.totalUsers > 0 ? user.totalUsers : 1;
    final buyerPct = (user.buyerCount / total * 100).clamp(0.0, 100.0);
    final sellerPct = (user.sellerCount / total * 100).clamp(0.0, 100.0);
    final adminPct = (user.adminCount / total * 100).clamp(0.0, 100.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'User Ecosystem Breakdown',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Distribution of accounts across buyers, merchants, and staff',
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _buildRoleBar('Buyers & Shoppers', user.buyerCount, buyerPct, Colors.blue),
          const SizedBox(height: 10),
          _buildRoleBar('Merchant Sellers', user.sellerCount, sellerPct, Colors.teal),
          const SizedBox(height: 10),
          _buildRoleBar('Administrators', user.adminCount, adminPct, Colors.deepPurple),
        ],
      ),
    );
  }

  Widget _buildRoleBar(String label, int count, double percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(
              '$count accounts (${percentage.toStringAsFixed(1)}%)',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (percentage / 100).clamp(0.01, 1.0),
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildTrafficSourcesCard(UserAnalytics user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Acquisition & Traffic Channels',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          if (user.trafficSources.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Traffic-source attribution is not available because visit tracking is not configured.',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            )
          else
            ...user.trafficSources.map((source) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: source.color.withValues(alpha: 0.15),
                      child: Icon(_getTrafficIcon(source.source), size: 14, color: source.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        source.source,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${integerFormatter.format(source.users)} visits',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${source.percentage.toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. INVENTORY TAB
  // ===========================================================================
  Widget _buildInventoryTab() {
    final inv = _inventoryAnalytics;
    if (inv == null) {
      return const Center(child: Text('No inventory data available'));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalyticsData,
      color: AppDesignSystem.warmGold,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Inventory Valuation Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E1E1E), Color(0xFF2C2C2C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, color: AppDesignSystem.warmGold, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Total Catalog Valuation',
                        style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      const Spacer(),
                      Text(
                        '${inv.totalProducts} Total SKUs',
                        style: TextStyle(color: AppDesignSystem.warmGold, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ETB ${_formatCurrency(inv.totalInventoryValue)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Inventory Health Gauge Summary
            Row(
              children: [
                Expanded(
                  child: _buildInventoryStatCard(
                    'In Stock',
                    integerFormatter.format(inv.inStockProducts),
                    Colors.green.shade600,
                    Icons.check_circle_outline_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildInventoryStatCard(
                    'Low Stock',
                    integerFormatter.format(inv.lowStockProducts),
                    Colors.orange.shade700,
                    Icons.warning_amber_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildInventoryStatCard(
                    'Out of Stock',
                    integerFormatter.format(inv.outOfStockProducts),
                    Colors.red.shade700,
                    Icons.cancel_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Stock Alerts Section
            _buildStockAlertsCard(inv),
            const SizedBox(height: 20),

            // Recent Stock Movements Audit
            _buildStockMovementsCard(inv),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStockAlertsCard(InventoryAnalytics inv) {
    final alerts = inv.alerts;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Priority Stock Alerts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: alerts.isNotEmpty ? Colors.red.shade50 : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${alerts.length} Action Needed',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: alerts.isNotEmpty ? Colors.red.shade700 : Colors.green.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
                    SizedBox(width: 8),
                    Text('All product catalog items are sufficiently stocked!'),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: alerts.length.clamp(0, 10),
              separatorBuilder: (context, index) => Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                final isOut = alert.currentStock == 0;
                final badgeColor = isOut ? Colors.red : Colors.orange;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 38,
                          height: 38,
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          child: alert.imageUrl != null && alert.imageUrl!.isNotEmpty
                              ? Image.network(
                                  alert.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(Icons.image, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                )
                              : Icon(Icons.inventory_2_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert.productName,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Unit Price: ${alert.currency} ${alert.price.toStringAsFixed(2)} • Min Level: ${alert.reorderLevel}',
                              style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          isOut ? 'OUT OF STOCK' : '${alert.currentStock} REMAINING',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildStockMovementsCard(InventoryAnalytics inv) {
    final movements = inv.recentMovements;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Stock Movement Audit Log',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          if (movements.isEmpty)
            const Center(child: Text('No stock movements recorded'))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: movements.length,
              separatorBuilder: (context, index) => Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              itemBuilder: (context, index) {
                final m = movements[index];
                final isPositive = m.quantity > 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        isPositive ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded,
                        color: isPositive ? Colors.green : Colors.redAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.productName,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              m.type.name.toUpperCase(),
                              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        isPositive ? '+${m.quantity}' : '${m.quantity}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. EXPORT & BUSINESS REPORT
  // ===========================================================================
  void _showExportReportSheet() {
    final ov = _dashboardOverview ?? {};
    final totalRev = (ov['totalRevenue'] as num?)?.toDouble() ?? 0.0;
    final totalOrd = ov['totalOrders'] is int ? ov['totalOrders'] as int : 0;
    final aov = (ov['averageOrderValue'] as num?)?.toDouble() ?? 0.0;
    final totalUsers = ov['totalUsers'] is int ? ov['totalUsers'] as int : 0;
    final totalProds = ov['totalProducts'] is int ? ov['totalProducts'] as int : 0;
    final invVal = (ov['totalInventoryValue'] as num?)?.toDouble() ?? 0.0;

    final reportContent = StringBuffer();
    reportContent.writeln('========================================');
    reportContent.writeln('  ZEMEN E-COMMERCE BUSINESS REPORT');
    reportContent.writeln('  Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}');
    reportContent.writeln('  Window: ${_getTimeRangeLabel(_selectedTimeRange)}');
    reportContent.writeln('========================================\n');
    reportContent.writeln('1. EXECUTIVE SUMMARY:');
    reportContent.writeln('   - Gross Revenue: ETB ${_formatCurrency(totalRev)}');
    reportContent.writeln('   - Orders Processed: $totalOrd');
    reportContent.writeln('   - Average Order Value: ETB ${aov.toStringAsFixed(2)}');
    reportContent.writeln('   - Total Registered Customers: $totalUsers');
    reportContent.writeln('   - Active Catalog SKUs: $totalProds');
    reportContent.writeln('   - Total Inventory Valuation: ETB ${_formatCurrency(invVal)}\n');

    if (_topProducts.isNotEmpty) {
      reportContent.writeln('2. TOP SELLING PRODUCTS:');
      for (int i = 0; i < _topProducts.length; i++) {
        final p = _topProducts[i];
        reportContent.writeln('   #${i + 1} ${p.name}: ${p.unitsSold} units | ETB ${_formatCurrency(p.revenue)}');
      }
      reportContent.writeln('');
    }

    if (_categorySales.isNotEmpty) {
      reportContent.writeln('3. CATEGORY BREAKDOWN:');
      for (final c in _categorySales) {
        reportContent.writeln('   - ${c.categoryName}: ETB ${_formatCurrency(c.revenue)} (${c.percentage.toStringAsFixed(1)}%)');
      }
      reportContent.writeln('');
    }

    if (_inventoryAlerts.isNotEmpty) {
      reportContent.writeln('4. STOCK ALERTS (${_inventoryAlerts.length} items):');
      for (final a in _inventoryAlerts.take(10)) {
        reportContent.writeln('   - ${a.productName}: ${a.currentStock} in stock [${a.severity.name.toUpperCase()}]');
      }
      reportContent.writeln('');
    }
    reportContent.writeln('========================================');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Export Business Report',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Share or download the executive summary for ${_getTimeRangeLabel(_selectedTimeRange)}.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Container(
                height: 180,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    reportContent.toString(),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: reportContent.toString()));
                        Navigator.pop(context);
                        AppSnackBar.showSuccess(
                          context,
                          message: 'Report copied to clipboard!',
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy Text'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await ShareHelper.shareText(
                          context: context,
                          text: reportContent.toString(),
                          subject: 'MUDAY E-Commerce Business Report',
                          title: 'Export Business Report',
                          copiedMessage: 'Report copied to clipboard!',
                        );
                      },
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Share Report'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppDesignSystem.primary,
                        foregroundColor: AppDesignSystem.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================
  String _getTimeRangeLabel(String range) {
    switch (range.toLowerCase()) {
      case '7d':
        return 'Last 7 Days';
      case '30d':
        return 'Last 30 Days';
      case '90d':
        return 'Last 3 Months';
      case '1y':
        return 'Past 1 Year';
      case 'all':
        return 'All Time History';
      default:
        return 'Last 30 Days';
    }
  }

  String _formatCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    } else if (value >= 10000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(2);
  }

  String _formatRelativeTime(String timestamp) {
    if (timestamp.isEmpty) return '';
    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return DateFormat('MM/dd').format(date);
    } catch (_) {
      return '';
    }
  }

  IconData _getTrafficIcon(String source) {
    switch (source.toLowerCase()) {
      case 'mobile app':
        return Icons.smartphone_rounded;
      case 'direct':
        return Icons.language_rounded;
      case 'social media':
      case 'social':
        return Icons.share_rounded;
      case 'search':
        return Icons.search_rounded;
      case 'referral':
        return Icons.link_rounded;
      default:
        return Icons.public_rounded;
    }
  }
}
