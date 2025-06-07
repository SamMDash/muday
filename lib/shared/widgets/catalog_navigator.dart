import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/catalog_item.dart';
import '../providers/catalog_providers.dart';
import '../services/catalog_service.dart';

/// Unified Category List Widget
/// Works with the consolidated store category structure
class CatalogNavigator extends ConsumerWidget {
  final String? brand;
  final bool showBrandNavigation;
  final bool showSubcategories;
  final Function(CatalogItem)? onCategoryTap;
  final ScrollController? scrollController;
  
  const CatalogNavigator({
    super.key,
    this.brand,
    this.showBrandNavigation = true,
    this.showSubcategories = false,
    this.onCategoryTap,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (showBrandNavigation) {
      return _buildWithBrandNavigation(context, ref);
    } else {
      return _buildCategoriesOnly(context, ref);
    }
  }
  Widget _buildWithBrandNavigation(BuildContext context, WidgetRef ref) {
    final brandsAsyncValue = ref.watch(brandProvider);
    final selectedBrand = ref.watch(selectedBrandProvider);

    return brandsAsyncValue.when(
      data: (brands) {
        return FutureBuilder<List<CatalogItem>>(
          future: CatalogService.getCategoriesForBrand(selectedBrand),
          builder: (context, snapshot) {
            final categories = snapshot.data ?? [];
            
            return Column(
              children: [
                // Brand Navigation
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: brands.length,
                    itemBuilder: (context, index) {
                      final brand = brands[index];
                      final isSelected = brand.name == selectedBrand;
                      return Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: InkWell(
                          onTap: () => ref.read(selectedBrandProvider.notifier).selectBrand(brand.name),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.black : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? Colors.black : Colors.grey,
                              ),
                            ),
                            child: Text(
                              brand.name,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                // Categories
                Expanded(
                  child: _buildCategoryList(context, ref, categories),
                ),
              ],
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('Failed to load brands', style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => ref.invalidate(brandProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildCategoriesOnly(BuildContext context, WidgetRef ref) {
    if (brand != null) {
      return FutureBuilder<List<CatalogItem>>(
        future: CatalogService.getCategoriesForBrand(brand!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading categories'));
          }
          final categories = snapshot.data ?? [];
          return _buildCategoryList(context, ref, categories);
        },
      );
    } else {
      final selectedBrand = ref.watch(selectedBrandProvider);
      return FutureBuilder<List<CatalogItem>>(
        future: CatalogService.getCategoriesForBrand(selectedBrand),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading categories'));
          }
          final categories = snapshot.data ?? [];
          return _buildCategoryList(context, ref, categories);
        },
      );
    }
  }

  Widget _buildCategoryList(BuildContext context, WidgetRef ref, List<CatalogItem> categories) {
    if (categories.isEmpty) {
      return const Center(
        child: Text('No categories available'),
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        return _buildCategoryItem(context, ref, category);
      },
    );
  }

  Widget _buildCategoryItem(BuildContext context, WidgetRef ref, CatalogItem category) {
    final isHighlighted = category.isHighlighted;
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          if (onCategoryTap != null) {
            onCategoryTap!(category);
          } else {
            _navigateToCategoryDetail(context, category);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(            borderRadius: BorderRadius.circular(8),
            color: isHighlighted 
                ? _getHighlightColor(category.name).withValues(alpha: 0.1)
                : null,
            border: isHighlighted
                ? Border.all(
                    color: _getHighlightColor(category.name),
                    width: 2,
                  )
                : null,
          ),
          child: Row(
            children: [
              // Category Icon (if available)
              if (category.iconUrl != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: DecorationImage(
                      image: NetworkImage(category.iconUrl!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              
              // Category Name and Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isHighlighted 
                            ? _getHighlightColor(category.name)
                            : null,
                      ),
                    ),
                    
                    if (category.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        category.description!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                    
                    // Show meta items count or subcategories count
                    if (category.hasChildren) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${category.metaItems.length + category.sections.values.fold<int>(0, (sum, items) => sum + items.length)} items',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              // Arrow indicator
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToCategoryDetail(BuildContext context, CatalogItem category) {
    // You can implement navigation logic here
    // For now, just show a simple dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category.description != null) ...[
              Text(category.description!),
              const SizedBox(height: 16),
            ],
            
            if (category.metaItems.isNotEmpty) ...[
              const Text('Quick Access:', style: TextStyle(fontWeight: FontWeight.bold)),
              ...category.metaItems.map((item) => Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: Text('• $item'),
              )),
              const SizedBox(height: 16),
            ],
            
            if (category.sections.isNotEmpty) ...[
              const Text('Categories:', style: TextStyle(fontWeight: FontWeight.bold)),
              ...category.sections.entries.map((entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  ...entry.value.map((item) => Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2),
                    child: Text('• $item'),
                  )),
                ],
              )),
            ],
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

  Color _getHighlightColor(String categoryName) {
    switch (categoryName.toUpperCase()) {
      case 'SALE':
        return Colors.red;
      case 'NOVA DEALS':
        return Colors.orange;
      case 'SWIM':
        return Colors.blue;
      case 'BEAUTY':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}

/// Simple horizontal category navigation widget
class CatalogNavigationBar extends ConsumerWidget {
  final Function(CatalogItem)? onCategorySelected;
  
  const CatalogNavigationBar({
    super.key,
    this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedBrand = ref.watch(selectedBrandProvider);
    
    return FutureBuilder<List<CatalogItem>>(
      future: CatalogService.getCategoriesForBrand(selectedBrand),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 40, child: Center(child: CircularProgressIndicator()));
        }
        
        if (snapshot.hasError) {
          return const SizedBox(height: 40, child: Center(child: Text('Error loading categories')));
        }
        
        final categories = snapshot.data ?? [];
        
        return SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final selectedCategory = ref.watch(selectedCategoryProvider);
              final isSelected = category.name == selectedCategory;
              
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: InkWell(
                  onTap: () {
                    ref.read(selectedCategoryProvider.notifier).selectCategory(category.name);
                    onCategorySelected?.call(category);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? Colors.black : Colors.grey[300]!,
                      ),
                    ),                    child: Text(
                      category.name,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
