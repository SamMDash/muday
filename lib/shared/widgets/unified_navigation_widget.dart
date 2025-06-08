import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/navigation_models.dart';
import '../providers/new_navigation_provider.dart';

/// Unified Navigation Widget using the new hierarchical navigation structure
/// This widget replaces the old catalog navigator and provides a consistent
/// navigation experience matching the backend API structure
class UnifiedNavigationWidget extends ConsumerWidget {
  final bool showBrandNavigation;
  final Function(String)? onBrandSelected;
  final Function(SecondaryCategory)? onSecondaryCategoryTap;
  final Function(TertiaryCategory)? onTertiaryCategoryTap;
  final ScrollController? scrollController;
  final bool isHorizontal;
  
  const UnifiedNavigationWidget({
    super.key,
    this.showBrandNavigation = true,
    this.onBrandSelected,
    this.onSecondaryCategoryTap,
    this.onTertiaryCategoryTap,
    this.scrollController,
    this.isHorizontal = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(navigationProvider);
    
    return navigationState.when(
      data: (navigationData) => _buildNavigationContent(context, ref, navigationData),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => _buildErrorWidget(context, ref, error),
    );
  }

  Widget _buildNavigationContent(BuildContext context, WidgetRef ref, NavigationData navigationData) {
    if (showBrandNavigation) {
      return _buildWithBrandNavigation(context, ref, navigationData);
    } else {
      return _buildCategoriesOnly(context, ref, navigationData);
    }
  }

  Widget _buildWithBrandNavigation(BuildContext context, WidgetRef ref, NavigationData navigationData) {
    final selectedBrand = ref.watch(selectedBrandProvider);
    final selectedBrandData = navigationData.getBrandNavigation(selectedBrand);
    
    if (selectedBrandData == null && navigationData.brands.isNotEmpty) {
      // Set first brand as default if no brand selected or invalid brand
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(selectedBrandProvider.notifier).selectBrand(navigationData.brands.keys.first);
      });
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Brand Navigation Header
        _buildBrandSelector(context, ref, navigationData.brands.values.toList()),
        const SizedBox(height: 16),
        // Selected Brand Categories
        if (selectedBrandData != null)
          Expanded(
            child: _buildCategoryList(context, ref, selectedBrandData.secondaryCategories),
          ),
      ],
    );
  }

  Widget _buildCategoriesOnly(BuildContext context, WidgetRef ref, NavigationData navigationData) {
    final selectedBrand = ref.watch(selectedBrandProvider);
    final selectedBrandData = navigationData.getBrandNavigation(selectedBrand);

    if (selectedBrandData == null) {
      return const Center(child: Text('No categories available'));
    }

    return _buildCategoryList(context, ref, selectedBrandData.secondaryCategories);
  }

  Widget _buildBrandSelector(BuildContext context, WidgetRef ref, List<BrandNavigation> brands) {
    final selectedBrand = ref.watch(selectedBrandProvider);

    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: brands.length,
        itemBuilder: (context, index) {
          final brandNavigation = brands[index];
          final isSelected = brandNavigation.category == selectedBrand;
          
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              onTap: () {
                ref.read(selectedBrandProvider.notifier).selectBrand(brandNavigation.category);
                if (onBrandSelected != null) {
                  onBrandSelected!(brandNavigation.category);
                }
              },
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
                  brandNavigation.primaryCategory.displayName,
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
    );
  }

  Widget _buildCategoryList(BuildContext context, WidgetRef ref, List<SecondaryCategory> categories) {
    if (categories.isEmpty) {
      return const Center(
        child: Text('No categories available'),
      );
    }

    if (isHorizontal) {
      return SizedBox(
        height: 120,
        child: ListView.builder(
          controller: scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: _buildHorizontalCategoryItem(context, ref, category),
            );
          },
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        return _buildVerticalCategoryItem(context, ref, category);
      },
    );
  }

  Widget _buildVerticalCategoryItem(BuildContext context, WidgetRef ref, SecondaryCategory category) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          if (onSecondaryCategoryTap != null) {
            onSecondaryCategoryTap!(category);
          } else {
            _showCategoryDetails(context, category);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Category Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getCategoryIcon(category.name),
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(width: 12),
              
              // Category Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),                    Text(
                      '${category.getAllTertiaryCategories().length} subcategories',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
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

  Widget _buildHorizontalCategoryItem(BuildContext context, WidgetRef ref, SecondaryCategory category) {
    return InkWell(
      onTap: () {
        if (onSecondaryCategoryTap != null) {
          onSecondaryCategoryTap!(category);
        } else {
          _showCategoryDetails(context, category);
        }
      },
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(
                _getCategoryIcon(category.name),
                color: Colors.grey[600],
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(BuildContext context, WidgetRef ref, Object error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Failed to load navigation',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.invalidate(navigationProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _showCategoryDetails(BuildContext context, SecondaryCategory category) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CategoryDetailsSheet(
        category: category,
        onTertiaryCategoryTap: onTertiaryCategoryTap,
      ),
    );
  }

  IconData _getCategoryIcon(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'clothing':
      case 'clothes':
        return Icons.checkroom;
      case 'shoes':
      case 'footwear':
        return Icons.shopping_bag;
      case 'accessories':
        return Icons.watch;
      case 'bags':
        return Icons.work;
      case 'jewelry':
        return Icons.diamond;
      case 'beauty':
      case 'cosmetics':
        return Icons.face;
      case 'home':
        return Icons.home;
      case 'electronics':
        return Icons.devices;
      case 'sports':
        return Icons.sports;
      default:
        return Icons.category;
    }
  }
}

/// Category Details Sheet showing tertiary categories
class _CategoryDetailsSheet extends StatelessWidget {
  final SecondaryCategory category;
  final Function(TertiaryCategory)? onTertiaryCategoryTap;

  const _CategoryDetailsSheet({
    required this.category,
    this.onTertiaryCategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    category.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
            // Tertiary Categories List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: category.getAllTertiaryCategories().length,
              itemBuilder: (context, index) {
                final tertiaryCategory = category.getAllTertiaryCategories()[index];
                return ListTile(
                  title: Text(tertiaryCategory.name),
                  onTap: () {
                    if (onTertiaryCategoryTap != null) {
                      onTertiaryCategoryTap!(tertiaryCategory);
                    }
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
