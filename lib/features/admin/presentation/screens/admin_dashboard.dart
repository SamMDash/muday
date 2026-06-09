import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/admin_dropdown_data.dart';
import 'professional_analytics_dashboard.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_management_service.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/debug/widgets/s3_image_debug_widget.dart';

final ValueNotifier<int> _productsRefreshTick = ValueNotifier<int>(0);

void _triggerProductsRefresh() {
  _productsRefreshTick.value++;
}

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
              NavigationRailDestination(
                icon: Icon(Icons.bug_report),
                label: Text('S3 Debug'),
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
      case 4:
        return const S3ImageDebugWidget();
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
                'Add Seller',
                'Register a new seller account',
                Icons.store,
                Colors.teal,
                () {
                  context.pushNamed('sellerRegistration');
                },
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
                onPressed: _triggerProductsRefresh,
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
          Card(
            elevation: 2,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProfessionalAnalyticsDashboard(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.analytics_outlined,
                      color: Colors.orange,
                      size: 40,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Text(
                        'View Complete Analytics',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Access detailed business analytics, sales trends, user insights, and inventory reports',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.grey,
                  ),
                ],
                ),
              ),
            ),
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
  return ValueListenableBuilder<int>(
    valueListenable: _productsRefreshTick,
    builder: (context, tick, _) {
      return FutureBuilder<List<_SampleProduct>>(
        future: _fetchDashboardProducts(tick),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Failed to load products: ${snapshot.error}'),
              ),
            );
          }

          final products = snapshot.data ?? const <_SampleProduct>[];
          if (products.isEmpty) {
            return const Center(child: Text('No products found'));
          }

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
                    products.map((product) {
                      return DataRow(
                        cells: [
                          DataCell(Text(product.name)),
                          DataCell(Text(product.brand)),
                          DataCell(
                            Text('${product.category} > ${product.section}'),
                          ),
                          DataCell(
                            Text('\$${product.price.toStringAsFixed(2)}'),
                          ),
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
                                  label: Text(
                                    product.isActive ? 'Active' : 'Inactive',
                                  ),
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
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          DataCell(
                            Builder(
                              builder: (context) {
                                final List<Widget> mainActions = [];
                                if (product.status == 'pending') {
                                  mainActions.add(
                                    IconButton(
                                      icon: const Icon(
                                        Icons.check,
                                        color: Colors.green,
                                        size: 22,
                                      ),
                                      onPressed: () {
                                        _showProductApprovalDialog(
                                          context,
                                          product,
                                        );
                                      },
                                      tooltip: 'Approve Product',
                                    ),
                                  );
                                  mainActions.add(
                                    IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.red,
                                        size: 22,
                                      ),
                                      onPressed: () {
                                        _showProductRejectionDialog(
                                          context,
                                          product,
                                        );
                                      },
                                      tooltip: 'Reject Product',
                                    ),
                                  );
                                }
                                // Overflow menu for secondary actions
                                final List<PopupMenuEntry<int>> menuItems = [
                                  PopupMenuItem(
                                    value: 0,
                                    child: Row(
                                      children: const [
                                        Icon(Icons.visibility, size: 18),
                                        SizedBox(width: 8),
                                        Text('View Details'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 1,
                                    child: Row(
                                      children: [
                                        Icon(
                                          product.isActive
                                              ? Icons.block
                                              : Icons.check_circle,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          product.isActive
                                              ? 'Deactivate'
                                              : 'Activate',
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 2,
                                    child: Row(
                                      children: const [
                                        Icon(Icons.add_box, size: 18),
                                        SizedBox(width: 8),
                                        Text('Adjust Inventory'),
                                      ],
                                    ),
                                  ),
                                ];
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ...mainActions,
                                    PopupMenuButton<int>(
                                      icon: const Icon(Icons.more_vert),
                                      tooltip: 'More Actions',
                                      onSelected: (value) {
                                        if (value == 0) {
                                          _showComingSoonDialog(
                                            context,
                                            'Product Details',
                                          );
                                        } else if (value == 1) {
                                          _showComingSoonDialog(
                                            context,
                                            product.isActive
                                                ? 'Deactivate Product'
                                                : 'Activate Product',
                                          );
                                        } else if (value == 2) {
                                          _showInventoryAdjustmentDialog(
                                            context,
                                            product,
                                          );
                                        }
                                      },
                                      itemBuilder: (context) => menuItems,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    }).toList(),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<List<_SampleProduct>> _fetchDashboardProducts([int _ = 0]) async {
  final productService = ProductService();
  final result = await productService.fetchProducts(
    limit: 100,
    useCache: false,
  );
  final rawProducts = (result['products'] as List<dynamic>? ?? []);

  return rawProducts
      .map((item) {
        if (item is Product) {
          return item;
        } else if (item is Map) {
          return Product.fromJson(Map<String, dynamic>.from(item));
        } else {
          throw Exception('Unexpected product type: ${item.runtimeType}');
        }
      })
      .map(_SampleProduct.fromProduct)
      .toList();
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

/// Shows inventory adjustment dialog for a product
void _showInventoryAdjustmentDialog(
  BuildContext context,
  _SampleProduct product,
) {
  final adjustmentController = TextEditingController();
  final reasonController = TextEditingController();
  String adjustmentType = 'add'; // 'add' or 'remove'
  final formKey = GlobalKey<FormState>();

  showDialog(
    context: context,
    builder:
        (context) => StatefulBuilder(
          builder:
              (context, setState) => AlertDialog(
                title: Text('Adjust Inventory - ${product.name}'),
                content: SizedBox(
                  width: 400,
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Current Stock Info
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Current Stock:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Row(
                                children: [
                                  Text(
                                    '${product.stock} units',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (product.stock <= 5) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.warning,
                                      color: Colors.orange,
                                      size: 18,
                                    ),
                                    const Text(
                                      'Low Stock',
                                      style: TextStyle(
                                        color: Colors.orange,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Adjustment Type
                        const Text(
                          'Adjustment Type',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    adjustmentType = 'add';
                                  });
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color:
                                          adjustmentType == 'add'
                                              ? Colors.green
                                              : Colors.grey.shade300,
                                      width: adjustmentType == 'add' ? 2 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    color:
                                        adjustmentType == 'add'
                                            ? Colors.green.shade50
                                            : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        adjustmentType == 'add'
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color:
                                            adjustmentType == 'add'
                                                ? Colors.green
                                                : Colors.grey,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text('Add Stock'),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    adjustmentType = 'remove';
                                  });
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color:
                                          adjustmentType == 'remove'
                                              ? Colors.red
                                              : Colors.grey.shade300,
                                      width: adjustmentType == 'remove' ? 2 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    color:
                                        adjustmentType == 'remove'
                                            ? Colors.red.shade50
                                            : null,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        adjustmentType == 'remove'
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color:
                                            adjustmentType == 'remove'
                                                ? Colors.red
                                                : Colors.grey,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text('Remove Stock'),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Quantity Input
                        TextFormField(
                          controller: adjustmentController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                'Quantity to ${adjustmentType == 'add' ? 'Add' : 'Remove'}',
                            border: const OutlineInputBorder(),
                            prefixIcon: Icon(
                              adjustmentType == 'add'
                                  ? Icons.add
                                  : Icons.remove,
                              color:
                                  adjustmentType == 'add'
                                      ? Colors.green
                                      : Colors.red,
                            ),
                            helperText:
                                adjustmentType == 'add'
                                    ? 'Enter positive number to add stock'
                                    : 'Enter number to remove from stock',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter a quantity';
                            }
                            final quantity = int.tryParse(value);
                            if (quantity == null || quantity <= 0) {
                              return 'Please enter a valid positive number';
                            }
                            if (adjustmentType == 'remove' &&
                                quantity > product.stock) {
                              return 'Cannot remove more than current stock (${product.stock})';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Reason Input
                        TextFormField(
                          controller: reasonController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Reason for Adjustment',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.note_add),
                            helperText: 'Explain why this adjustment is needed',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please provide a reason for the adjustment';
                            }
                            if (value.trim().length < 10) {
                              return 'Please provide a more detailed reason (min 10 characters)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Preview of New Stock
                        if (adjustmentController.text.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  adjustmentType == 'add'
                                      ? Colors.green.shade50
                                      : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    adjustmentType == 'add'
                                        ? Colors.green.shade200
                                        : Colors.red.shade200,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'New Stock Level:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${_calculateNewStock(product.stock, adjustmentController.text, adjustmentType)} units',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        adjustmentType == 'add'
                                            ? Colors.green.shade700
                                            : Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        _processInventoryAdjustment(
                          context,
                          product,
                          adjustmentController.text,
                          adjustmentType,
                          reasonController.text,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          adjustmentType == 'add' ? Colors.green : Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      adjustmentType == 'add' ? 'Add Stock' : 'Remove Stock',
                    ),
                  ),
                ],
              ),
        ),
  );
}

/// Calculate new stock level for preview
int _calculateNewStock(int currentStock, String adjustmentText, String type) {
  final adjustment = int.tryParse(adjustmentText) ?? 0;
  if (type == 'add') {
    return currentStock + adjustment;
  } else {
    return (currentStock - adjustment).clamp(0, double.infinity).toInt();
  }
}

/// Process the inventory adjustment
void _processInventoryAdjustment(
  BuildContext context,
  _SampleProduct product,
  String quantityText,
  String adjustmentType,
  String reason,
) async {
  final productService = ProductManagementService();
  final quantity = int.tryParse(quantityText) ?? 0;
  final newStock = _calculateNewStock(
    product.stock,
    quantityText,
    adjustmentType,
  );

  // Update inventory via API call
  try {
    await productService.updateProduct(product.id, {
      'countInStock': newStock,
      'adjustmentReason': reason,
      'adjustmentType': adjustmentType,
      'adjustmentQuantity': adjustmentType == 'add' ? quantity : -quantity,
    });
  } catch (e) {
    // Show error message if API call fails
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update inventory: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return;
  }

  if (context.mounted) {
    Navigator.of(context).pop();
    _triggerProductsRefresh();
  }

  // Show success message
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Inventory Updated Successfully',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${product.name}: ${product.stock} → $newStock units',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'View Details',
          textColor: Colors.white,
          onPressed: () {
            _showAdjustmentDetails(
              context,
              product,
              quantity,
              adjustmentType,
              reason,
              newStock,
            );
          },
        ),
      ),
    );
  }

  // Note: In a real implementation, you would refresh the products data from the API
  // For this demo with local sample data, we'll show a success message
  // The actual inventory update was already performed via the API call above
}

/// Show detailed information about the adjustment
void _showAdjustmentDetails(
  BuildContext context,
  _SampleProduct product,
  int quantity,
  String adjustmentType,
  String reason,
  int newStock,
) {
  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: const Text('Inventory Adjustment Details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Product:', product.name),
              _buildDetailRow('Brand:', product.brand),
              _buildDetailRow(
                'Category:',
                '${product.category} > ${product.section}',
              ),
              const Divider(),
              _buildDetailRow(
                'Adjustment Type:',
                adjustmentType == 'add' ? 'Stock Addition' : 'Stock Removal',
              ),
              _buildDetailRow('Quantity:', '$quantity units'),
              _buildDetailRow('Previous Stock:', '${product.stock} units'),
              _buildDetailRow(
                'New Stock:',
                '$newStock units',
                color: newStock > product.stock ? Colors.green : Colors.red,
              ),
              const Divider(),
              _buildDetailRow('Reason:', reason, isMultiline: true),
              _buildDetailRow(
                'Timestamp:',
                DateTime.now().toString().substring(0, 19),
              ),
            ],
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

/// Helper to build detail rows
Widget _buildDetailRow(
  String label,
  String value, {
  Color? color,
  bool isMultiline = false,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment:
          isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: color != null ? FontWeight.bold : null,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Shows product approval confirmation dialog
void _showProductApprovalDialog(BuildContext context, _SampleProduct product) {
  final notesController = TextEditingController();

  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 28),
              const SizedBox(width: 8),
              const Text('Approve Product'),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are about to approve the following product:',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),

                // Product Details Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildDetailRow('Brand:', product.brand),
                      _buildDetailRow(
                        'Category:',
                        '${product.category} > ${product.section}',
                      ),
                      _buildDetailRow(
                        'Price:',
                        '\$${product.price.toStringAsFixed(2)}',
                      ),
                      _buildDetailRow('Stock:', '${product.stock} units'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Optional approval notes
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Approval Notes (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.note_add),
                    helperText: 'Add any comments about this approval',
                  ),
                ),
                const SizedBox(height: 16),

                // Approval effects
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info, color: Colors.blue, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'After approval:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text('• Product will be visible to customers'),
                      const Text('• Product will appear in search results'),
                      const Text('• Product can be purchased by users'),
                      const Text('• Seller will be notified of approval'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                _processProductApproval(context, product, notesController.text);
              },
              icon: const Icon(Icons.check),
              label: const Text('Approve Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
  );
}

/// Shows product rejection dialog with reason input
void _showProductRejectionDialog(BuildContext context, _SampleProduct product) {
  final reasonController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String selectedReason = 'other';

  final commonReasons = [
    'Inappropriate content',
    'Poor quality images',
    'Incomplete product information',
    'Duplicate product',
    'Prohibited item',
    'Incorrect category',
    'Price concerns',
    'Other',
  ];

  showDialog(
    context: context,
    builder:
        (context) => StatefulBuilder(
          builder:
              (context, setState) => AlertDialog(
                title: Row(
                  children: [
                    const Icon(Icons.cancel, color: Colors.red, size: 28),
                    const SizedBox(width: 8),
                    const Text('Reject Product'),
                  ],
                ),
                content: SizedBox(
                  width: 450,
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'You are about to reject the following product:',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 16),

                        // Product Details Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildDetailRow('Brand:', product.brand),
                              _buildDetailRow(
                                'Category:',
                                '${product.category} > ${product.section}',
                              ),
                              _buildDetailRow(
                                'Price:',
                                '\$${product.price.toStringAsFixed(2)}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Rejection reason dropdown
                        DropdownButtonFormField<String>(
                          initialValue: selectedReason,
                          decoration: const InputDecoration(
                            labelText: 'Rejection Reason',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.report_problem),
                          ),
                          items:
                              commonReasons.map((reason) {
                                return DropdownMenuItem(
                                  value: reason.toLowerCase().replaceAll(
                                    ' ',
                                    '_',
                                  ),
                                  child: Text(reason),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedReason = value!;
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please select a rejection reason';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Detailed reason text field
                        TextFormField(
                          controller: reasonController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Detailed Explanation',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.description),
                            helperText:
                                'Provide specific details about why this product is being rejected',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please provide a detailed explanation';
                            }
                            if (value.trim().length < 20) {
                              return 'Please provide a more detailed explanation (min 20 characters)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Rejection effects warning
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.warning,
                                    color: Colors.orange,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'After rejection:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                '• Product will not be visible to customers',
                              ),
                              const Text(
                                '• Seller will be notified with rejection reason',
                              ),
                              const Text(
                                '• Seller can resubmit after addressing issues',
                              ),
                              const Text(
                                '• Product status will change to "Rejected"',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        _processProductRejection(
                          context,
                          product,
                          selectedReason,
                          reasonController.text,
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel),
                    label: const Text('Reject Product'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
        ),
  );
}

/// Process product approval
void _processProductApproval(
  BuildContext context,
  _SampleProduct product,
  String notes,
) async {
  final productService = ProductManagementService();

  // Update product status via API call
  try {
    await productService.updateProductStatus(product.id, 'approved');
    // Also update any additional notes
    if (notes.isNotEmpty) {
      await productService.updateProduct(product.id, {
        'approvalNotes': notes,
        'approvedAt': DateTime.now().toIso8601String(),
      });
    }
  } catch (e) {
    // Show error message if API call fails
    if (context.mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to approve product: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return;
  }

  if (context.mounted) {
    Navigator.of(context).pop();
    _triggerProductsRefresh();
  }

  // Show success message
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Product Approved Successfully',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${product.name} is now visible to customers',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          textColor: Colors.white,
          onPressed: () async {
            // Implement undo functionality - revert approval status
            try {
              final productService = ProductManagementService();
              await productService.updateProductStatus(product.id, 'pending');
              _triggerProductsRefresh();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Product approval has been undone'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to undo approval: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
        ),
      ),
    );
  }

  // Note: In a real implementation, you would refresh the products data from the API
  // For this demo with local sample data, the actual status update was performed via API call above
}

/// Process product rejection
void _processProductRejection(
  BuildContext context,
  _SampleProduct product,
  String reasonCategory,
  String detailedReason,
) async {
  final productService = ProductManagementService();

  // Update product status via API call
  try {
    final rejectionReason =
        detailedReason.isNotEmpty
            ? '$reasonCategory: $detailedReason'
            : reasonCategory;

    await productService.updateProductStatus(
      product.id,
      'rejected',
      rejectionReason,
    );

    // Also update additional rejection details
    await productService.updateProduct(product.id, {
      'rejectionCategory': reasonCategory,
      'rejectionDetails': detailedReason,
      'rejectedAt': DateTime.now().toIso8601String(),
    });
  } catch (e) {
    // Show error message if API call fails
    if (context.mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reject product: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return;
  }

  if (context.mounted) {
    Navigator.of(context).pop();
    _triggerProductsRefresh();
  }

  // Show success message
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Product Rejected',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Seller will be notified about ${product.name}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'View Details',
          textColor: Colors.white,
          onPressed: () {
            _showRejectionDetails(
              context,
              product,
              reasonCategory,
              detailedReason,
            );
          },
        ),
      ),
    );
  }

  // Note: In a real implementation, you would refresh the products data from the API
  // For this demo with local sample data, the actual status update was performed via API call above
}

/// Show rejection details dialog
void _showRejectionDetails(
  BuildContext context,
  _SampleProduct product,
  String reasonCategory,
  String detailedReason,
) {
  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: const Text('Product Rejection Details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Product:', product.name),
              _buildDetailRow('Brand:', product.brand),
              _buildDetailRow(
                'Category:',
                '${product.category} > ${product.section}',
              ),
              const Divider(),
              _buildDetailRow(
                'Rejection Reason:',
                reasonCategory.replaceAll('_', ' ').toUpperCase(),
              ),
              _buildDetailRow(
                'Detailed Explanation:',
                detailedReason,
                isMultiline: true,
              ),
              _buildDetailRow(
                'Rejected At:',
                DateTime.now().toString().substring(0, 19),
              ),
              const Divider(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'The seller has been automatically notified and can resubmit the product after addressing the mentioned issues.',
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ),
            ],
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
  final String id;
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
    this.id,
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

  factory _SampleProduct.fromProduct(Product product) {
    final normalizedStatus = product.status.toLowerCase();
    final isActive = normalizedStatus != 'inactive';

    return _SampleProduct(
      product.id,
      product.name,
      product.brand,
      product.category,
      product.section,
      product.price,
      product.countInStock,
      isActive,
      normalizedStatus,
      product.updatedAt,
      product.rejectionReason,
    );
  }
}
