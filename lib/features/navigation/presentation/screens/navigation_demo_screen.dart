import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/widgets/unified_navigation_widget.dart';

/// Demo screen showcasing the new unified navigation widget
/// This demonstrates the hierarchical navigation structure matching the backend API
class NavigationDemoScreen extends ConsumerStatefulWidget {
  const NavigationDemoScreen({super.key});

  @override
  ConsumerState<NavigationDemoScreen> createState() => _NavigationDemoScreenState();
}

class _NavigationDemoScreenState extends ConsumerState<NavigationDemoScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedInfo = 'Tap on a category to see navigation details';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Navigation Demo'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.black,
          tabs: const [
            Tab(text: 'Vertical'),
            Tab(text: 'Horizontal'),
            Tab(text: 'With Brands'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Navigation Demo Area
          Expanded(
            flex: 3,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Vertical Navigation (without brand selection)
                _buildVerticalDemo(),
                
                // Horizontal Navigation
                _buildHorizontalDemo(),
                
                // With Brand Selection
                _buildBrandNavigationDemo(),
              ],
            ),
          ),
          
          // Info Panel
          Container(
            height: 120,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Navigation Info',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      _selectedInfo,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDemo() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: UnifiedNavigationWidget(
        showBrandNavigation: false,
        isHorizontal: false,
        onSecondaryCategoryTap: (category) {
          setState(() {
            _selectedInfo = 'Selected Secondary Category: ${category.name}\n'
                'Sections: ${category.sections.length}\n'
                'Meta Items: ${category.metaItems.join(', ')}\n'
                'Total Tertiary Categories: ${category.getAllTertiaryCategories().length}';
          });
        },
        onTertiaryCategoryTap: (category) {
          setState(() {
            _selectedInfo = 'Selected Tertiary Category: ${category.name}\n'
                'Slug: ${category.slug}\n'
                'Display Name: ${category.displayName}';
          });
        },
      ),
    );
  }

  Widget _buildHorizontalDemo() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Horizontal Category Navigation',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          UnifiedNavigationWidget(
            showBrandNavigation: false,
            isHorizontal: true,
            onSecondaryCategoryTap: (category) {
              setState(() {
                _selectedInfo = 'Selected from Horizontal View:\n'
                    'Category: ${category.name}\n'
                    'Display Name: ${category.displayName}\n'
                    'Slug: ${category.slug}';
              });
            },
            onTertiaryCategoryTap: (category) {
              setState(() {
                _selectedInfo = 'Selected Tertiary Category: ${category.name}\n'
                    'From horizontal navigation';
              });
            },
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildBrandNavigationDemo() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: UnifiedNavigationWidget(
        showBrandNavigation: true,
        isHorizontal: false,
        onBrandSelected: (brandCategory) {
          setState(() {
            _selectedInfo = 'Selected Brand: $brandCategory\n'
                'This will show categories for the selected brand.';
          });
        },
        onSecondaryCategoryTap: (category) {
          setState(() {
            _selectedInfo = 'Brand Navigation - Selected Category: ${category.name}\n'
                'Sections: ${category.sections.length}\n'
                'Total Subcategories: ${category.getAllTertiaryCategories().length}';
          });
        },
        onTertiaryCategoryTap: (category) {
          setState(() {
            _selectedInfo = 'Brand Navigation - Selected Subcategory: ${category.name}\n'
                'This would typically navigate to a product listing page.';
          });
        },
      ),
    );
  }
}

/// FloatingActionButton to demonstrate navigation integration
class NavigationDemoFAB extends StatelessWidget {
  const NavigationDemoFAB({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const NavigationDemoScreen(),
          ),
        );
      },
      label: const Text('Navigation Demo'),
      icon: const Icon(Icons.navigation),
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    );
  }
}
