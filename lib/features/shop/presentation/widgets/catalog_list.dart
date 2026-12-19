import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/models/navigation_model.dart';
import '../screens/shop_detail_screen.dart';

class CatalogList extends ConsumerWidget {
  final List<CatalogItem> categories;

  const CatalogList({super.key, required this.categories});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);

    if (categories.isEmpty) {
      return const Center(child: Text('No categories available'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        final isHighlighted = _shouldHighlightCategory(category.name);

        return Container(
          margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 2),
          child: InkWell(
            onTap: () {
              // Navigate to category detail screen using selected primary category
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder:
                      (context) => CatalogDetailScreen(
                        brand: selectedPrimaryCategory,
                        category: category.name,
                      ),
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey, width: 0.5),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    category.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color:
                          isHighlighted
                              ? _getHighlightColor(category.name)
                              : Colors.black,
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
      },
    );
  }

  // Helper method to determine if a category should be highlighted
  bool _shouldHighlightCategory(String categoryName) {
    const highlightedCategories = ['SALE', 'NOVA DEALS', 'SWIM', 'NOVABEAUTY'];
    return highlightedCategories.contains(categoryName);
  }

  // Helper method to get the highlight color for specific categories
  Color _getHighlightColor(String categoryName) {
    switch (categoryName) {
      case 'SALE':
        return Colors.red;
      case 'NOVA DEALS':
        return Colors.orange;
      case 'SWIM':
        return Colors.blue;
      case 'NOVABEAUTY':
        return Colors.purple;
      default:
        return Colors.black;
    }
  }
}
