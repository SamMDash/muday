import '../../domain/models/category_tree_model.dart';
import '../../data/repositories/category_repository.dart';
import '../../../admin/models/fashion_nova_categories.dart';
import '../../../../app/config/config.dart';

/// Service layer for category management
/// Handles both static and dynamic category data
class CategoryService {
  final CategoryRepository _repository;
    CategoryService({CategoryRepository? repository}) 
      : _repository = repository ?? CategoryRepository(baseUrl: ApiConfig.baseUrl);
  
  /// Get categories for a specific brand with fallback to static data
  Future<List<CategoryTreeModel>> getCategoriesForBrand(String brand) async {
    try {
      // Try to get from API first
      final apiCategories = await _repository.getCategoriesForBrand(brand);
      if (apiCategories.isNotEmpty) {
        return apiCategories;
      }
    } catch (e) {
      print('Failed to fetch categories from API: $e');
    }
    
    // Fallback to static data
    return _getStaticCategoriesForBrand(brand);
  }
  
  /// Get hierarchical category tree for a brand
  Future<List<CategoryTreeModel>> getCategoryTree(String brand) async {
    try {
      // Try to get from API first
      final apiCategories = await _repository.getCategoryTree(brand: brand);
      if (apiCategories.isNotEmpty) {
        return apiCategories;
      }
    } catch (e) {
      print('Failed to fetch category tree from API: $e');
    }
    
    // Fallback to static data converted to tree structure
    return _getStaticCategoryTree(brand);
  }
  
  /// Get subcategories with detailed structure
  Future<List<CategoryTreeModel>> getSubcategories(String categoryId) async {
    try {
      return await _repository.getSubcategories(categoryId);
    } catch (e) {
      print('Failed to fetch subcategories from API: $e');
      return [];
    }
  }
  
  /// Get category by ID
  Future<CategoryTreeModel?> getCategoryById(String id) async {
    try {
      return await _repository.getCategoryById(id);
    } catch (e) {
      print('Failed to fetch category by ID: $e');
      return null;
    }
  }
  
  /// Import template categories to backend (admin function)
  Future<List<CategoryTreeModel>> importTemplateCategories({
    required String brand,
    bool overwrite = false,
  }) async {
    try {
      return await _repository.importTemplateCategories(
        brand: brand,
        overwrite: overwrite,
      );
    } catch (e) {
      print('Failed to import template categories: $e');
      rethrow;
    }
  }
  
  /// Create new category (admin function)
  Future<CategoryTreeModel> createCategory(CategoryTreeModel category) async {
    try {
      return await _repository.createCategory(category);
    } catch (e) {
      print('Failed to create category: $e');
      rethrow;
    }
  }
  
  /// Update existing category (admin function)
  Future<CategoryTreeModel> updateCategory(CategoryTreeModel category) async {
    try {
      return await _repository.updateCategory(category);
    } catch (e) {
      print('Failed to update category: $e');
      rethrow;
    }
  }
  
  /// Delete category (admin function)
  Future<void> deleteCategory(String id) async {
    try {
      await _repository.deleteCategory(id);
    } catch (e) {
      print('Failed to delete category: $e');
      rethrow;
    }
  }
  
  /// Get static categories for a brand (fallback)
  List<CategoryTreeModel> _getStaticCategoriesForBrand(String brand) {
    switch (brand.toUpperCase()) {
      case 'WOMEN':
        return _convertToTreeModel(FashionNovaCategories.getAllCategoryNames('WOMEN'));
      case 'PLUS+CURVE':
        return _convertToTreeModel(FashionNovaCategories.getAllCategoryNames('PLUS+CURVE'));
      case 'MEN':
        return _convertToTreeModel(FashionNovaCategories.getAllCategoryNames('MEN'));
      case 'KIDS':
        return _convertToTreeModel(FashionNovaCategories.getAllCategoryNames('KIDS'));
      case 'BEAUTY':
        return _convertToTreeModel(FashionNovaCategories.getAllCategoryNames('BEAUTY'));
      default:
        return [];
    }
  }
  
  /// Get static category tree structure (fallback)
  List<CategoryTreeModel> _getStaticCategoryTree(String brand) {
    switch (brand.toUpperCase()) {
      case 'WOMEN':
        return _convertFashionNovaCatToTree(FashionNovaCategories.womenCategories);
      case 'PLUS+CURVE':
        return _convertFashionNovaCatToTree(FashionNovaCategories.womenCategories); // Same as women
      case 'MEN':
        // TODO: Implement when MEN categories are added to FashionNovaCategories
        return _convertToTreeModel(['NEW IN', 'CLOTHING', 'SHOES', 'ACCESSORIES']);
      case 'KIDS':
        // TODO: Implement when KIDS categories are added to FashionNovaCategories
        return _convertToTreeModel(['NEW IN', 'BOYS', 'GIRLS', 'SHOES']);
      case 'BEAUTY':
        // TODO: Implement when BEAUTY categories are added to FashionNovaCategories
        return _convertToTreeModel(['NEW IN', 'SKINCARE', 'MAKEUP', 'FRAGRANCE']);
      default:
        return [];
    }
  }
  
  /// Convert Fashion Nova category structure to tree model
  List<CategoryTreeModel> _convertFashionNovaCatToTree(
    Map<String, CategoryStructure> categories,
  ) {
    return categories.entries.map((entry) {
      final categoryName = entry.key;
      final structure = entry.value;
      
      // Create subcategories from sections
      final subcategories = <CategoryTreeModel>[];
      
      // Add meta items as subcategories
      for (final metaItem in structure.metaItems) {
        subcategories.add(CategoryTreeModel(
          id: '${categoryName.toLowerCase()}_${metaItem.toLowerCase().replaceAll(' ', '_')}',
          name: metaItem,
          parentId: categoryName.toLowerCase(),
        ));
      }
      
      // Add sectioned items as subcategories
      for (final section in structure.sections.entries) {
        final sectionName = section.key;
        final items = section.value;
        
        // Create section header
        final sectionId = '${categoryName.toLowerCase()}_${sectionName.toLowerCase().replaceAll(' ', '_')}';
        final sectionSubcategories = items.map((item) => CategoryTreeModel(
          id: '${sectionId}_${item.toLowerCase().replaceAll(' ', '_')}',
          name: item,
          parentId: sectionId,
        )).toList();
        
        subcategories.add(CategoryTreeModel(
          id: sectionId,
          name: sectionName,
          parentId: categoryName.toLowerCase(),
          subcategories: sectionSubcategories,
        ));
      }
      
      return CategoryTreeModel(
        id: categoryName.toLowerCase(),
        name: categoryName,
        subcategories: subcategories,
        metaItems: structure.metaItems,
      );
    }).toList();
  }
  
  /// Convert simple string list to tree model
  List<CategoryTreeModel> _convertToTreeModel(List<String> categoryNames) {
    return categoryNames.asMap().entries.map((entry) {
      final index = entry.key;
      final name = entry.value;
      return CategoryTreeModel(
        id: name.toLowerCase().replaceAll(' ', '_').replaceAll('+', '_plus_'),
        name: name,
        displayOrder: index,
        isSelected: index == 0, // First item selected by default
      );
    }).toList();
  }
  
  /// Dispose resources
  void dispose() {
    _repository.dispose();
  }
}
