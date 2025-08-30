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
        return _buildAnalyticsTab();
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
                () => _showComingSoonDialog('Analytics'),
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
                onPressed: () =>
                    setState(() => _selectedIndex = 1), // Refresh products list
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
                        errorText: snapshot.hasError
                            ? 'Failed to load brands'
                            : null,
                      ),
                      items: ['All', ...brands].map<DropdownMenuItem<String>>((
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
                    children: brands.map((brand) {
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

  Widget _buildAnalyticsTab() {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics & Reports',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 24),
          Center(
            child: Text(
              'Analytics dashboard would be implemented here\nwith charts and sales data visualization',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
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
      ),
      _SampleProduct(
        'Graphic Tee',
        'MEN',
        'T-Shirts & Tanks',
        'Graphic Tees',
        19.99,
        25,
        true,
      ),
      _SampleProduct(
        'Lipstick Set',
        'BEAUTY',
        'Makeup',
        'Lips',
        29.99,
        8,
        false,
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
          rows: sampleProducts.map((product) {
            return DataRow(
              cells: [
                DataCell(Text(product.name)),
                DataCell(Text(product.brand)),
                DataCell(Text('${product.category} > ${product.section}')),
                DataCell(Text('\$${product.price.toStringAsFixed(2)}')),
                DataCell(Text(product.stock.toString())),
                DataCell(
                  Chip(
                    label: Text(product.isActive ? 'Active' : 'Inactive'),
                    backgroundColor: product.isActive
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility, size: 18),
                        onPressed: () =>
                            _showComingSoonDialog('Product Details'),
                        tooltip: 'View Product Details',
                      ),
                      IconButton(
                        icon: Icon(
                          product.isActive ? Icons.block : Icons.check_circle,
                          size: 18,
                        ),
                        onPressed: () => _showComingSoonDialog(
                          product.isActive
                              ? 'Deactivate Product'
                              : 'Activate Product',
                        ),
                        tooltip: product.isActive
                            ? 'Deactivate Product'
                            : 'Activate Product',
                      ),
                    ],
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
            subtitle: isLoading
                ? const Text("Loading categories...")
                : Text('${categories.length} categories'),
            children: isLoading
                ? [const ListTile(title: Text('Loading...'))]
                : categories.map((category) {
                    return FutureBuilder<List<String>>(
                      future: AdminDropdownData.getSubcategoriesForBrand(
                        brand,
                        category,
                      ),
                      builder: (context, subSnapshot) {
                        final subcategories = subSnapshot.data ?? [];
                        final isSubLoading =
                            subSnapshot.connectionState ==
                            ConnectionState.waiting;

                        return ListTile(
                          title: Text(category),
                          subtitle: isSubLoading
                              ? const Text("Loading subcategories...")
                              : Text(
                                  subcategories.isEmpty
                                      ? 'No subcategories'
                                      : '${subcategories.length} subcategories: ${subcategories.take(3).join(', ')}${subcategories.length > 3 ? '...' : ''}',
                                ),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              // Edit category
                            },
                          ),
                        );
                      },
                    );
                  }).toList(),
          );
        },
      ),
    );
  }

  void _showComingSoonDialog(String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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

  _SampleProduct(
    this.name,
    this.brand,
    this.category,
    this.section,
    this.price,
    this.stock,
    this.isActive,
  );
}
