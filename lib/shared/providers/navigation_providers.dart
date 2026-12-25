import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/database/local_entity_providers.dart';
import '../models/navigation_model.dart';
import '../services/navigation_service.dart';
import '../services/seller_service.dart';
import '../constants/catalog_taxonomy.dart';

/// Primary Category Provider - provides primary categories (now with seller counts)
final primaryCategoryProvider = FutureProvider<List<CatalogItem>>((ref) async {
  return await SellerService.getCategoriesWithSellerCounts();
});

/// Sellers by Category Provider - provides sellers for a specific category
final sellersByCategoryProvider =
    FutureProvider.family<List<SellerItem>, String>((ref, category) async {
      return await SellerService.getSellersByCategory(category);
    });

final sellersByCategoryResultProvider =
    StreamProvider.family<CategorySellersResult, String>((ref, category) async* {
  final store = ref.watch(localEntityStoreProvider);
  final normalized = category.toUpperCase();
  final entityType = 'seller_category_$normalized';
  var records = await store.getAll(entityType);
  if (records.isNotEmpty) {
    yield CategorySellersResult(
      sellers: records.map((record) => SellerItem.fromJson(record.payload)).toList(),
      category: normalized, requestedCategory: normalized, isFallback: false);
  }
  // On a cold cache, wait for the first successful fetch rather than showing
  // an empty "no sellers" state while the initial snapshot is being populated.
  await SellerService.getSellersByCategoryResult(category);
  records = await store.getAll(entityType);
  yield CategorySellersResult(
    sellers: records.map((record) => SellerItem.fromJson(record.payload)).toList(),
    category: normalized, requestedCategory: normalized, isFallback: false);
  yield* store.watch(entityType).map((next) => CategorySellersResult(
    sellers: next.map((record) => SellerItem.fromJson(record.payload)).toList(),
    category: normalized, requestedCategory: normalized, isFallback: false));
});

/// Top sellers are rendered from SQLite; network refreshes only update the store.
final topSellersProvider = StreamProvider<List<SellerItem>>((ref) async* {
  final store = ref.watch(localEntityStoreProvider);
  const entityType = 'seller_featured_6';
  var records = await store.getAll(entityType);
  if (records.isNotEmpty) {
    yield records.map((record) => SellerItem.fromJson(record.payload)).toList();
  }
  await SellerService.getTopSellers(limit: 6);
  records = await store.getAll(entityType);
  yield records.map((record) => SellerItem.fromJson(record.payload)).toList();
  yield* store.watch(entityType).map((next) =>
      next.map((record) => SellerItem.fromJson(record.payload)).toList());
});

/// All Sellers Provider - provides all sellers with categories for sellers screen
final allSellersProvider = FutureProvider<Map<String, List<SellerItem>>>((
  ref,
) async {
  return await SellerService.getAllSellers();
});

/// Seller Profile Provider - provides detailed seller profile by ID with products
final sellerProfileProvider = FutureProvider.family<SellerProfile?, String>((
  ref,
  sellerId,
) async {
  // Rebuild the profile screen when its owner-scoped durable feed updates the
  // SQLite seller snapshot from another device.
  ref.watch(localEntitiesProvider('seller_profile'));
  return await SellerService.getSellerProfile(sellerId);
});

/// Current Selected Primary Category Provider - manages primary category selection state
final selectedPrimaryCategoryProvider =
    StateNotifierProvider<SelectedPrimaryCategoryNotifier, String>((ref) {
      return SelectedPrimaryCategoryNotifier();
    });

/// Secondary Category Provider - provides secondary categories for current primary category
final secondaryCategoryProvider = FutureProvider<List<CatalogItem>>((
  ref,
) async {
  final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
  return await NavigationService.getSecondaryCategories(
    selectedPrimaryCategory,
  );
});

/// Secondary categories for a specific primary category.
final secondaryCategoriesByPrimaryProvider =
    FutureProvider.family<List<CatalogItem>, String>((
      ref,
      primaryCategory,
    ) async {
      return await NavigationService.getSecondaryCategories(primaryCategory);
    });

/// Current Selected Secondary Category Provider - manages secondary category selection state
final selectedSecondaryCategoryProvider =
    StateNotifierProvider<SelectedSecondaryCategoryNotifier, String?>((ref) {
      return SelectedSecondaryCategoryNotifier();
    });

/// Current Selected Tertiary Category Provider - manages tertiary category selection state
final selectedTertiaryCategoryProvider =
    StateNotifierProvider<SelectedTertiaryCategoryNotifier, String?>((ref) {
      return SelectedTertiaryCategoryNotifier();
    });

/// Tertiary Categories Provider - provides tertiary categories for a specific secondary category
final tertiaryCategoriesProvider = FutureProvider.family<
  List<CatalogItem>,
  String
>((ref, secondaryCategoryName) async {
  final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
  return await NavigationService.getTertiaryCategories(
    selectedPrimaryCategory,
    secondaryCategoryName,
  );
});

/// Dynamic Tertiary Categories Provider - provides tertiary categories for current selection
final currentTertiaryCategoriesProvider = FutureProvider<List<CatalogItem>>((
  ref,
) async {
  final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
  final selectedSecondaryCategory = ref.watch(
    selectedSecondaryCategoryProvider,
  );

  if (selectedSecondaryCategory == null) return [];

  return await NavigationService.getTertiaryCategories(
    selectedPrimaryCategory,
    selectedSecondaryCategory,
  );
});

/// Navigation Breadcrumb Provider - provides breadcrumb navigation
final navigationBreadcrumbProvider = FutureProvider<List<Map<String, String>>>((
  ref,
) async {
  final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
  final selectedSecondaryCategory = ref.watch(
    selectedSecondaryCategoryProvider,
  );
  final selectedTertiaryCategory = ref.watch(selectedTertiaryCategoryProvider);

  return await NavigationService.getNavigationBreadcrumb(
    selectedPrimaryCategory,
    selectedSecondaryCategory,
    selectedTertiaryCategory,
  );
});

/// Sitemap Provider - provides sitemap data for SEO
final sitemapProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await NavigationService.getSitemap();
});

/// Selected Primary Category Notifier - manages the currently selected primary category
class SelectedPrimaryCategoryNotifier extends StateNotifier<String> {
  SelectedPrimaryCategoryNotifier()
    : super(CatalogTaxonomy.primaryCategories.first);

  void selectPrimaryCategory(String categoryName) {
    state = categoryName;
  }
}

/// Selected Secondary Category Notifier - manages the currently selected secondary category
class SelectedSecondaryCategoryNotifier extends StateNotifier<String?> {
  SelectedSecondaryCategoryNotifier() : super(null);

  void selectSecondaryCategory(String? categoryName) {
    state = categoryName;
  }

  void clearSelection() {
    state = null;
  }
}

/// Selected Tertiary Category Notifier - manages the currently selected tertiary category
class SelectedTertiaryCategoryNotifier extends StateNotifier<String?> {
  SelectedTertiaryCategoryNotifier() : super(null);

  void selectTertiaryCategory(String? categoryName) {
    state = categoryName;
  }

  void clearSelection() {
    state = null;
  }
}

/// Navigation Search State - holds search state for navigation items
class NavigationSearchState {
  final String query;
  final List<CatalogItem> results;
  final bool isLoading;
  final String? selectedPrimaryCategory;

  const NavigationSearchState({
    this.query = '',
    this.results = const [],
    this.isLoading = false,
    this.selectedPrimaryCategory,
  });

  NavigationSearchState copyWith({
    String? query,
    List<CatalogItem>? results,
    bool? isLoading,
    String? selectedPrimaryCategory,
  }) {
    return NavigationSearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      selectedPrimaryCategory:
          selectedPrimaryCategory ?? this.selectedPrimaryCategory,
    );
  }
}

/// Navigation Search Notifier - manages navigation search functionality
class NavigationSearchNotifier extends StateNotifier<NavigationSearchState> {
  NavigationSearchNotifier() : super(const NavigationSearchState());

  Future<void> search(String query, {String? primaryCategory}) async {
    if (query.isEmpty) {
      state = state.copyWith(query: query, results: []);
      return;
    }

    state = state.copyWith(isLoading: true, query: query);

    try {
      final results = await NavigationService.searchNavigationItems(
        query,
        primaryCategory: primaryCategory,
      );

      state = state.copyWith(
        results: results,
        isLoading: false,
        selectedPrimaryCategory: primaryCategory,
      );
    } catch (e) {
      state = state.copyWith(
        results: [],
        isLoading: false,
        selectedPrimaryCategory: primaryCategory,
      );
    }
  }

  void clearSearch() {
    state = const NavigationSearchState();
  }
}

/// Navigation Filter Notifier - manages navigation item filtering
class NavigationFilterNotifier extends StateNotifier<List<String>> {
  NavigationFilterNotifier() : super([]);

  void addFilter(String categoryId) {
    if (!state.contains(categoryId)) {
      state = [...state, categoryId];
    }
  }

  void removeFilter(String categoryId) {
    state = state.where((id) => id != categoryId).toList();
  }

  void toggleFilter(String categoryId) {
    if (state.contains(categoryId)) {
      removeFilter(categoryId);
    } else {
      addFilter(categoryId);
    }
  }

  void clearFilters() {
    state = [];
  }

  bool isFilterActive(String categoryId) {
    return state.contains(categoryId);
  }
}

/// Selected Category Notifier - manages the currently selected category name (legacy compatibility)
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
    state =
        brands.asMap().entries.map((entry) {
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
    return state
        .firstWhere(
          (brand) => brand.isSelected,
          orElse:
              () =>
                  state.isNotEmpty
                      ? state.first
                      : CatalogItem(
                        id: 'habesha-kemis',
                        name: CatalogTaxonomy.primaryCategories.first,
                        categoryType: 'brand',
                      ),
        )
        .name;
  }
}

/// Legacy Category Notifier - for backward compatibility
class CategoryNotifier extends StateNotifier<List<CatalogItem>> {
  final String brandName;

  CategoryNotifier(this.brandName) : super([]);

  void initializeCategories(List<CatalogItem> categories) {
    state =
        categories.asMap().entries.map((entry) {
          int index = entry.key;
          var category = entry.value;
          return category.copyWith(
            isSelected: index == 0,
          ); // First category selected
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
    final index = state.indexWhere(
      (cat) => cat.name.toUpperCase() == categoryName.toUpperCase(),
    );
    if (index != -1) {
      selectCategory(index);
    }
  }

  Future<void> refreshCategories() async {
    final categories = await NavigationService.getSecondaryCategories(
      brandName,
    );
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
      final results = await NavigationService.searchNavigationItems(
        query,
        primaryCategory: brand,
      );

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
final shopLatestFilterProvider =
    StateNotifierProvider<CategoryNotifier, List<CatalogItem>>((ref) {
      return CategoryNotifier(
        CatalogTaxonomy.primaryCategories.first,
      );
    });

/// Helper provider to get highlighted categories
final highlightedCategoriesProvider = FutureProvider<List<CatalogItem>>((
  ref,
) async {
  final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
  final categories = await NavigationService.getSecondaryCategories(
    selectedPrimaryCategory,
  );
  return categories.where((cat) => cat.isHighlighted).toList();
});
