import '../models/navigation_model.dart';
import '../../core/services/api/api_service.dart';

/// Catalog Service for store navigation
/// Handles API calls to fetch navigation data from server
class CatalogService {
  static final ApiService _apiService = ApiService();
  
  // Fallback brand mappings (used when server is unavailable)
  static const Map<String, String> _fallbackBrandMappings = {
    'WOMEN': 'women',
    'MEN': 'men',
    'KIDS': 'kids',
    'BEAUTY': 'beauty',
    'PLUS+CURVE': 'women', // Uses same categories as women
  };

  // Cache for navigation data
  static Map<String, dynamic>? _cachedNavigationData;
  static List<String>? _cachedBrands;
  static DateTime? _lastFetched;
  static const Duration _cacheExpiration = Duration(hours: 1);

  /// Check if cached data is still valid
  static bool _isCacheValid() {
    if (_lastFetched == null) return false;
    return DateTime.now().difference(_lastFetched!) < _cacheExpiration;
  }

  /// Get navigation data from server or cache
  static Future<Map<String, dynamic>> _getNavigationData() async {
    if (_cachedNavigationData != null && _isCacheValid()) {
      return _cachedNavigationData!;
    }

    try {
      final navigationData = await _apiService.getNavigationStructure();
      _cachedNavigationData = navigationData;
      _lastFetched = DateTime.now();
      return navigationData;
    } catch (e) {
      // If server fails and we have cached data, use it even if expired
      if (_cachedNavigationData != null) {
        return _cachedNavigationData!;
      }
      // If no cached data, return empty structure
      return {'brands': {}};
    }
  }

  /// Get all available brands from server
  static Future<List<String>> getAllBrands() async {
    if (_cachedBrands != null && _isCacheValid()) {
      return _cachedBrands!;
    }

    try {
      final brands = await _apiService.getBrands();
      _cachedBrands = brands;
      _lastFetched = DateTime.now();
      return brands;
    } catch (e) {
      // Fallback to cached data or default brands
      if (_cachedBrands != null) {
        return _cachedBrands!;
      }
      return _fallbackBrandMappings.keys.toList();
    }
  }

  /// Get main categories for a brand from server
  static Future<List<CatalogItem>> getCategoriesForBrand(String brand) async {
    try {
      final navigationData = await _getNavigationData();
      final brands = navigationData['brands'] as Map<String, dynamic>? ?? {};
      
      // Find the brand data (handle case variations)
      final brandKey = _findBrandKey(brands, brand);
      if (brandKey == null) return [];

      final brandData = brands[brandKey] as Map<String, dynamic>?;
      if (brandData == null) return [];

      final primaryCategory = brandData['primaryCategory'] as Map<String, dynamic>?;
      if (primaryCategory == null) return [];

      final secondaryCategories = primaryCategory['secondaryCategories'] as List<dynamic>? ?? [];
      
      return secondaryCategories.map((categoryData) {
        final category = categoryData as Map<String, dynamic>;
        return _createCatalogItemFromServer(category, brand);
      }).toList();
    } catch (e) {
      // Return empty list on error
      return [];
    }
  }

  /// Find brand key in server data (case-insensitive)
  static String? _findBrandKey(Map<String, dynamic> brands, String brand) {
    final normalizedBrand = brand.toLowerCase().replaceAll('+', '-');
    
    for (String key in brands.keys) {
      if (key.toLowerCase() == normalizedBrand) {
        return key;
      }
    }
    
    // Try fallback mapping
    final fallbackKey = _fallbackBrandMappings[brand.toUpperCase()];
    if (fallbackKey != null && brands.containsKey(fallbackKey)) {
      return fallbackKey;
    }
    
    return null;
  }

  /// Create CatalogItem from server data
  static CatalogItem _createCatalogItemFromServer(Map<String, dynamic> categoryData, String brand) {
    final name = categoryData['displayName'] ?? categoryData['name'] ?? '';
    final metaItems = List<String>.from(categoryData['metaItems'] ?? []);
    
    // Parse sections
    final sectionsData = categoryData['sections'] as List<dynamic>? ?? [];
    final sections = <String, List<String>>{};
    
    for (var sectionData in sectionsData) {
      final section = sectionData as Map<String, dynamic>;
      final sectionName = section['name'] ?? '';
      final tertiaryCategories = section['tertiaryCategories'] as List<dynamic>? ?? [];      sections[sectionName] = tertiaryCategories.map((item) {
        if (item is Map<String, dynamic>) {
          return item['displayName'] ?? item['name'] ?? '';
        }
        return item.toString();
      }).toList().cast<String>();
    }

    return CatalogItem(
      id: categoryData['slug'] ?? name.toLowerCase().replaceAll(' ', '-'),
      name: name,
      brand: brand,
      categoryType: 'main',
      metaItems: metaItems,
      sections: sections,
    );
  }

  /// Get specific category structure from server
  static Future<CatalogItem?> getCategoryStructure(String brand, String categoryName) async {
    final categories = await getCategoriesForBrand(brand);
    try {
      return categories.firstWhere(
        (cat) => cat.name.toUpperCase() == categoryName.toUpperCase(),
      );
    } catch (e) {
      return categories.isNotEmpty ? categories.first : null;
    }
  }

  /// Get all subcategories for a category (flattened) from server
  static Future<List<CatalogItem>> getSubcategories(String brand, String categoryName) async {
    final category = await getCategoryStructure(brand, categoryName);
    if (category == null) return [];

    List<CatalogItem> subcategories = [];

    // Add meta items
    for (String metaItem in category.metaItems) {
      subcategories.add(CatalogItem.fromMetaItem(metaItem, categoryName, brand));
    }

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        subcategories.add(CatalogItem.fromSectionItem(item, categoryName, sectionName, brand));
      }
    });

    return subcategories;
  }  /// Get flat list of all categories and subcategories from server
  static Future<List<CatalogItem>> getFlatCategoriesList(String brand) async {
    final categories = await getCategoriesForBrand(brand);
    List<CatalogItem> flatList = [];

    // Add main categories
    flatList.addAll(categories);

    // Add all subcategories
    for (CatalogItem category in categories) {
      final subcategories = await getSubcategories(brand, category.name);
      flatList.addAll(subcategories);
    }

    return flatList;
  }
  /// Get all brands as CatalogItem list
  static Future<List<CatalogItem>> getBrands() async {
    return await getBrandNavigationCategories();
  }

  /// Get sections for a specific brand and category from server
  static Future<List<CatalogItem>> getSectionsForCategory(String brand, String categoryName) async {
    final category = await getCategoryStructure(brand, categoryName);
    if (category == null) return [];

    List<CatalogItem> sections = [];

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        sections.add(CatalogItem.fromSectionItem(item, categoryName, sectionName, brand));
      }
    });

    return sections;
  }
  /// Get brand categories for navigation from server
  static Future<List<CatalogItem>> getBrandNavigationCategories() async {
    final brands = await getAllBrands();
    
    return brands.asMap().entries.map((entry) {
      int index = entry.key;
      String brand = entry.value;
      
      return CatalogItem(
        id: brand.toLowerCase().replaceAll('+', '_').replaceAll(' ', '_'),
        name: brand.toUpperCase(),
        isSelected: index == 0, // First brand is selected by default
        categoryType: 'brand',
      );
    }).toList();
  }

  /// Search categories by name from server
  static Future<List<CatalogItem>> searchCategories(String query, {String? brand}) async {
    if (query.isEmpty) return [];

    try {
      final searchResults = await _apiService.searchNavigation(query, brand: brand);
      
      return searchResults.map((result) {
        return CatalogItem(
          id: result['slug'] ?? result['name'] ?? '',
          name: result['displayName'] ?? result['name'] ?? '',
          brand: brand ?? result['brand'] ?? '',
          categoryType: result['type'] ?? 'search_result',
        );
      }).toList();
    } catch (e) {
      // Fallback: search in cached data if available
      if (_cachedNavigationData != null) {
        return _searchInCachedData(query, brand);
      }
      return [];
    }
  }

  /// Fallback search in cached data
  static List<CatalogItem> _searchInCachedData(String query, String? brand) {
    final searchQuery = query.toLowerCase();
    List<CatalogItem> results = [];
    
    final brands = _cachedNavigationData?['brands'] as Map<String, dynamic>? ?? {};
    
    brands.forEach((brandKey, brandData) {
      if (brand != null && !brandKey.toLowerCase().contains(brand.toLowerCase())) {
        return; // Skip if specific brand requested and doesn't match
      }
      
      final primaryCategory = brandData['primaryCategory'] as Map<String, dynamic>?;
      final secondaryCategories = primaryCategory?['secondaryCategories'] as List<dynamic>? ?? [];
      
      for (var categoryData in secondaryCategories) {
        final category = categoryData as Map<String, dynamic>;
        final name = category['displayName'] ?? category['name'] ?? '';
        
        if (name.toLowerCase().contains(searchQuery)) {
          results.add(CatalogItem(
            id: category['slug'] ?? name.toLowerCase().replaceAll(' ', '-'),
            name: name,
            brand: brandKey,
            categoryType: 'search_result',
          ));
        }
      }
    });
    
    return results;
  }

  /// Check if category should be highlighted
  static bool shouldHighlightCategory(String categoryName) {
    const highlightedCategories = ['SALE', 'NOVA DEALS', 'SWIM', 'BEAUTY'];
    return highlightedCategories.contains(categoryName.toUpperCase());
  }

  /// Get highlight color for special categories
  static String? getHighlightColor(String categoryName) {
    switch (categoryName.toUpperCase()) {
      case 'SALE':
        return '#FF0000'; // Red
      case 'NOVA DEALS':
        return '#FF8C00'; // Orange
      case 'SWIM':
        return '#0080FF'; // Blue
      case 'BEAUTY':
        return '#800080'; // Purple
      default:
        return null;
    }
  }
}
