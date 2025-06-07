import 'package:flutter/foundation.dart';
import '../models/navigation_models.dart';
import '../services/navigation_service.dart';

/// Provider for managing navigation state and data
class NavigationProvider with ChangeNotifier {
  // Navigation data
  NavigationResponse? _navigationData;
  List<Brand> _brands = [];
  Brand? _selectedBrand;
  
  // Loading states
  bool _isLoading = false;
  bool _isBrandsLoading = false;
  bool _isSearching = false;
  
  // Error states
  String? _error;
  String? _brandsError;
  String? _searchError;
  
  // Search
  List<SearchResult> _searchResults = [];
  String _searchQuery = '';
  
  // Cache status
  bool _isCacheValid = false;
  int? _cacheAge;

  // Getters
  NavigationResponse? get navigationData => _navigationData;
  List<Brand> get brands => _brands;
  Brand? get selectedBrand => _selectedBrand;
  bool get isLoading => _isLoading;
  bool get isBrandsLoading => _isBrandsLoading;
  bool get isSearching => _isSearching;
  String? get error => _error;
  String? get brandsError => _brandsError;
  String? get searchError => _searchError;
  List<SearchResult> get searchResults => _searchResults;
  String get searchQuery => _searchQuery;
  bool get isCacheValid => _isCacheValid;
  int? get cacheAge => _cacheAge;

  /// Initialize navigation data
  Future<void> initialize() async {
    await Future.wait([
      fetchCompleteNavigation(),
      fetchBrands(),
    ]);
  }

  /// Fetch complete navigation structure
  Future<void> fetchCompleteNavigation() async {
    if (_isLoading) return;
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _navigationData = await NavigationService.getCompleteNavigation();
      _updateCacheStatus();
      _error = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error fetching navigation: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch all brands
  Future<void> fetchBrands() async {
    if (_isBrandsLoading) return;
    
    _isBrandsLoading = true;
    _brandsError = null;
    notifyListeners();

    try {
      // If we have navigation data, extract brands from it
      if (_navigationData != null) {
        _brands = _navigationData!.data.getBrandsList();
      } else {
        // Fallback to brands endpoint
        _brands = await NavigationService.getBrands();
      }
      _brandsError = null;
    } catch (e) {
      _brandsError = e.toString();
      debugPrint('Error fetching brands: $e');
    } finally {
      _isBrandsLoading = false;
      notifyListeners();
    }
  }

  /// Select a brand
  void selectBrand(String brandCategory) {
    _selectedBrand = _brands.firstWhere(
      (brand) => brand.category == brandCategory,
      orElse: () => _brands.isNotEmpty ? _brands.first : Brand(
        category: brandCategory,
        name: brandCategory,
        displayName: brandCategory.toUpperCase(),
        isSelected: true,
      ),
    );
    
    // Update brands list to reflect selection
    _brands = _brands.map((brand) => brand.copyWith(
      isSelected: brand.category == brandCategory,
    )).toList();
    
    notifyListeners();
  }

  /// Get navigation for a specific brand
  BrandNavigation? getBrandNavigation(String brandCategory) {
    if (_navigationData == null) return null;
    return _navigationData!.data.brands[brandCategory];
  }

  /// Get secondary categories for the selected brand
  List<SecondaryCategory> getSelectedBrandCategories() {
    if (_selectedBrand == null) return [];
    final brandNav = getBrandNavigation(_selectedBrand!.category);
    return brandNav?.secondaryCategories ?? [];
  }

  /// Search navigation items
  Future<void> searchNavigation(String query, {String? brand, int limit = 10}) async {
    if (_isSearching) return;
    
    _searchQuery = query;
    _isSearching = true;
    _searchError = null;
    notifyListeners();

    try {
      _searchResults = await NavigationService.searchNavigation(
        query,
        brand: brand,
        limit: limit,
      );
      _searchError = null;
    } catch (e) {
      _searchError = e.toString();
      debugPrint('Error searching navigation: $e');
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  /// Clear search results
  void clearSearch() {
    _searchResults = [];
    _searchQuery = '';
    _searchError = null;
    notifyListeners();
  }

  /// Refresh navigation data
  Future<void> refresh() async {
    NavigationService.clearCache();
    await fetchCompleteNavigation();
  }

  /// Update cache status
  void _updateCacheStatus() {
    _isCacheValid = NavigationService.isCacheValid;
    _cacheAge = NavigationService.cacheAgeMinutes;
  }

  /// Get formatted cache age
  String get formattedCacheAge {
    if (_cacheAge == null) return 'No cache';
    if (_cacheAge! < 1) return 'Just now';
    if (_cacheAge! < 60) return '${_cacheAge}m ago';
    final hours = _cacheAge! ~/ 60;
    final minutes = _cacheAge! % 60;
    return '${hours}h ${minutes}m ago';
  }

  /// Check if brand has specific category
  bool brandHasCategory(String brandCategory, String categoryName) {
    final brandNav = getBrandNavigation(brandCategory);
    if (brandNav == null) return false;
    
    return brandNav.secondaryCategories.any(
      (category) => category.name.toLowerCase() == categoryName.toLowerCase(),
    );
  }

  /// Get specific secondary category
  SecondaryCategory? getSecondaryCategory(String brandCategory, String categoryName) {
    final brandNav = getBrandNavigation(brandCategory);
    if (brandNav == null) return null;
    
    try {
      return brandNav.secondaryCategories.firstWhere(
        (category) => category.name.toLowerCase() == categoryName.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Get category sections (tertiary categories grouped by section)
  List<CategorySection> getCategorySections(String brandCategory, String categoryName) {
    final category = getSecondaryCategory(brandCategory, categoryName);
    return category?.sections ?? [];
  }
}
