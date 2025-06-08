import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/navigation_models.dart';
import '../services/navigation_service.dart';

/// Navigation data provider - fetches complete navigation structure
final navigationProvider = FutureProvider<NavigationData>((ref) async {
  final response = await NavigationService.getCompleteNavigation();
  return response.data;
});

/// Selected brand provider - manages brand selection state
final selectedBrandProvider = StateNotifierProvider<SelectedBrandNotifier, String>((ref) {
  return SelectedBrandNotifier();
});

/// Brands list provider - provides list of available brands
final brandsProvider = Provider<List<Brand>>((ref) {
  final navigationAsync = ref.watch(navigationProvider);
  return navigationAsync.when(
    data: (navigationData) => navigationData.getBrandsList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Secondary categories provider for selected brand
final selectedBrandCategoriesProvider = Provider<List<SecondaryCategory>>((ref) {
  final navigationAsync = ref.watch(navigationProvider);
  final selectedBrand = ref.watch(selectedBrandProvider);
  
  return navigationAsync.when(
    data: (navigationData) => navigationData.getSecondaryCategories(selectedBrand),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Search provider for navigation search functionality
final navigationSearchProvider = StateNotifierProvider<NavigationSearchNotifier, NavigationSearchState>((ref) {
  return NavigationSearchNotifier();
});

/// Selected brand notifier - manages the currently selected brand
class SelectedBrandNotifier extends StateNotifier<String> {
  SelectedBrandNotifier() : super('women'); // Default to women
  
  void selectBrand(String brandCategory) {
    state = brandCategory;
  }
}

/// Navigation search state
class NavigationSearchState {
  final List<SearchResult> results;
  final bool isLoading;
  final String? error;
  final String query;

  NavigationSearchState({
    this.results = const [],
    this.isLoading = false,
    this.error,
    this.query = '',
  });

  NavigationSearchState copyWith({
    List<SearchResult>? results,
    bool? isLoading,
    String? error,
    String? query,
  }) {
    return NavigationSearchState(
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      query: query ?? this.query,
    );
  }
}

/// Navigation search notifier
class NavigationSearchNotifier extends StateNotifier<NavigationSearchState> {
  NavigationSearchNotifier() : super(NavigationSearchState());

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = NavigationSearchState();
      return;
    }

    state = state.copyWith(isLoading: true, query: query, error: null);

    try {
      final results = await NavigationService.searchNavigation(query);
      state = state.copyWith(
        results: results,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
        isLoading: false,
      );
    }
  }

  void clearSearch() {
    state = NavigationSearchState();
  }
}

/// Legacy navigation provider that manages navigation state and API calls
/// Integrates with the backend navigation service for hierarchical navigation
class LegacyNavigationProvider extends ChangeNotifier {
  // Navigation data
  NavigationData? _navigationData;
  List<Brand> _brands = [];
  Brand? _selectedBrand;
  List<SecondaryCategory> _selectedBrandCategories = [];
  List<SearchResult> _searchResults = [];
  
  // State management
  bool _isLoading = false;
  String? _error;
  
  // Getters
  NavigationData? get navigationData => _navigationData;
  List<Brand> get brands => _brands;
  Brand? get selectedBrand => _selectedBrand;
  List<SecondaryCategory> get selectedBrandCategories => _selectedBrandCategories;
  List<SearchResult> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  /// Initialize navigation provider by fetching brands
  Future<void> initialize() async {
    await fetchBrands();
  }
  
  /// Fetch complete navigation structure from backend
  Future<void> fetchCompleteNavigation() async {
    _setLoading(true);
    _clearError();
    
    try {
      final response = await NavigationService.getCompleteNavigation();
      _navigationData = response.data;
      _brands = response.data.getBrandsList();
      
      // Set first brand as selected if none selected
      if (_selectedBrand == null && _brands.isNotEmpty) {
        await selectBrand(_brands.first.category);
      }
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch navigation: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  /// Fetch brands from backend
  Future<void> fetchBrands() async {
    _setLoading(true);
    _clearError();
    
    try {
      _brands = await NavigationService.getBrands();
      
      // Set first brand as selected if none selected
      if (_selectedBrand == null && _brands.isNotEmpty) {
        await selectBrand(_brands.first.category);
      }
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch brands: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  /// Select a brand and fetch its categories
  Future<void> selectBrand(String brandCategory) async {
    try {
      // Find the brand
      final brand = _brands.where((b) => b.category == brandCategory).firstOrNull;
      if (brand == null) return;
      
      _selectedBrand = brand;
      
      // Fetch categories for this brand
      final brandNavigation = await NavigationService.getPrimaryCategory(brandCategory);
      _selectedBrandCategories = brandNavigation.secondaryCategories;
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to select brand: ${e.toString()}');
    }
  }
  
  /// Get brand navigation data
  BrandNavigation? getBrandNavigation(String brandCategory) {
    return _navigationData?.getBrandNavigation(brandCategory);
  }
  
  /// Get secondary categories for selected brand
  List<SecondaryCategory> getSelectedBrandCategories() {
    return _selectedBrandCategories;
  }
  
  /// Search navigation items
  Future<void> searchNavigation(String query, {String? brand, int limit = 20}) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }
    
    _setLoading(true);
    _clearError();
    
    try {
      _searchResults = await NavigationService.searchNavigation(
        query,
        brand: brand,
        limit: limit,
      );
      notifyListeners();
    } catch (e) {
      _setError('Search failed: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  /// Clear search results
  void clearSearchResults() {
    _searchResults = [];
    notifyListeners();
  }
  
  /// Get secondary category by name from selected brand
  SecondaryCategory? getSecondaryCategory(String categoryName) {
    return _selectedBrandCategories
        .where((cat) => cat.name.toLowerCase() == categoryName.toLowerCase())
        .firstOrNull;
  }
  
  /// Get all tertiary categories for a secondary category
  List<TertiaryCategory> getTertiaryCategories(String secondaryCategoryName) {
    final secondaryCategory = getSecondaryCategory(secondaryCategoryName);
    return secondaryCategory?.getAllTertiaryCategories() ?? [];
  }
  
  /// Get tertiary categories by section within a secondary category
  List<TertiaryCategory> getTertiaryCategoriesBySection(
    String secondaryCategoryName,
    String sectionName,
  ) {
    final secondaryCategory = getSecondaryCategory(secondaryCategoryName);
    return secondaryCategory?.getTertiaryCategoriesBySection(sectionName) ?? [];
  }
  
  /// Refresh all navigation data
  Future<void> refresh() async {
    NavigationService.clearCache();
    await fetchCompleteNavigation();
  }
  
  /// Check if navigation service is available
  Future<bool> checkServiceAvailability() async {
    try {
      return await NavigationService.isServiceAvailable();
    } catch (e) {
      return false;
    }
  }
  
  // Private helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String error) {
    _error = error;
    notifyListeners();
  }
  
  void _clearError() {
    _error = null;
  }
}
