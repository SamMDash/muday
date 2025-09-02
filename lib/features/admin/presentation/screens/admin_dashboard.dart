import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/admin_dropdown_data.dart';

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('Overview'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inventory),
                label: Text('Products'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.category),
                label: Text('Categories'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.analytics),
                label: Text('Analytics'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverview();
      case 1:
        return _buildProductsTab();
      case 2:
        return _buildCategoriesTab();
      case 3:
        return _buildAnalyticsTab(context);
      default:
        return _buildOverview();
    }
  }

  Widget _buildOverview() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard Overview',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          // Stats Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Products',
                  '1,234',
                  Icons.inventory,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Active Categories',
                  '48',
                  Icons.category,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Total Orders',
                  '5,678',
                  Icons.shopping_cart,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Revenue',
                  '\$45,678',
                  Icons.attach_money,
                  Colors.purple,
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Quick Actions
          Text(
            'Quick Actions',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _buildActionCard(
                'Product Approval',
                'Review and approve pending products',
                Icons.approval,
                Colors.blue,
                () => setState(
                  () => _selectedIndex = 1,
                ), // Navigate to products tab for approval
              ),
              _buildActionCard(
                'Category Management',
                'Manage product categories and subcategories',
                Icons.category,
                Colors.orange,
                () => setState(() => _selectedIndex = 2),
              ),
              _buildActionCard(
                'Analytics',
                'View product and sales analytics',
                Icons.analytics,
                Colors.purple,
                () => _showComingSoonDialog(context, 'Analytics'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Product Management',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed:
                    () => setState(
                      () => _selectedIndex = 1,
                    ), // Refresh products list
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Search and Filters
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FutureBuilder<List<String>>(
                  future: AdminDropdownData.getBrands(),
                  builder: (context, snapshot) {
                    final brands = snapshot.hasData ? snapshot.data! : [];
                    return DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: 'Brand',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        errorText:
                            snapshot.hasError ? 'Failed to load brands' : null,
                      ),
                      items:
                          ['All', ...brands].map<DropdownMenuItem<String>>((
                            brand,
                          ) {
                            return DropdownMenuItem<String>(
                              value: brand,
                              child: Text(brand),
                            );
                          }).toList(),
                      onChanged: (value) {
                        // Filter by brand
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(
                      value: 'low_stock',
                      child: Text('Low Stock'),
                    ),
                  ],
                  onChanged: (value) {
                    // Filter by status
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Products Table/Grid
          Expanded(child: _buildProductsTable()),
        ],
      ),
    );
  }

  Widget _buildCategoriesTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Category Management',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          // Brand-Category Structure
          Expanded(
            child: FutureBuilder<List<String>>(
              future: AdminDropdownData.getBrands(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text('Error loading brands: ${snapshot.error}'),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No brands available'));
                } else {
                  final brands = snapshot.data!;
                  return ListView(
                    children:
                        brands.map((brand) {
                          return _buildBrandSection(brand);
                        }).toList(),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics & Reports',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildChartCard('Sales Trend', Icons.show_chart)),
              const SizedBox(width: 16),
              Expanded(child: _buildChartCard('Revenue', Icons.attach_money)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildChartCard('Top Products', Icons.star)),
              const SizedBox(width: 16),
              Expanded(
                child: _buildChartCard('Order Volume', Icons.shopping_cart),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.download),
                label: const Text('Export CSV'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Export PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(String title, IconData icon) {
    // Placeholder for chart widget, replace with real chart implementation (e.g. charts_flutter)
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.indigo, size: 28),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 120,
              width: double.infinity,
              color: Colors.grey[200],
              child: const Center(child: Text('Chart Placeholder')),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildStatCard(String title, String value, IconData icon, Color color) {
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
              Icon(icon, color: color, size: 32),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    ),
  );
}

Widget _buildActionCard(
  String title,
  String subtitle,
  IconData icon,
  Color color,
  VoidCallback onTap,
) {
  return SizedBox(
    width: 200,
    child: Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 48),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _buildProductsTable() {
  // Sample data - would come from your backend
  final sampleProducts = [
    _SampleProduct(
      'Bodycon Dress',
      'WOMEN',
      'Dresses',
      'Bodycon Dresses',
      45.99,
      12,
      true,
      'approved',
      DateTime(2025, 8, 20),
      null,
    ),
    _SampleProduct(
      'Graphic Tee',
      'MEN',
      'T-Shirts & Tanks',
      'Graphic Tees',
      19.99,
      25,
      true,
      'pending',
      null,
      null,
    ),
    _SampleProduct(
      'Lipstick Set',
      'BEAUTY',
      'Makeup',
      'Lips',
      29.99,
      8,
      false,
      'rejected',
      null,
      'Not enough product details',
    ),
  ];

  return Card(
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Product')),
          DataColumn(label: Text('Brand')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Price')),
          DataColumn(label: Text('Stock')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Actions')),
        ],
        rows:
            sampleProducts.map((product) {
              return DataRow(
                cells: [
                  DataCell(Text(product.name)),
                  DataCell(Text(product.brand)),
                  DataCell(Text('${product.category} > ${product.section}')),
                  DataCell(Text('\$${product.price.toStringAsFixed(2)}')),
                  DataCell(
                    Row(
                      children: [
                        Text(product.stock.toString()),
                        if (product.stock <= 5)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Tooltip(
                              message: 'Low stock!',
                              child: Icon(
                                Icons.warning,
                                color: Colors.orange,
                                size: 18,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Chip(
                          label: Text(product.isActive ? 'Active' : 'Inactive'),
                          backgroundColor:
                              product.isActive
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Chip(
                            label: Text(product.status),
                            backgroundColor:
                                product.status == 'pending'
                                    ? Colors.orange.shade100
                                    : product.status == 'approved'
                                    ? Colors.blue.shade100
                                    : Colors.red.shade100,
                          ),
                        ),
                        if (product.approvedAt != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Approved: ${product.approvedAt}',
                              style: TextStyle(fontSize: 10),
                            ),
                          ),
                        if (product.rejectionReason != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Rejected: ${product.rejectionReason}',
                              style: TextStyle(fontSize: 10, color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                  ),
                  DataCell(
                    Builder(
                      builder:
                          (context) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.visibility, size: 18),
                                onPressed:
                                    () => _showComingSoonDialog(
                                      context,
                                      'Product Details',
                                    ),
                                tooltip: 'View Product Details',
                              ),
                              IconButton(
                                icon: Icon(
                                  product.isActive
                                      ? Icons.block
                                      : Icons.check_circle,
                                  size: 18,
                                ),
                                onPressed:
                                    () => _showComingSoonDialog(
                                      context,
                                      product.isActive
                                          ? 'Deactivate Product'
                                          : 'Activate Product',
                                    ),
                                tooltip:
                                    product.isActive
                                        ? 'Deactivate Product'
                                        : 'Activate Product',
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_box, size: 18),
                                onPressed: () {
                                  // TODO: Show inventory adjustment dialog
                                  _showComingSoonDialog(
                                    context,
                                    'Adjust Inventory',
                                  );
                                },
                                tooltip: 'Adjust Inventory',
                              ),
                              if (product.status == 'pending') ...[
                                IconButton(
                                  icon: const Icon(
                                    Icons.check,
                                    color: Colors.green,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    // TODO: Approve product logic
                                    _showComingSoonDialog(
                                      context,
                                      'Approve Product',
                                    );
                                  },
                                  tooltip: 'Approve Product',
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    // TODO: Reject product logic
                                    _showComingSoonDialog(
                                      context,
                                      'Reject Product',
                                    );
                                  },
                                  tooltip: 'Reject Product',
                                ),
                              ],
                            ],
                          ),
                    ),
                  ),
                ],
              );
            }).toList(),
      ),
    ),
  );
}

Widget _buildBrandSection(String brand) {
  return Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: FutureBuilder<List<String>>(
      future: AdminDropdownData.getCategoriesForBrand(brand),
      builder: (context, snapshot) {
        final categories = snapshot.data ?? [];
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return ExpansionTile(
          title: Text(
            brand,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          subtitle:
              isLoading
                  ? const Text('Loading subcategories...')
                  : Text(
                    categories.isEmpty
                        ? 'No subcategories'
                        : '${categories.length} subcategories: ${categories.take(3).join(', ')}${categories.length > 3 ? '...' : ''}',
                  ),
          children:
              categories.map((cat) => ListTile(title: Text(cat))).toList(),
        );
      },
    ),
  );
}

void _showComingSoonDialog(BuildContext context, String feature) {
  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: Text('$feature Coming Soon'),
          content: Text(
            '$feature functionality will be available in a future update.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
  );
}

// Sample product class for demonstration
class _SampleProduct {
  final String name;
  final String brand;
  final String category;
  final String section;
  final double price;
  final int stock;
  final bool isActive;
  final String status;
  final DateTime? approvedAt;
  final String? rejectionReason;

  _SampleProduct(
    this.name,
    this.brand,
    this.category,
    this.section,
    this.price,
    this.stock,
    this.isActive,
    this.status, [
    this.approvedAt,
    this.rejectionReason,
  ]);
}
