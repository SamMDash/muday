import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category_tree_model.dart';
import '../../domain/services/category_service.dart';
import '../../../home/domain/models/category_model.dart';

// Provider for the category service
final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService();
});

// Provider for dynamic categories (fetched from API with fallback to static)
final dynamicCategoriesProvider = FutureProvider.family<List<CategoryTreeModel>, String>((ref, brand) async {
  final categoryService = ref.read(categoryServiceProvider);
  return await categoryService.getCategoriesForBrand(brand);
});

// Provider for hierarchical category tree
final categoryTreeProvider = FutureProvider.family<List<CategoryTreeModel>, String>((ref, brand) async {
  final categoryService = ref.read(categoryServiceProvider);
  return await categoryService.getCategoryTree(brand);
});

// Provider for currently selected categories (maintains selection state)
final selectedCategoriesProvider = StateNotifierProvider.family<
  SelectedCategoryNotifier, 
  AsyncValue<List<CategoryTreeModel>>, 
  String
>((ref, brand) {
  final categoriesAsync = ref.watch(dynamicCategoriesProvider(brand));
  return SelectedCategoryNotifier(categoriesAsync);
});

// Provider for backward compatibility with existing CategoryModel usage
final compatibleCategoriesProvider = Provider.family<AsyncValue<List<CategoryModel>>, String>((ref, brand) {
  final categoriesAsync = ref.watch(dynamicCategoriesProvider(brand));
  
  return categoriesAsync.when(
    data: (categories) => AsyncValue.data(
      categories.map((cat) => cat.toCategoryModel()).toList(),
    ),
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

// Provider for subcategories of a specific category
final subcategoriesProvider = FutureProvider.family<List<CategoryTreeModel>, String>((ref, categoryId) async {
  final categoryService = ref.read(categoryServiceProvider);
  return await categoryService.getSubcategories(categoryId);
});

// State notifier for managing category selection
class SelectedCategoryNotifier extends StateNotifier<AsyncValue<List<CategoryTreeModel>>> {
  SelectedCategoryNotifier(AsyncValue<List<CategoryTreeModel>> initialState) : super(initialState);
  
  void selectCategory(String categoryId) {
    state = state.when(
      data: (categories) {
        final updatedCategories = categories.map((category) {
          return category.copyWith(isSelected: category.id == categoryId);
        }).toList();
        return AsyncValue.data(updatedCategories);
      },
      loading: () => state,
      error: (error, stack) => state,
    );
  }
  
  void selectCategoryByIndex(int index) {
    state = state.when(
      data: (categories) {
        if (index < 0 || index >= categories.length) return AsyncValue.data(categories);
        
        final updatedCategories = categories.asMap().entries.map((entry) {
          final i = entry.key;
          final category = entry.value;
          return category.copyWith(isSelected: i == index);
        }).toList();
        return AsyncValue.data(updatedCategories);
      },
      loading: () => state,
      error: (error, stack) => state,
    );
  }
  
  CategoryTreeModel? getSelectedCategory() {
    return state.when(
      data: (categories) => categories.firstWhere(
        (cat) => cat.isSelected,
        orElse: () => categories.isNotEmpty ? categories.first : const CategoryTreeModel(id: '', name: ''),
      ),
      loading: () => null,
      error: (error, stack) => null,
    );
  }
}

// Legacy providers for backward compatibility
final brandProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  return CategoryNotifier([
    const CategoryModel(name: 'WOMEN', isSelected: true),
    const CategoryModel(name: 'PLUS+CURVE', isSelected: false),
    const CategoryModel(name: 'MEN', isSelected: false),
    const CategoryModel(name: 'KIDS', isSelected: false),
    const CategoryModel(name: 'BEAUTY', isSelected: false),
  ]);
});

// Enhanced brand categories provider that uses dynamic data with fallback
final enhancedBrandCategoriesProvider = Provider<Map<String, AsyncValue<List<CategoryModel>>>>((ref) {
  return {
    'WOMEN': ref.watch(compatibleCategoriesProvider('WOMEN')),
    'PLUS+CURVE': ref.watch(compatibleCategoriesProvider('PLUS+CURVE')),
    'MEN': ref.watch(compatibleCategoriesProvider('MEN')),
    'KIDS': ref.watch(compatibleCategoriesProvider('KIDS')),
    'BEAUTY': ref.watch(compatibleCategoriesProvider('BEAUTY')),
  };
});

// Provider for currently selected brand's categories (enhanced)
final enhancedSelectedBrandCategoriesProvider = Provider<AsyncValue<List<CategoryModel>>>((ref) {  final selectedBrand = ref.watch(brandProvider).firstWhere(
    (brand) => brand.isSelected,
    orElse: () => const CategoryModel(name: 'WOMEN', isSelected: true),
  );
  
  final brandCategories = ref.watch(enhancedBrandCategoriesProvider);
  return brandCategories[selectedBrand.name] ?? const AsyncValue.data([]);
});

// Legacy category notifier for backward compatibility
class CategoryNotifier extends StateNotifier<List<CategoryModel>> {
  CategoryNotifier(super.categories);
  
  void selectCategory(int index) {
    state = [
      for (int i = 0; i < state.length; i++)
        state[i].copyWith(isSelected: i == index)
    ];
  }
}

// Utility provider to check if categories are loading
final categoriesLoadingProvider = Provider.family<bool, String>((ref, brand) {
  final categoriesAsync = ref.watch(dynamicCategoriesProvider(brand));
  return categoriesAsync.isLoading;
});

// Utility provider to get category errors
final categoryErrorProvider = Provider.family<String?, String>((ref, brand) {
  final categoriesAsync = ref.watch(dynamicCategoriesProvider(brand));
  return categoriesAsync.hasError ? categoriesAsync.error.toString() : null;
});
