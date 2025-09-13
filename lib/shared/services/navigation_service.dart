import '../models/navigation_model.dart';
import '../../core/services/api/api_service.dart';

/// Navigation Service for store navigation
/// Handles API calls to fetch hierarchical navigation data from server
/// Aligned with backend navigationUtils.js terminology and structure
class NavigationService {
  static final ApiService _apiService = ApiService();
  // Simplified 2-level category structure for better UX
  static const Map<String, Map<String, dynamic>> _simplifiedCategories = {
    'traditional-wear': {
      'name': 'Traditional Wear',
      'description': 'Habesha Kemis and cultural clothing',
      'subcategories': [
        {'id': 'habesha-kemis', 'name': 'Habesha Kemis', 'description': 'Traditional Ethiopian dresses'},
        {'id': 'traditional-dresses', 'name': 'Traditional Dresses', 'description': 'Cultural ceremony wear'},
        {'id': 'cultural-accessories', 'name': 'Cultural Accessories', 'description': 'Traditional jewelry and accessories'},
        {'id': 'ceremonial-wear', 'name': 'Ceremonial Wear', 'description': 'Special occasion traditional clothing'},
        {'id': 'cultural-fabrics', 'name': 'Cultural Fabrics', 'description': 'Traditional textiles and materials'}
      ]
    },
    'contemporary-fashion': {
      'name': 'Contemporary Fashion',
      'description': 'Modern clothing and accessories',
      'subcategories': [
        {'id': 'dresses', 'name': 'Dresses', 'description': 'Modern casual and formal dresses'},
        {'id': 'tops-blouses', 'name': 'Tops & Blouses', 'description': 'Shirts, blouses, and tops'},
        {'id': 'bottoms', 'name': 'Bottoms', 'description': 'Pants, skirts, and shorts'},
        {'id': 'outerwear', 'name': 'Outerwear', 'description': 'Jackets, coats, and cardigans'},
        {'id': 'matching-sets', 'name': 'Matching Sets', 'description': 'Coordinated outfit sets'}
      ]
    },
    'luxury-collection': {
      'name': 'Luxury Collection',
      'description': 'Premium and designer pieces',
      'subcategories': [
        {'id': 'evening-wear', 'name': 'Evening Wear', 'description': 'Formal and evening dresses'},
        {'id': 'formal-dresses', 'name': 'Formal Dresses', 'description': 'Business and cocktail attire'},
        {'id': 'luxury-accessories', 'name': 'Luxury Accessories', 'description': 'Designer bags, shoes, and accessories'},
        {'id': 'designer-collaborations', 'name': 'Designer Collaborations', 'description': 'Limited edition designer pieces'},
        {'id': 'premium-fabrics', 'name': 'Premium Fabrics', 'description': 'High-quality materials and textiles'}
      ]
    },
    'accessories': {
      'name': 'Accessories',
      'description': 'Jewelry, bags, and styling accessories',
      'subcategories': [
        {'id': 'jewelry', 'name': 'Jewelry', 'description': 'Necklaces, earrings, bracelets, and rings'},
        {'id': 'bags-purses', 'name': 'Bags & Purses', 'description': 'Handbags, clutches, and purses'},
        {'id': 'scarves-wraps', 'name': 'Scarves & Wraps', 'description': 'Fashion scarves and wraps'},
        {'id': 'hair-accessories', 'name': 'Hair Accessories', 'description': 'Hair clips, bands, and styling accessories'},
        {'id': 'shoes', 'name': 'Shoes', 'description': 'Footwear for all occasions'}
      ]
    }
  };

  // Legacy fallback mappings for backward compatibility
  static const Map<String, String> _fallbackPrimaryCategoryMappings = {
    'HABESHA KEMIS': 'traditional-wear',
    'CHIFFON': 'contemporary-fashion',
    'LEATHER': 'luxury-collection',
    'JEWELLERY': 'accessories',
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
  /// Get all available primary categories - using simplified structure
  static Future<List<String>> getAllPrimaryCategories() async {
    if (_cachedBrands != null && _isCacheValid()) {
      return _cachedBrands!;
    }

    try {
      // Try to get from server first
      final brands = await _apiService.getBrands();
      _cachedBrands = brands;
      _lastFetched = DateTime.now();
      return brands;
    } catch (e) {
      // Use simplified category structure as fallback
      final categories = _simplifiedCategories.keys.toList();
      _cachedBrands = categories;
      _lastFetched = DateTime.now();
      return categories;
    }
  }  /// Get secondary categories for a primary category - simplified structure
  static Future<List<CatalogItem>> getSecondaryCategories(String primaryCategory) async {
    try {
      // Try server first
      final navigationData = await _apiService.getPrimaryCategoryNavigation(primaryCategory);
      
      final primaryCategoryData = navigationData['primaryCategory'] as Map<String, dynamic>?;
      if (primaryCategoryData != null) {
        final secondaryCategories = primaryCategoryData['secondaryCategories'] as List<dynamic>? ?? [];
        
        return secondaryCategories.map((categoryData) {
          final category = categoryData as Map<String, dynamic>;
          return _createCatalogItemFromServer(category, primaryCategory);
        }).toList();
      }
    } catch (e) {
      // Server failed, use simplified structure
    }

    // Use simplified category structure
    final categoryData = _simplifiedCategories[primaryCategory];
    if (categoryData == null) {
      // Try fallback mapping for legacy categories
      final mappedCategory = _fallbackPrimaryCategoryMappings.entries
          .firstWhere((entry) => entry.key.toLowerCase() == primaryCategory.toLowerCase(), 
                     orElse: () => MapEntry('', ''))
          .value;
      
      if (mappedCategory.isNotEmpty) {
        final fallbackData = _simplifiedCategories[mappedCategory];
        if (fallbackData != null) {
          return _createSimplifiedCatalogItems(fallbackData, mappedCategory);
        }
      }
      return [];
    }

    return _createSimplifiedCatalogItems(categoryData, primaryCategory);
  }

  /// Create CatalogItems from simplified structure
  static List<CatalogItem> _createSimplifiedCatalogItems(Map<String, dynamic> categoryData, String primaryCategory) {
    final subcategories = categoryData['subcategories'] as List<dynamic>? ?? [];
    
    return subcategories.map((subcat) {
      final subcategory = subcat as Map<String, dynamic>;
      return CatalogItem(
        id: subcategory['id'] ?? '',
        name: subcategory['name'] ?? '',
        brand: primaryCategory,
        categoryType: 'secondary',
        description: subcategory['description'] ?? '',
        metaItems: [], // Simplified - no meta items in new structure
        sections: {}, // Simplified - no sections in new structure
      );
    }).toList();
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
  /// Get specific secondary category structure from server
  static Future<CatalogItem?> getSecondaryCategoryStructure(String primaryCategory, String secondaryCategoryName) async {
    final categories = await getSecondaryCategories(primaryCategory);
    try {
      return categories.firstWhere(
        (cat) => cat.name.toUpperCase() == secondaryCategoryName.toUpperCase(),
      );
    } catch (e) {
      return categories.isNotEmpty ? categories.first : null;
    }
  }

  /// Get navigation data for a specific secondary category using the hierarchical API
  static Future<Map<String, dynamic>?> getSecondaryCategoryNavigationData(
    String primaryCategory, 
    String secondaryCategory
  ) async {
    try {
      return await _apiService.getSecondaryCategoryNavigation(primaryCategory, secondaryCategory);
    } catch (e) {
      // Fallback to general navigation data
      return null;
    }
  }

  /// Get navigation data for a specific tertiary category using the hierarchical API
  static Future<Map<String, dynamic>?> getTertiaryCategoryNavigationData(
    String primaryCategory, 
    String secondaryCategory,
    String tertiaryCategory
  ) async {
    try {
      return await _apiService.getTertiaryCategoryNavigation(primaryCategory, secondaryCategory, tertiaryCategory);
    } catch (e) {
      // Fallback to general navigation data
      return null;
    }
  }
  /// Get tertiary categories - simplified to return empty list (no longer used in 2-level structure)
  static Future<List<CatalogItem>> getTertiaryCategoriesFromAPI(
    String primaryCategory, 
    String secondaryCategory
  ) async {
    // In simplified 2-level structure, we no longer use tertiary categories
    // Return empty list for backward compatibility
    return [];
  }

  /// Legacy method to get tertiary categories - returns empty for simplified structure
  static Future<List<CatalogItem>> getTertiaryCategoriesLegacy(String primaryCategory, String secondaryCategoryName) async {
    // In simplified 2-level structure, we no longer use tertiary categories
    return [];
  }

  /// Get all tertiary categories - returns empty for simplified structure
  static Future<List<CatalogItem>> getTertiaryCategories(String primaryCategory, String secondaryCategoryName) async {
    // In simplified 2-level structure, we no longer use tertiary categories
    return [];
  }

  /// Get flat list of all secondary categories from simplified structure
  static Future<List<CatalogItem>> getFlatNavigationList(String primaryCategory) async {
    final categories = await getSecondaryCategories(primaryCategory);
    
    // In simplified 2-level structure, only return secondary categories
    return categories;
  }

  /// Get complete navigation breadcrumb for a specific path
  static Future<List<Map<String, String>>> getNavigationBreadcrumb(
    String primaryCategory, 
    String? secondaryCategory, 
    String? tertiaryCategory
  ) async {
    List<Map<String, String>> breadcrumb = [];
    
    // Add primary category
    breadcrumb.add({
      'name': primaryCategory.toUpperCase(),
      'path': '/$primaryCategory',
      'level': 'primary'
    });
    
    if (secondaryCategory != null) {
      breadcrumb.add({
        'name': secondaryCategory.toUpperCase(),
        'path': '/$primaryCategory/$secondaryCategory',
        'level': 'secondary'
      });
      
      if (tertiaryCategory != null) {
        breadcrumb.add({
          'name': tertiaryCategory.toUpperCase(),
          'path': '/$primaryCategory/$secondaryCategory/$tertiaryCategory',
          'level': 'tertiary'
        });
      }
    }
    
    return breadcrumb;
  }

  /// Get sitemap data from API
  static Future<List<Map<String, dynamic>>> getSitemap() async {
    try {
      return await _apiService.getSitemap();
    } catch (e) {
      // Generate basic sitemap from navigation data if API fails
      final navigationData = await _getNavigationData();
      final brands = navigationData['brands'] as Map<String, dynamic>? ?? {};
      
      List<Map<String, dynamic>> sitemap = [];
      
      brands.forEach((brandKey, brandData) {
        sitemap.add({
          'url': '/$brandKey',
          'changefreq': 'weekly',
          'priority': 0.8,
          'lastmod': DateTime.now().toIso8601String()
        });
        
        final primaryCategoryData = brandData['primaryCategory'] as Map<String, dynamic>?;
        final secondaryCategories = primaryCategoryData?['secondaryCategories'] as List<dynamic>? ?? [];
        
        for (var categoryData in secondaryCategories) {
          final category = categoryData as Map<String, dynamic>;
          final slug = category['slug'] ?? category['name'];
          
          sitemap.add({
            'url': '/$brandKey/$slug',
            'changefreq': 'weekly',
            'priority': 0.6,
            'lastmod': DateTime.now().toIso8601String()
          });
        }
      });
      
      return sitemap;
    }
  }

  /// Get all primary categories as CatalogItem list
  static Future<List<CatalogItem>> getPrimaryCategories() async {
    return await getPrimaryCategoryNavigationItems();
  }
  /// Get sections for a specific primary category and secondary category from server
  static Future<List<CatalogItem>> getSectionsForSecondaryCategory(String primaryCategory, String secondaryCategoryName) async {
    final category = await getSecondaryCategoryStructure(primaryCategory, secondaryCategoryName);
    if (category == null) return [];

    List<CatalogItem> sections = [];

    // Add section items - simplified to avoid deprecated method
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        // Create section item directly without deprecated factory
        sections.add(CatalogItem(
          id: '${primaryCategory}_${secondaryCategoryName}_${sectionName}_$item',
          name: item,
          isSelected: false,
          categoryType: 'section', // Legacy type for backward compatibility
          description: 'Section: $sectionName',
          parent: {
            'primary': primaryCategory,
            'secondary': secondaryCategoryName,
            'section': sectionName,
          },
        ));
      }
    });

    return sections;
  }  /// Get primary category navigation items - simplified structure
  static Future<List<CatalogItem>> getPrimaryCategoryNavigationItems() async {
    final primaryCategories = await getAllPrimaryCategories();
    
    return primaryCategories.asMap().entries.map((entry) {
      int index = entry.key;
      String categoryKey = entry.value;
      
      // Get display name from simplified structure
      final categoryData = _simplifiedCategories[categoryKey];
      final displayName = categoryData?['name'] ?? categoryKey.replaceAll('-', ' ').toUpperCase();
      
      return CatalogItem(
        id: categoryKey,
        name: displayName,
        isSelected: index == 0, // First primary category is selected by default
        categoryType: 'primary',
        description: categoryData?['description'] ?? '',
      );
    }).toList();
  }
  /// Search navigation items by name from server
  static Future<List<CatalogItem>> searchNavigationItems(String query, {String? primaryCategory}) async {
    if (query.isEmpty) return [];

    try {
      final searchResults = await _apiService.searchNavigation(query, brand: primaryCategory);
      
      return searchResults.map((result) {
        return CatalogItem(
          id: result['slug'] ?? result['name'] ?? '',
          name: result['displayName'] ?? result['name'] ?? '',
          brand: primaryCategory ?? result['brand'] ?? '',
          categoryType: result['type'] ?? 'search_result',
        );
      }).toList();
    } catch (e) {
      // Fallback: search in cached data if available
      if (_cachedNavigationData != null) {
        return _searchInCachedData(query, primaryCategory);
      }
      return [];
    }
  }
  /// Fallback search in cached data
  static List<CatalogItem> _searchInCachedData(String query, String? primaryCategory) {
    final searchQuery = query.toLowerCase();
    List<CatalogItem> results = [];
    
    final brands = _cachedNavigationData?['brands'] as Map<String, dynamic>? ?? {};
    
    brands.forEach((brandKey, brandData) {
      if (primaryCategory != null && !brandKey.toLowerCase().contains(primaryCategory.toLowerCase())) {
        return; // Skip if specific primary category requested and doesn't match
      }
      
      final primaryCategoryData = brandData['primaryCategory'] as Map<String, dynamic>?;
      final secondaryCategories = primaryCategoryData?['secondaryCategories'] as List<dynamic>? ?? [];
      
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
  /// Check if secondary category should be highlighted
  static bool shouldHighlightSecondaryCategory(String secondaryCategoryName) {
    const highlightedCategories = ['SALE', 'NEW IN', 'SWIM', 'JEWELLERY'];
    return highlightedCategories.contains(secondaryCategoryName.toUpperCase());
  }

  /// Get highlight color for special secondary categories
  static String? getHighlightColor(String secondaryCategoryName) {
    switch (secondaryCategoryName.toUpperCase()) {
      case 'SALE':
        return '#FF0000'; // Red
      case 'NEW IN':
        return '#FF8C00'; // Orange
      case 'SWIM':
        return '#0080FF'; // Blue
      case 'JEWELLERY':
        return '#800080'; // Purple
      default:
        return null;
    }
  }
}
