import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/admin_dropdown_data.dart';
import 'professional_analytics_dashboard.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_management_service.dart';
import 'package:zemen/features/products/services/product_service.dart';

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
  String _productSearchQuery = '';
  String _selectedProductBrand = 'All';
  String _selectedProductStatus = 'all';
  Future<List<_SampleProduct>>? _productsFuture;
  int _lastProductsRefreshVersion = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 760;
        final destinations = const [
          (icon: Icons.dashboard_outlined, selected: Icons.dashboard_rounded, label: 'Overview'),
          (icon: Icons.inventory_2_outlined, selected: Icons.inventory_2_rounded, label: 'Products'),
          (icon: Icons.category_outlined, selected: Icons.category_rounded, label: 'Categories'),
          (icon: Icons.insights_outlined, selected: Icons.insights_rounded, label: 'Analytics'),
        ];

        return Scaffold(
          backgroundColor: colors.surface,
          appBar: AppBar(
            backgroundColor: colors.surface,
            foregroundColor: colors.onSurface,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: isCompact ? 18 : 24,
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'MUDAY Admin',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Marketplace control centre',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: Row(
            children: [
              if (!isCompact) ...[
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: colors.surface,
                  indicatorColor: colors.primary.withValues(alpha: 0.13),
                  selectedIconTheme: IconThemeData(color: colors.primary),
                  unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
                  selectedLabelTextStyle: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  destinations: [
                    for (final item in destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: Text(item.label),
                      ),
                  ],
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colors.outlineVariant,
                ),
              ],
              Expanded(
                child: ColoredBox(
                  color: colors.surface,
                  child: _buildContent(),
                ),
              ),
            ],
          ),
          bottomNavigationBar: isCompact
              ? NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  backgroundColor: colors.surface,
                  indicatorColor: colors.primary.withValues(alpha: 0.13),
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    for (final item in destinations)
                      NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selected),
                        label: item.label,
                      ),
                  ],
                )
              : null,
        );
      },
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
    return SingleChildScrollView(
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

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.insights_outlined, color: Theme.of(context).colorScheme.primary, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Manage the catalogue, organise categories and review platform activity. Live totals are available in Analytics & Reports.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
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
                  context.pushNamed(
                    'sellerRegistration',
                    queryParameters: {'adminCreated': 'true'},
                  );
                },
              ),
              _buildActionCard(
                'Analytics',
                'View product and sales analytics',
                Icons.analytics,
                Colors.purple,
                () => setState(() => _selectedIndex = 3),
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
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
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Column(
            children: [
              TextField(
                onChanged: (value) => setState(() => _productSearchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search products...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FutureBuilder<List<String>>(
                      future: AdminDropdownData.getBrands(),
                      builder: (context, snapshot) {
                        final brands = snapshot.hasData ? snapshot.data! : [];
                        return DropdownButtonFormField<String>(
                          key: ValueKey('product-brand-$_selectedProductBrand'),
                          initialValue: _selectedProductBrand,
                          decoration: InputDecoration(
                            labelText: 'Brand',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            errorText: snapshot.hasError
                                ? 'Failed to load brands'
                                : null,
                          ),
                          items: ['All', ...brands].map((brand) {
                            return DropdownMenuItem<String>(
                              value: brand,
                              child: Text(brand, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (value) => setState(() => _selectedProductBrand = value ?? 'All'),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('product-status-$_selectedProductStatus'),
                      initialValue: _selectedProductStatus,
                      decoration: InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All')),
                        DropdownMenuItem(value: 'active', child: Text('Active')),
                        DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                        DropdownMenuItem(value: 'low_stock', child: Text('Low Stock')),
                      ],
                      onChanged: (value) => setState(() => _selectedProductStatus = value ?? 'all'),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Products Table/Grid
          Expanded(
            child: _buildProductsTable(
              onChanged: () {
                if (mounted) {
                  _triggerProductsRefresh();
                  setState(() {});
                }
              },
              searchQuery: _productSearchQuery,
              brandFilter: _selectedProductBrand,
              statusFilter: _selectedProductStatus,
            ),
          ),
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
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

        ],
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
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _buildProductsTable({
  required VoidCallback onChanged,
  required String searchQuery,
  required String brandFilter,
  required String statusFilter,
}) {
  return ValueListenableBuilder<int>(
    valueListenable: _productsRefreshTick,
    builder: (context, tick, _) {
      if (_productsFuture == null || _lastProductsRefreshVersion != tick) {
        _lastProductsRefreshVersion = tick;
        _productsFuture = _fetchDashboardProducts(tick);
      }
      return FutureBuilder<List<_SampleProduct>>(
        future: _productsFuture,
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
          final query = searchQuery.trim().toLowerCase();
          final filteredProducts = products.where((product) {
            final searchable = [
              product.name,
              product.brand,
              product.category,
              product.section,
            ].join(' ').toLowerCase();
            final matchesSearch = query.isEmpty || searchable.contains(query);
            final matchesBrand = brandFilter == 'All' ||
                product.brand.toLowerCase() == brandFilter.toLowerCase();
            final matchesStatus = switch (statusFilter) {
              'active' => product.isActive,
              'inactive' => !product.isActive,
              'low_stock' => product.stock <= 5,
              _ => true,
            };
            return matchesSearch && matchesBrand && matchesStatus;
          }).toList(growable: false);
          if (filteredProducts.isEmpty) {
            return Center(
              child: Text(
                products.isEmpty ? 'No products found' : 'No products match these filters',
              ),
            );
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
                    filteredProducts.map((product) {
                      return DataRow(
                        cells: [
                          DataCell(Text(product.name)),
                          DataCell(Text(product.brand)),
                          DataCell(
                            Text('${product.category} > ${product.section}'),
                          ),
                          DataCell(
                            Text('${product.currency} ${product.price.toStringAsFixed(2)}'),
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
                                          context.push('/product/${product.id}');
                                        } else if (value == 1) {
                                          product.isActive = !product.isActive;
                                          onChanged();
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                product.isActive
                                                    ? 'Product activated'
                                                    : 'Product deactivated',
                                              ),
                                            ),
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
                            color: Theme.of(context).colorScheme.surfaceContainerLow,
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
                                              : Theme.of(context).colorScheme.outlineVariant,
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
                                                 : Theme.of(context).colorScheme.onSurfaceVariant,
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
                                              : Theme.of(context).colorScheme.outlineVariant,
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
                                                : Theme.of(context).colorScheme.onSurfaceVariant,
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
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                        '${product.currency} ${product.price.toStringAsFixed(2)}',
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
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                                '${product.currency} ${product.price.toStringAsFixed(2)}',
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
}

// Sample product class for demonstration
class _SampleProduct {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String section;
  final double price;
  final String currency;
  final int stock;
  bool isActive;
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
    this.currency,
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
      product.currency,
      product.countInStock,
      isActive,
      normalizedStatus,
      product.updatedAt,
      product.rejectionReason,
    );
  }
}
