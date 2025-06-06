import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../admin/models/admin_dropdown_data.dart';
import '../../../admin/models/fashion_nova_categories.dart';
import '../../domain/models/category_tree_model.dart';
import '../providers/enhanced_category_provider.dart';
import 'product_grid_screen.dart';

class CategoryDetailScreen extends ConsumerStatefulWidget {
  final String brand;
  final String category;

  const CategoryDetailScreen({
    super.key,
    required this.brand,
    required this.category,
  });

  @override
  ConsumerState<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends ConsumerState<CategoryDetailScreen> {  @override
  Widget build(BuildContext context) {
    // Watch the dynamic categories to get structure for this specific category
    final categoriesAsync = ref.watch(dynamicCategoriesProvider(widget.brand));
    
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: categoriesAsync.when(        data: (categories) {
          // Find the specific category structure
          final categoryData = categories.firstWhere(
            (cat) => cat.name.toLowerCase() == widget.category.toLowerCase(),
            orElse: () => CategoryTreeModel(
              id: '',
              name: widget.category,
            ),
          );
          
          // Check if it has structured data (subcategories or metaItems) 
          if (categoryData.subcategories.isNotEmpty || categoryData.metaItems.isNotEmpty) {
            return _buildDynamicStructuredList(categoryData);
          } else {
            return _buildFallbackList();
          }
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) {
          // Fallback to static data on error
          return _buildFallbackList();
        },
      ),
    );
  }





  Widget _buildDynamicStructuredList(CategoryTreeModel categoryData) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // Meta items first (Shop All, New In, etc.)
        ...categoryData.metaItems.map((item) => _buildListItem(item)),
        
        // Then subcategories
        ...categoryData.subcategories.map((subcategory) => _buildListItem(subcategory.name)),
      ],
    );
  }
  Widget _buildFallbackList() {
    // Check if this category has Fashion Nova structured subcategories
    final categoryStructure = FashionNovaCategories.getCategoryStructure(widget.category, widget.brand);
    
    if (categoryStructure != null) {
      return _buildFashionNovaStructuredList(categoryStructure);
    } else {
      return _buildSimpleSubcategoriesList();
    }
  }

  void _navigateToProductGrid({String? subcategory, Map<String, dynamic>? filter}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductGridScreen(
          brand: widget.brand,
          category: widget.category,
          subcategory: subcategory,
          initialFilters: filter ?? {},
        ),
      ),
    );
  }


  Widget _buildFashionNovaStructuredList(CategoryStructure categoryStructure) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // Meta items first (Shop All, New In, etc.)
        ...categoryStructure.metaItems.map((item) => _buildListItem(item)),
        
        // Then sections with headers
        ...categoryStructure.sections.entries.map((entry) => 
          _buildSectionWithItems(entry.key, entry.value)
        ).expand((widget) => widget),
      ],
    );
  }

  Widget _buildSimpleSubcategoriesList() {
    final subcategories = AdminDropdownData.getSubcategoriesForCategory(widget.category);
    
    if (subcategories.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No subcategories available',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: subcategories.map((subcategory) => _buildListItem(subcategory)).toList(),
    );
  }

  List<Widget> _buildSectionWithItems(String sectionTitle, List<String> items) {
    return [
      // Section header
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: const EdgeInsets.only(top: 16),
        color: Colors.grey.shade100,
        child: Text(
          sectionTitle.toUpperCase(),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
      // Section items
      ...items.map((item) => _buildListItem(item)),
    ];
  }

  Widget _buildListItem(String title) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 1),
      child: InkWell(
        onTap: () => _navigateToProductGrid(subcategory: title),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey, width: 0.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
