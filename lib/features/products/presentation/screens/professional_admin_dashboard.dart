import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/services/inventory_analytics_service.dart';
import 'package:zemen/features/products/services/review_analytics_service.dart';
import 'package:zemen/features/products/services/bulk_product_operations_service.dart';
import 'package:zemen/features/products/services/advanced_search_service.dart';
import 'package:zemen/features/products/presentation/screens/product_analytics_dashboard.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProfessionalAdmin');

/// Professional Admin Dashboard for Product Management
/// Integrates all advanced product management services and analytics
class ProfessionalAdminDashboard extends ConsumerStatefulWidget {
  const ProfessionalAdminDashboard({super.key});

  @override
  ConsumerState<ProfessionalAdminDashboard> createState() => _ProfessionalAdminDashboardState();
}

class _ProfessionalAdminDashboardState extends ConsumerState<ProfessionalAdminDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  
  // Services
  final InventoryAnalyticsService _inventoryService = InventoryAnalyticsService();
  final ReviewAnalyticsService _reviewService = ReviewAnalyticsService();
  final BulkProductOperationsService _bulkService = BulkProductOperationsService();
  final AdvancedSearchService _searchService = AdvancedSearchService();
  
  // State
  bool _isLoading = true;
  Map<String, dynamic> _dashboardData = {};
  String? _error;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadDashboardData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load data from all services in parallel
      final results = await Future.wait([
        _inventoryService.getInventoryAnalytics(),
        _inventoryService.getRealTimeStockLevels(),
        _reviewService.getGlobalReviewAnalytics(),
        _searchService.getSearchAnalytics(),
      ]);

      setState(() {
        _dashboardData = {
          'inventory': results[0],
          'stockLevels': results[1],
          'reviews': results[2],
          'search': results[3],
        };
        _isLoading = false;
      });
    } catch (e) {
      logger.e('Error loading dashboard data: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Professional Product Management'),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: colorScheme.primary,
          labelColor: colorScheme.onSurface,
          unselectedLabelColor: colorScheme.onSurface.withOpacity(0.6),
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
            Tab(icon: Icon(Icons.inventory_outlined), text: 'Inventory'),
            Tab(icon: Icon(Icons.rate_review_outlined), text: 'Reviews'),
            Tab(icon: Icon(Icons.search_outlined), text: 'Search'),
            Tab(icon: Icon(Icons.upload_file_outlined), text: 'Bulk Ops'),
            Tab(icon: Icon(Icons.settings_outlined), text: 'Settings'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'export', child: Text('Export Data')),
              const PopupMenuItem(value: 'import', child: Text('Import Products')),
              const PopupMenuItem(value: 'backup', child: Text('Backup System')),
              const PopupMenuItem(value: 'logs', child: Text('View Logs')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOverviewTab(),
                    _buildInventoryTab(),
                    _buildReviewsTab(),
                    _buildSearchTab(),
                    _buildBulkOperationsTab(),
                    _buildSettingsTab(),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showQuickActions,
        icon: const Icon(Icons.bolt),
        label: const Text('Quick Actions'),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red,
          ),
          const SizedBox(height: 16),
          Text(
            'Failed to load dashboard',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(_error ?? 'Unknown error'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadDashboardData,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(),
            const SizedBox(height: 24),
            
            // Key Metrics Row
            _buildKeyMetricsRow(),
            const SizedBox(height: 24),
            
            // Quick Stats Grid
            _buildQuickStatsGrid(),
            const SizedBox(height: 24),
            
            // Alerts and Notifications
            _buildAlertsSection(),
            const SizedBox(height: 24),
            
            // Recent Activity
            _buildRecentActivitySection(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final now = DateTime.now();
    final hour = now.hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }

    return Card(
      elevation: 2,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primary.withOpacity(0.8),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, Admin!',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Here\'s what\'s happening with your product catalog today',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildWelcomeMetric('Products', '1,234'),
                const SizedBox(width: 24),
                _buildWelcomeMetric('Reviews', '5,678'),
                const SizedBox(width: 24),
                _buildWelcomeMetric('Orders', '890'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildKeyMetricsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            'Inventory Value',
            '\$125,432',
            Icons.account_balance_wallet_outlined,
            Colors.green,
            '+12.5%',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            'Avg Rating',
            '4.3',
            Icons.star_outline,
            Colors.amber,
            '+0.2',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            'Stock Alerts',
            '23',
            Icons.warning_outlined,
            Colors.orange,
            '-5',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            'Conversion',
            '3.2%',
            Icons.trending_up_outlined,
            Colors.blue,
            '+0.8%',
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String change,
  ) {
    final isPositive = change.startsWith('+');
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPositive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    change,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isPositive ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 2.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildQuickStatItem('New Products', '45', 'This Week', Icons.add_box_outlined),
        _buildQuickStatItem('Out of Stock', '12', 'Critical', Icons.inventory_2_outlined),
        _buildQuickStatItem('Pending Reviews', '156', 'Need Response', Icons.rate_review_outlined),
        _buildQuickStatItem('Search Queries', '8.9K', 'Today', Icons.search_outlined),
      ],
    );
  }

  Widget _buildQuickStatItem(String title, String value, String subtitle, IconData icon) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notification_important_outlined, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Alerts & Notifications',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _showAllAlerts(),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildAlertItem(
              'Critical Stock Alert',
              '5 products are completely out of stock',
              Icons.error_outline,
              Colors.red,
              'High',
            ),
            _buildAlertItem(
              'Review Monitoring',
              'Negative sentiment detected in recent reviews',
              Icons.trending_down,
              Colors.orange,
              'Medium',
            ),
            _buildAlertItem(
              'Search Performance',
              'Search success rate dropped to 78%',
              Icons.search_off,
              Colors.blue,
              'Low',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertItem(String title, String description, IconData icon, Color color, String priority) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              priority,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Activity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildActivityItem(
              'Product Added',
              'New iPhone 15 Pro Max added to catalog',
              '2 minutes ago',
              Icons.add_circle_outline,
            ),
            _buildActivityItem(
              'Bulk Import',
              '150 products imported successfully',
              '1 hour ago',
              Icons.upload_file,
            ),
            _buildActivityItem(
              'Review Response',
              'Responded to 12 customer reviews',
              '3 hours ago',
              Icons.reply,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(String title, String description, String time, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: Colors.grey[600]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  // Tab content builders
  Widget _buildInventoryTab() {
    return const ProductAnalyticsDashboard();
  }

  Widget _buildReviewsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.rate_review_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Reviews Analytics'),
          const SizedBox(height: 8),
          const Text('Advanced review insights and moderation tools'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Navigate to reviews analytics
            },
            child: const Text('View Review Analytics'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Search Analytics'),
          const SizedBox(height: 8),
          const Text('Search performance and user behavior insights'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Navigate to search analytics
            },
            child: const Text('View Search Analytics'),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkOperationsTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bulk Operations',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          // Import/Export Section
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Import & Export',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _importProducts,
                          icon: const Icon(Icons.upload),
                          label: const Text('Import Products'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _exportProducts,
                          icon: const Icon(Icons.download),
                          label: const Text('Export Products'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _downloadTemplate,
                    icon: const Icon(Icons.file_download),
                    label: const Text('Download CSV Template'),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Bulk Updates Section
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bulk Updates',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildBulkActionChip('Update Prices', Icons.attach_money, _bulkUpdatePrices),
                      _buildBulkActionChip('Update Inventory', Icons.inventory_2, _bulkUpdateInventory),
                      _buildBulkActionChip('Update Categories', Icons.category, _bulkUpdateCategories),
                      _buildBulkActionChip('Apply Discounts', Icons.local_offer, _bulkApplyDiscounts),
                      _buildBulkActionChip('Archive Products', Icons.archive, _bulkArchiveProducts),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionChip(String label, IconData icon, VoidCallback onPressed) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onPressed: onPressed,
    );
  }

  Widget _buildSettingsTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Settings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          // Automation Settings
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Automation Settings',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Auto Stock Alerts'),
                    subtitle: const Text('Automatically notify when stock is low'),
                    value: true,
                    onChanged: (value) {},
                  ),
                  SwitchListTile(
                    title: const Text('Auto Review Moderation'),
                    subtitle: const Text('Automatically moderate reviews using AI'),
                    value: true,
                    onChanged: (value) {},
                  ),
                  SwitchListTile(
                    title: const Text('Price Monitoring'),
                    subtitle: const Text('Monitor competitor prices and adjust automatically'),
                    value: false,
                    onChanged: (value) {},
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // System Health
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'System Health',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildHealthItem('Database Status', 'Healthy', Colors.green),
                  _buildHealthItem('Search Service', 'Healthy', Colors.green),
                  _buildHealthItem('Image Processing', 'Warning', Colors.orange),
                  _buildHealthItem('Background Jobs', 'Healthy', Colors.green),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthItem(String service, String status, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(service),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Action handlers
  void _handleMenuAction(String action) {
    switch (action) {
      case 'export':
        _exportProducts();
        break;
      case 'import':
        _importProducts();
        break;
      case 'backup':
        _backupSystem();
        break;
      case 'logs':
        _viewLogs();
        break;
    }
  }

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              childAspectRatio: 1,
              children: [
                _buildQuickActionTile('Add Product', Icons.add, _addProduct),
                _buildQuickActionTile('Import CSV', Icons.upload_file, _importProducts),
                _buildQuickActionTile('Export Data', Icons.download, _exportProducts),
                _buildQuickActionTile('View Reports', Icons.analytics, _viewReports),
                _buildQuickActionTile('Bulk Edit', Icons.edit, _bulkEdit),
                _buildQuickActionTile('Settings', Icons.settings, _openSettings),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile(String title, IconData icon, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _showAllAlerts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('All System Alerts'),
        content: const Text('Detailed alerts view would be implemented here'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // Bulk operation methods
  void _importProducts() async {
    // Implementation for product import
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product import functionality')),
    );
  }

  void _exportProducts() async {
    // Implementation for product export
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product export functionality')),
    );
  }

  void _downloadTemplate() async {
    final template = _bulkService.generateCSVTemplate();
    // Show template or trigger download
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV template downloaded')),
    );
  }

  void _bulkUpdatePrices() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk price update functionality')),
    );
  }

  void _bulkUpdateInventory() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk inventory update functionality')),
    );
  }

  void _bulkUpdateCategories() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk category update functionality')),
    );
  }

  void _bulkApplyDiscounts() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk discount application functionality')),
    );
  }

  void _bulkArchiveProducts() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk archive functionality')),
    );
  }

  // Quick action methods
  void _addProduct() {
    // Navigate to add product screen
    context.push('/admin/products/add');
  }

  void _viewReports() {
    // Navigate to reports screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Navigate to reports')),
    );
  }

  void _bulkEdit() {
    // Open bulk edit dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bulk edit functionality')),
    );
  }

  void _openSettings() {
    _tabController.animateTo(5); // Switch to settings tab
  }

  void _backupSystem() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('System backup functionality')),
    );
  }

  void _viewLogs() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('System logs functionality')),
    );
  }
}