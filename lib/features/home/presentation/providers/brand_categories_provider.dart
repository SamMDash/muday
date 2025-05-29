import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category_model.dart';
import 'category_providers.dart';

// Provider to get categories for each brand tab
// This will allow us to have different categories for each brand
final brandCategoriesProvider = Provider<Map<String, List<CategoryModel>>>((ref) {
  return {
    'WOMEN': [
      CategoryModel(name: 'NEW IN', isSelected: true),
      CategoryModel(name: 'CLOTHING', isSelected: false),
      CategoryModel(name: 'DRESSES', isSelected: false),
      CategoryModel(name: 'TOPS', isSelected: false),
      CategoryModel(name: 'BOTTOMS', isSelected: false),
      CategoryModel(name: 'SHOES', isSelected: false),
      CategoryModel(name: 'ACCESSORIES', isSelected: false),
      CategoryModel(name: 'SALE', isSelected: false),
    ],
    'PLUS+CURVE': [
      CategoryModel(name: 'NEW IN', isSelected: true),
      CategoryModel(name: 'DRESSES', isSelected: false),
      CategoryModel(name: 'TOPS', isSelected: false),
      CategoryModel(name: 'BOTTOMS', isSelected: false),
      CategoryModel(name: 'OUTERWEAR', isSelected: false),
      CategoryModel(name: 'SALE', isSelected: false),
    ],
    'MEN': [
      CategoryModel(name: 'NEW IN', isSelected: true),
      CategoryModel(name: 'CLOTHING', isSelected: false),
      CategoryModel(name: 'SHIRTS', isSelected: false),
      CategoryModel(name: 'PANTS', isSelected: false),
      CategoryModel(name: 'ACCESSORIES', isSelected: false),
      CategoryModel(name: 'SHOES', isSelected: false),
      CategoryModel(name: 'SALE', isSelected: false),
    ],
    'KIDS': [
      CategoryModel(name: 'GIRLS', isSelected: true),
      CategoryModel(name: 'BOYS', isSelected: false),
      CategoryModel(name: 'BABY', isSelected: false),
      CategoryModel(name: 'SHOES', isSelected: false),
      CategoryModel(name: 'SALE', isSelected: false),
    ],
    'BEAUTY': [
      CategoryModel(name: 'SKINCARE', isSelected: true),
      CategoryModel(name: 'MAKEUP', isSelected: false),
      CategoryModel(name: 'HAIR', isSelected: false),
      CategoryModel(name: 'FRAGRANCE', isSelected: false),
      CategoryModel(name: 'TOOLS', isSelected: false),
      CategoryModel(name: 'SALE', isSelected: false),
    ],
  };
});

// Provider to get currently selected brand's categories
final selectedBrandCategoriesProvider = Provider<List<CategoryModel>>((ref) {
  final brands = ref.watch(brandProvider);
  final brandCategories = ref.watch(brandCategoriesProvider);
  
  // Find the selected brand
  final selectedBrand = brands.firstWhere((brand) => brand.isSelected, orElse: () => brands.first);
  
  // Return categories for the selected brand
  return brandCategories[selectedBrand.name] ?? [];
});
