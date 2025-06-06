import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/presentation/providers/brand_categories_provider.dart';
import '../../../home/presentation/providers/category_providers.dart';
import '../../../home/domain/models/category_model.dart';
import '../screens/category_detail_screen.dart';

class CategoryList extends ConsumerWidget {
  final List<CategoryModel>? categories;
  
  const CategoryList({super.key, this.categories});  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<CategoryModel> displayCategories = categories ?? ref.watch(selectedBrandCategoriesProvider);

    if (displayCategories.isEmpty) {
      return const Center(
        child: Text('No categories available'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: displayCategories.length,
      itemBuilder: (context, index) {
        final category = displayCategories[index];
        final isHighlighted = _shouldHighlightCategory(category.name);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: InkWell(            onTap: () {
              // Get the currently selected brand
              final brands = ref.read(brandProvider);
              final selectedBrand = brands.firstWhere((brand) => brand.isSelected, orElse: () => brands.first);
              
              // Navigate to category detail screen
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => CategoryDetailScreen(
                    brand: selectedBrand.name,
                    category: category.name,
                  ),
                ),
              );
            },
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
                  Text(
                    category.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: isHighlighted ? _getHighlightColor(category.name) : Colors.black,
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
