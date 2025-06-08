import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/navigation_model.dart';
import '../services/navigation_service.dart';

/// Brand Provider - provides brands from server
final brandProvider = FutureProvider<List<CatalogItem>>((ref) async {
  return await CatalogService.getBrandNavigationCategories();
});

/// Current Selected Brand Provider - manages brand selection state
final selectedBrandProvider = StateNotifierProvider<SelectedBrandNotifier, String>((ref) {
  return SelectedBrandNotifier();
});

/// Category Provider - provides categories for current brand
final categoryProvider = FutureProvider<List<CatalogItem>>((ref) async {
  final selectedBrand = ref.watch(selectedBrandProvider);
  return await CatalogService.getCategoriesForBrand(selectedBrand);
});

/// Current Selected Category Provider - manages category selection state
final selectedCategoryProvider = StateNotifierProvider<SelectedCategoryNotifier, String?>((ref) {
  return SelectedCategoryNotifier();
});

/// Subcategories Provider - provides subcategories for a specific category
final subcategoriesProvider = FutureProvider.family<List<CatalogItem>, String>((ref, categoryName) async {
  final selectedBrand = ref.watch(selectedBrandProvider);
  return await CatalogService.getSubcategories(selectedBrand, categoryName);
});

/// Category Search Provider - for searching categories
final categorySearchProvider = StateNotifierProvider<CategorySearchNotifier, CategorySearchState>((ref) {
  return CategorySearchNotifier();
});

/// Category Filter Provider - for filtering products by category
final categoryFilterProvider = StateNotifierProvider<CategoryFilterNotifier, List<String>>((ref) {
  return CategoryFilterNotifier();
});

/// Selected Brand Notifier - manages the currently selected brand name
class SelectedBrandNotifier extends StateNotifier<String> {
  SelectedBrandNotifier() : super('WOMEN'); // Default to women
  
  void selectBrand(String brandName) {
    state = brandName;
  }
}

/// Selected Category Notifier - manages the currently selected category name
class SelectedCategoryNotifier extends StateNotifier<String?> {
  SelectedCategoryNotifier() : super(null);
  
  void selectCategory(String? categoryName) {
    state = categoryName;
  }
}

/// Legacy Brand Notifier - for backward compatibility
class BrandNotifier extends StateNotifier<List<CatalogItem>> {
  BrandNotifier() : super([]);
  
  void initializeBrands(List<CatalogItem> brands) {
    state = brands.asMap().entries.map((entry) {
      int index = entry.key;
      var brand = entry.value;
      return brand.copyWith(isSelected: index == 0); // First brand selected
    }).toList();
  }
  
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
      orElse: () => state.isNotEmpty ? state.first : 
        CatalogItem(id: 'women', name: 'WOMEN', categoryType: 'brand'),
    ).name;
  }
}

/// Legacy Category Notifier - for backward compatibility
class CategoryNotifier extends StateNotifier<List<CatalogItem>> {
  final String brandName;
  
  CategoryNotifier(this.brandName) : super([]);
  
  void initializeCategories(List<CatalogItem> categories) {
    state = categories.asMap().entries.map((entry) {
      int index = entry.key;
      var category = entry.value;
      return category.copyWith(isSelected: index == 0); // First category selected
    }).toList();
  }
  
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
  
  Future<void> refreshCategories() async {
    final categories = await CatalogService.getCategoriesForBrand(brandName);
    initializeCategories(categories);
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
  
  Future<void> search(String query, {String? brand}) async {
    if (query.isEmpty) {
      state = state.copyWith(query: query, results: []);
      return;
    }
    
    state = state.copyWith(isLoading: true, query: query);
    
    try {
      final results = await CatalogService.searchCategories(query, brand: brand);
      
      state = state.copyWith(
        results: results,
        isLoading: false,
        selectedBrand: brand,
      );
    } catch (e) {
      state = state.copyWith(
        results: [],
        isLoading: false,
        selectedBrand: brand,
      );
    }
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
final highlightedCategoriesProvider = FutureProvider<List<CatalogItem>>((ref) async {
  final selectedBrand = ref.watch(selectedBrandProvider);
  final categories = await CatalogService.getCategoriesForBrand(selectedBrand);
  return categories.where((cat) => cat.isHighlighted).toList();
});
