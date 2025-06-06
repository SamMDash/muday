import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category_model.dart';
import '../../../admin/models/fashion_nova_categories.dart';
import 'category_providers.dart';

// Provider to get categories for each brand tab
// This will dynamically generate categories from FashionNovaCategories
final brandCategoriesProvider = Provider<Map<String, List<CategoryModel>>>((ref) {
  return {
    'WOMEN': _getCategoriesForBrand('WOMEN'),
    'PLUS+CURVE': _getCategoriesForBrand('PLUS+CURVE'),
    'MEN': _getCategoriesForBrand('MEN'),
    'KIDS': _getCategoriesForBrand('KIDS'),
    'BEAUTY': _getCategoriesForBrand('BEAUTY'),
  };
});

// Helper function to generate categories for a brand
List<CategoryModel> _getCategoriesForBrand(String brand) {
  final categoryNames = FashionNovaCategories.getAllCategoryNames(brand);
  return categoryNames.asMap().entries.map((entry) => 
    CategoryModel(
      name: entry.value,
      isSelected: entry.key == 0, // First category is selected by default
    )
  ).toList();
}

// Provider to get currently selected brand's categories
final selectedBrandCategoriesProvider = Provider<List<CategoryModel>>((ref) {
  final brands = ref.watch(brandProvider);
  final brandCategories = ref.watch(brandCategoriesProvider);
  
  // Find the selected brand
  final selectedBrand = brands.firstWhere((brand) => brand.isSelected, orElse: () => brands.first);
  
  // Return categories for the selected brand
  return brandCategories[selectedBrand.name] ?? [];
});
