// Admin dropdown options provider that uses NavigationService to fetch data from server
import '../../../shared/services/navigation_service.dart';
import '../../../shared/models/navigation_model.dart';

class AdminDropdownData {
  /// Get all available brands
  static Future<List<String>> getBrands() async {
    try {
      return await NavigationService.getAllPrimaryCategories();
    } catch (e) {
      return [];
    }
  }

  /// Get all brands with metadata as CatalogItems
  static Future<List<CatalogItem>> getBrandCatalogItems() async {
    try {
      return await NavigationService.getPrimaryCategoryNavigationItems();
    } catch (e) {
      return [];
    }
  }

  /// Get main categories for a specific brand
  static Future<List<String>> getCategoriesForBrand(String brand) async {
    try {
      final catalogItems = await NavigationService.getSecondaryCategories(
        brand,
      );
      return catalogItems.map((item) => item.name).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get subcategories for a specific brand and category
  static Future<List<String>> getSubcategoriesForBrand(
    String brand,
    String category,
  ) async {
    try {
      final subcats = await NavigationService.getTertiaryCategories(
        brand,
        category,
      );
      return subcats.map((item) => item.name).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get category structure with sections and subcategories
  static Future<Map<String, List<String>>> getCategoryStructure(
    String brand,
    String category,
  ) async {
    try {
      final tertiaryCategories = await NavigationService.getTertiaryCategories(
        brand,
        category,
      );
      // For now, return a simple structure - this can be enhanced based on backend structure
      final Map<String, List<String>> structure = {};
      structure[category] = tertiaryCategories
          .map((item) => item.name)
          .toList();
      return structure;
    } catch (e) {
      return {};
    }
  }

  /// Check if a category has sections
  static Future<bool> hasSections(String brand, String category) async {
    try {
      final tertiaryCategories = await NavigationService.getTertiaryCategories(
        brand,
        category,
      );
      return tertiaryCategories.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Validate if a brand-category-subcategory combination is valid
  static Future<bool> isValidCombination(
    String brand,
    String category,
    String subcategory,
  ) async {
    try {
      final categories = await getCategoriesForBrand(brand);
      if (!categories.contains(category)) return false;

      final subcategories = await getSubcategoriesForBrand(brand, category);
      return subcategories.contains(subcategory);
    } catch (e) {
      return false;
    }
  }

  /// Get flat list of all categories and subcategories for a brand
  static Future<List<String>> getAllCategoriesAndSubcategories(
    String brand,
  ) async {
    try {
      final categories = await NavigationService.getSecondaryCategories(brand);
      final allItems = <String>[];

      for (final category in categories) {
        allItems.add(category.name);
        final tertiary = await NavigationService.getTertiaryCategories(
          brand,
          category.name,
        );
        allItems.addAll(tertiary.map((item) => item.name));
      }

      return allItems;
    } catch (e) {
      return [];
    }
  }

  /// Search categories by query text
  static Future<List<String>> searchCategories(
    String query, {
    String? brand,
  }) async {
    try {
      final results = await NavigationService.searchNavigationItems(
        query,
        primaryCategory: brand,
      );
      return results.map((item) => item.name).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get structured subcategories with grouping (for backward compatibility)
  static Future<Map<String, List<String>>> getStructuredSubcategories(
    String brand,
    String category,
  ) async {
    return await getCategoryStructure(brand, category);
  }

  // Static data for elements that don't typically come from the server

  /// Standard product sizes
  static const List<String> sizes = [
    'XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL',
    // Numeric sizes
    '0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20',
    // Shoe sizes
    '5',
    '5.5',
    '6',
    '6.5',
    '7',
    '7.5',
    '8',
    '8.5',
    '9',
    '9.5',
    '10',
    '10.5',
    '11',
  ];

  /// Standard product colors
  static const List<String> colors = [
    'Black',
    'White',
    'Gray',
    'Navy',
    'Red',
    'Pink',
    'Blue',
    'Green',
    'Yellow',
    'Orange',
    'Purple',
    'Brown',
    'Beige',
    'Tan',
    'Gold',
    'Silver',
    'Multi',
  ];

  /// Common product tags
  static const List<String> commonTags = [
    'trending',
    'bestseller',
    'new-arrival',
    'sale',
    'limited-edition',
    'eco-friendly',
    'premium',
    'basic',
    'statement',
    'versatile',
    'party',
    'work',
    'casual',
    'formal',
    'vacation',
    'date-night',
  ];

  /// Product status options
  static const List<String> statusOptions = [
    'active',
    'inactive',
    'pending',
    'rejected',
    'draft',
  ];

  /// Product condition options
  static const List<String> conditionOptions = [
    'New',
    'Like New',
    'Good',
    'Fair',
  ];
}
