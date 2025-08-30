import '../models/navigation_model.dart';
import '../../core/services/api/api_service.dart';

/// Navigation Service for store navigation
/// Handles API calls to fetch hierarchical navigation data from server
/// Aligned with backend navigationUtils.js terminology and structure
class NavigationService {
  static final ApiService _apiService = ApiService();
  // Fallback primary category mappings (used when server is unavailable)
  static const Map<String, String> _fallbackPrimaryCategoryMappings = {
    'WOMEN': 'women',
    'MEN': 'men',
    'KIDS': 'kids',
    'BEAUTY': 'beauty',
    'CURVE': 'curve',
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

  /// Get all available primary categories from server
  static Future<List<String>> getAllPrimaryCategories() async {
    if (_cachedBrands != null && _isCacheValid()) {
      return _cachedBrands!;
    }

    try {
      final brands = await _apiService.getBrands();
      _cachedBrands = brands;
      _lastFetched = DateTime.now();
      return brands;
    } catch (e) {
      // Fallback to cached data or default primary categories
      if (_cachedBrands != null) {
        return _cachedBrands!;
      }
      return _fallbackPrimaryCategoryMappings.keys.toList();
    }
  }

  /// Get secondary categories for a primary category from server
  static Future<List<CatalogItem>> getSecondaryCategories(
    String primaryCategory,
  ) async {
    try {
      // Use the specific primary category endpoint
      final navigationData = await _apiService.getPrimaryCategoryNavigation(
        primaryCategory,
      );

      final primaryCategoryData =
          navigationData['primaryCategory'] as Map<String, dynamic>?;
      if (primaryCategoryData == null) return [];

      final secondaryCategories =
          primaryCategoryData['secondaryCategories'] as List<dynamic>? ?? [];

      return secondaryCategories.map((categoryData) {
        final category = categoryData as Map<String, dynamic>;
        return _createCatalogItemFromServer(category, primaryCategory);
      }).toList();
    } catch (e) {
      // Fallback to cached data
      try {
        final navigationData = await _getNavigationData();
        final brands = navigationData['brands'] as Map<String, dynamic>? ?? {};

        // Find the primary category data (handle case variations)
        final categoryKey = _findPrimaryCategoryKey(brands, primaryCategory);
        if (categoryKey == null) return [];

        final categoryData = brands[categoryKey] as Map<String, dynamic>?;
        if (categoryData == null) return [];

        final primaryCategoryData =
            categoryData['primaryCategory'] as Map<String, dynamic>?;
        if (primaryCategoryData == null) return [];

        final secondaryCategories =
            primaryCategoryData['secondaryCategories'] as List<dynamic>? ?? [];

        return secondaryCategories.map((categoryData) {
          final category = categoryData as Map<String, dynamic>;
          return _createCatalogItemFromServer(category, primaryCategory);
        }).toList();
      } catch (e) {
        // Return empty list on error
        return [];
      }
    }
  }

  /// Find primary category key in server data (case-insensitive)
  static String? _findPrimaryCategoryKey(
    Map<String, dynamic> categories,
    String primaryCategory,
  ) {
    final normalizedCategory = primaryCategory.toLowerCase().replaceAll(
      '+',
      '-',
    );

    for (String key in categories.keys) {
      if (key.toLowerCase() == normalizedCategory) {
        return key;
      }
    }

    // Try fallback mapping
    final fallbackKey =
        _fallbackPrimaryCategoryMappings[primaryCategory.toUpperCase()];
    if (fallbackKey != null && categories.containsKey(fallbackKey)) {
      return fallbackKey;
    }

    return null;
  }

  /// Create CatalogItem from server data
  static CatalogItem _createCatalogItemFromServer(
    Map<String, dynamic> categoryData,
    String brand,
  ) {
    final name = categoryData['displayName'] ?? categoryData['name'] ?? '';
    final metaItems = List<String>.from(categoryData['metaItems'] ?? []);

    // Parse sections
    final sectionsData = categoryData['sections'] as List<dynamic>? ?? [];
    final sections = <String, List<String>>{};

    for (var sectionData in sectionsData) {
      final section = sectionData as Map<String, dynamic>;
      final sectionName = section['name'] ?? '';
      final tertiaryCategories =
          section['tertiaryCategories'] as List<dynamic>? ?? [];
      sections[sectionName] = tertiaryCategories
          .map((item) {
            if (item is Map<String, dynamic>) {
              return item['displayName'] ?? item['name'] ?? '';
            }
            return item.toString();
          })
          .toList()
          .cast<String>();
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
  static Future<CatalogItem?> getSecondaryCategoryStructure(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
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
    String secondaryCategory,
  ) async {
    try {
      return await _apiService.getSecondaryCategoryNavigation(
        primaryCategory,
        secondaryCategory,
      );
    } catch (e) {
      // Fallback to general navigation data
      return null;
    }
  }

  /// Get navigation data for a specific tertiary category using the hierarchical API
  static Future<Map<String, dynamic>?> getTertiaryCategoryNavigationData(
    String primaryCategory,
    String secondaryCategory,
    String tertiaryCategory,
  ) async {
    try {
      return await _apiService.getTertiaryCategoryNavigation(
        primaryCategory,
        secondaryCategory,
        tertiaryCategory,
      );
    } catch (e) {
      // Fallback to general navigation data
      return null;
    }
  }

  /// Get tertiary categories for a secondary category directly from API
  static Future<List<CatalogItem>> getTertiaryCategoriesFromAPI(
    String primaryCategory,
    String secondaryCategory,
  ) async {
    try {
      final navigationData = await getSecondaryCategoryNavigationData(
        primaryCategory,
        secondaryCategory,
      );
      if (navigationData == null)
        return await getTertiaryCategoriesLegacy(
          primaryCategory,
          secondaryCategory,
        );

      // Extract tertiary categories from the API response
      final tertiaryCategories =
          navigationData['tertiaryCategories'] as List<dynamic>? ?? [];

      return tertiaryCategories.map((categoryData) {
        final category = categoryData as Map<String, dynamic>;
        return CatalogItem(
          id:
              category['slug'] ??
              category['name']?.toString().toLowerCase().replaceAll(' ', '-') ??
              '',
          name: category['displayName'] ?? category['name'] ?? '',
          brand: primaryCategory,
          categoryType: 'tertiary',
          parent: {'primary': primaryCategory, 'secondary': secondaryCategory},
        );
      }).toList();
    } catch (e) {
      // Fallback to existing method
      return await getTertiaryCategoriesLegacy(
        primaryCategory,
        secondaryCategory,
      );
    }
  }

  /// Legacy method to get tertiary categories (for backward compatibility)
  static Future<List<CatalogItem>> getTertiaryCategoriesLegacy(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    final category = await getSecondaryCategoryStructure(
      primaryCategory,
      secondaryCategoryName,
    );
    if (category == null) return [];

    List<CatalogItem> tertiaryCategories = [];

    // Add meta items
    for (String metaItem in category.metaItems) {
      tertiaryCategories.add(
        CatalogItem.fromMetaItem(
          metaItem,
          secondaryCategoryName,
          primaryCategory,
        ),
      );
    }

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        tertiaryCategories.add(
          CatalogItem.fromSectionItem(
            item,
            secondaryCategoryName,
            sectionName,
            primaryCategory,
          ),
        );
      }
    });

    return tertiaryCategories;
  }

  /// Get all tertiary categories for a secondary category (backward compatibility)
  static Future<List<CatalogItem>> getTertiaryCategories(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    return await getTertiaryCategoriesFromAPI(
      primaryCategory,
      secondaryCategoryName,
    );
  }

  /// Get flat list of all secondary and tertiary categories from server
  static Future<List<CatalogItem>> getFlatNavigationList(
    String primaryCategory,
  ) async {
    final categories = await getSecondaryCategories(primaryCategory);
    List<CatalogItem> flatList = [];

    // Add secondary categories
    flatList.addAll(categories);

    // Add all tertiary categories
    for (CatalogItem category in categories) {
      final tertiaryCategories = await getTertiaryCategories(
        primaryCategory,
        category.name,
      );
      flatList.addAll(tertiaryCategories);
    }

    return flatList;
  }

  /// Get complete navigation breadcrumb for a specific path
  static Future<List<Map<String, String>>> getNavigationBreadcrumb(
    String primaryCategory,
    String? secondaryCategory,
    String? tertiaryCategory,
  ) async {
    List<Map<String, String>> breadcrumb = [];

    // Add primary category
    breadcrumb.add({
      'name': primaryCategory.toUpperCase(),
      'path': '/$primaryCategory',
      'level': 'primary',
    });

    if (secondaryCategory != null) {
      breadcrumb.add({
        'name': secondaryCategory.toUpperCase(),
        'path': '/$primaryCategory/$secondaryCategory',
        'level': 'secondary',
      });

      if (tertiaryCategory != null) {
        breadcrumb.add({
          'name': tertiaryCategory.toUpperCase(),
          'path': '/$primaryCategory/$secondaryCategory/$tertiaryCategory',
          'level': 'tertiary',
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
          'lastmod': DateTime.now().toIso8601String(),
        });

        final primaryCategoryData =
            brandData['primaryCategory'] as Map<String, dynamic>?;
        final secondaryCategories =
            primaryCategoryData?['secondaryCategories'] as List<dynamic>? ?? [];

        for (var categoryData in secondaryCategories) {
          final category = categoryData as Map<String, dynamic>;
          final slug = category['slug'] ?? category['name'];

          sitemap.add({
            'url': '/$brandKey/$slug',
            'changefreq': 'weekly',
            'priority': 0.6,
            'lastmod': DateTime.now().toIso8601String(),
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
  static Future<List<CatalogItem>> getSectionsForSecondaryCategory(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    final category = await getSecondaryCategoryStructure(
      primaryCategory,
      secondaryCategoryName,
    );
    if (category == null) return [];

    List<CatalogItem> sections = [];

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        sections.add(
          CatalogItem.fromSectionItem(
            item,
            secondaryCategoryName,
            sectionName,
            primaryCategory,
          ),
        );
      }
    });

    return sections;
  }

  /// Get primary category navigation items
  static Future<List<CatalogItem>> getPrimaryCategoryNavigationItems() async {
    final primaryCategories = await getAllPrimaryCategories();

    return primaryCategories.asMap().entries.map((entry) {
      int index = entry.key;
      String category = entry.value;

      return CatalogItem(
        id: category.toLowerCase().replaceAll('+', '_').replaceAll(' ', '_'),
        name: category.toUpperCase(),
        isSelected: index == 0, // First primary category is selected by default
        categoryType: 'primary',
      );
    }).toList();
  }

  /// Search navigation items by name from server
  static Future<List<CatalogItem>> searchNavigationItems(
    String query, {
    String? primaryCategory,
  }) async {
    if (query.isEmpty) return [];

    try {
      final searchResults = await _apiService.searchNavigation(
        query,
        brand: primaryCategory,
      );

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
  static List<CatalogItem> _searchInCachedData(
    String query,
    String? primaryCategory,
  ) {
    final searchQuery = query.toLowerCase();
    List<CatalogItem> results = [];

    final brands =
        _cachedNavigationData?['brands'] as Map<String, dynamic>? ?? {};

    brands.forEach((brandKey, brandData) {
      if (primaryCategory != null &&
          !brandKey.toLowerCase().contains(primaryCategory.toLowerCase())) {
        return; // Skip if specific primary category requested and doesn't match
      }

      final primaryCategoryData =
          brandData['primaryCategory'] as Map<String, dynamic>?;
      final secondaryCategories =
          primaryCategoryData?['secondaryCategories'] as List<dynamic>? ?? [];

      for (var categoryData in secondaryCategories) {
        final category = categoryData as Map<String, dynamic>;
        final name = category['displayName'] ?? category['name'] ?? '';

        if (name.toLowerCase().contains(searchQuery)) {
          results.add(
            CatalogItem(
              id: category['slug'] ?? name.toLowerCase().replaceAll(' ', '-'),
              name: name,
              brand: brandKey,
              categoryType: 'search_result',
            ),
          );
        }
      }
    });

    return results;
  }

  /// Check if secondary category should be highlighted
  static bool shouldHighlightSecondaryCategory(String secondaryCategoryName) {
    const highlightedCategories = ['SALE', 'NEW IN', 'SWIM', 'BEAUTY'];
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
      case 'BEAUTY':
        return '#800080'; // Purple
      default:
        return null;
    }
  }
}
