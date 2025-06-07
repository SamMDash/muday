import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/catalog_item.dart';
import '../services/catalog_service.dart';

/// Brand Provider - manages brand selection
final brandProvider = StateNotifierProvider<BrandNotifier, List<CatalogItem>>((ref) {
  return BrandNotifier();
});

/// Async Brand Provider - provides brands as AsyncValue for UI components that need .when()
final asyncBrandProvider = Provider<AsyncValue<List<CatalogItem>>>((ref) {
  final brands = ref.watch(brandProvider);
  return AsyncValue.data(brands);
});

/// Category Provider - manages category selection for current brand
final categoryProvider = StateNotifierProvider<CategoryNotifier, List<CatalogItem>>((ref) {
  final selectedBrand = ref.watch(brandProvider).firstWhere(
    (brand) => brand.isSelected,
    orElse: () => CatalogService.getBrandNavigationCategories().first,
  );
  
  return CategoryNotifier(selectedBrand.name);
});

/// Selected Brand Categories Provider - provides categories for the currently selected brand
final selectedBrandCategoriesProvider = Provider<List<CatalogItem>>((ref) {
  final selectedBrand = ref.watch(brandProvider).firstWhere(
    (brand) => brand.isSelected,
    orElse: () => CatalogService.getBrandNavigationCategories().first,
  );
  
  return CatalogService.getCategoriesForBrand(selectedBrand.name);
});

/// Subcategories Provider - provides subcategories for a specific category
final subcategoriesProvider = Provider.family<List<CatalogItem>, String>((ref, categoryName) {
  final selectedBrand = ref.watch(brandProvider).firstWhere(
    (brand) => brand.isSelected,
    orElse: () => CatalogService.getBrandNavigationCategories().first,
  );
  
  return CatalogService.getSubcategories(selectedBrand.name, categoryName);
});

/// Category Search Provider - for searching categories
final categorySearchProvider = StateNotifierProvider<CategorySearchNotifier, CategorySearchState>((ref) {
  return CategorySearchNotifier();
});

/// Category Filter Provider - for filtering products by category
final categoryFilterProvider = StateNotifierProvider<CategoryFilterNotifier, List<String>>((ref) {
  return CategoryFilterNotifier();
});

/// Brand Notifier - manages brand selection state
class BrandNotifier extends StateNotifier<List<CatalogItem>> {
  BrandNotifier() : super(CatalogService.getBrandNavigationCategories());
  
  void selectBrand(int index) {
    state = [
      for (int i = 0; i < state.length; i++)
        state[i].copyWith(isSelected: i == index),
    ];
  }
  
  void selectBrandByName(String brandName) {
    final index = state.indexWhere((brand) => brand.name == brandName);
    if (index != -1) {
      selectBrand(index);
    }
  }
  
  String get selectedBrandName {
    return state.firstWhere(
      (brand) => brand.isSelected,
      orElse: () => state.first,
    ).name;
  }
}

/// Category Notifier - manages category selection for a brand
class CategoryNotifier extends StateNotifier<List<CatalogItem>> {
  final String brandName;
  
  CategoryNotifier(this.brandName) : super(CatalogService.getCategoriesForBrand(brandName));
  
  void selectCategory(int index) {
    if (index >= 0 && index < state.length) {
      state = [
        for (int i = 0; i < state.length; i++)
          state[i].copyWith(isSelected: i == index),
      ];
    }
  }
  
  void selectCategoryByName(String categoryName) {
    final index = state.indexWhere((cat) => cat.name.toUpperCase() == categoryName.toUpperCase());
    if (index != -1) {
      selectCategory(index);
    }
  }
  
  void refreshCategories() {
    state = CatalogService.getCategoriesForBrand(brandName);
  }
  
  CatalogItem? get selectedCategory {
    try {
      return state.firstWhere((cat) => cat.isSelected);
    } catch (e) {
      return state.isNotEmpty ? state.first : null;
    }
  }
  
  String? get selectedCategoryName => selectedCategory?.name;
}

/// Category Search State
class CategorySearchState {
  final String query;
  final List<CatalogItem> results;
  final bool isLoading;
  final String? selectedBrand;
  
  const CategorySearchState({
    this.query = '',
    this.results = const [],
    this.isLoading = false,
    this.selectedBrand,
  });
  
  CategorySearchState copyWith({
    String? query,
    List<CatalogItem>? results,
    bool? isLoading,
    String? selectedBrand,
  }) {
    return CategorySearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      selectedBrand: selectedBrand ?? this.selectedBrand,
    );
  }
}

/// Category Search Notifier - manages category search
class CategorySearchNotifier extends StateNotifier<CategorySearchState> {
  CategorySearchNotifier() : super(const CategorySearchState());
  
  void search(String query, {String? brand}) {
    if (query.isEmpty) {
      state = state.copyWith(query: query, results: []);
      return;
    }
    
    state = state.copyWith(isLoading: true, query: query);
    
    final results = CatalogService.searchCategories(query, brand: brand);
    
    state = state.copyWith(
      results: results,
      isLoading: false,
      selectedBrand: brand,
    );
  }
  
  void clearSearch() {
    state = const CategorySearchState();
  }
}

/// Category Filter Notifier - manages category filtering for products
class CategoryFilterNotifier extends StateNotifier<List<String>> {
  CategoryFilterNotifier() : super([]);
  
  void addCategory(String categoryId) {
    if (!state.contains(categoryId)) {
      state = [...state, categoryId];
    }
  }
  
  void removeCategory(String categoryId) {
    state = state.where((id) => id != categoryId).toList();
  }
  
  void toggleCategory(String categoryId) {
    if (state.contains(categoryId)) {
      removeCategory(categoryId);
    } else {
      addCategory(categoryId);
    }
  }
  
  void clearFilters() {
    state = [];
  }
  
  bool isSelected(String categoryId) {
    return state.contains(categoryId);
  }
}

/// Backward compatibility providers (for existing code)
final shopLatestFilterProvider = StateNotifierProvider<CategoryNotifier, List<CatalogItem>>((ref) {
  return CategoryNotifier('WOMEN'); // Default to women's categories
});

/// Helper provider to get highlighted categories
final highlightedCategoriesProvider = Provider<List<CatalogItem>>((ref) {
  final categories = ref.watch(selectedBrandCategoriesProvider);
  return categories.where((cat) => cat.isHighlighted).toList();
});
