import 'package:flutter/foundation.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/app/config/config.dart';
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
        {
          'id': 'habesha-kemis',
          'name': 'Habesha Kemis',
          'description': 'Traditional Ethiopian dresses',
        },
        {
          'id': 'traditional-dresses',
          'name': 'Traditional Dresses',
          'description': 'Cultural ceremony wear',
        },
        {
          'id': 'cultural-accessories',
          'name': 'Cultural Accessories',
          'description': 'Traditional jewelry and accessories',
        },
        {
          'id': 'ceremonial-wear',
          'name': 'Ceremonial Wear',
          'description': 'Special occasion traditional clothing',
        },
        {
          'id': 'cultural-fabrics',
          'name': 'Cultural Fabrics',
          'description': 'Traditional textiles and materials',
        },
      ],
    },
    'contemporary-fashion': {
      'name': 'Contemporary Fashion',
      'description': 'Modern clothing and accessories',
      'subcategories': [
        {
          'id': 'dresses',
          'name': 'Dresses',
          'description': 'Modern casual and formal dresses',
        },
        {
          'id': 'tops-blouses',
          'name': 'Tops & Blouses',
          'description': 'Shirts, blouses, and tops',
        },
        {
          'id': 'bottoms',
          'name': 'Bottoms',
          'description': 'Pants, skirts, and shorts',
        },
        {
          'id': 'outerwear',
          'name': 'Outerwear',
          'description': 'Jackets, coats, and cardigans',
        },
        {
          'id': 'matching-sets',
          'name': 'Matching Sets',
          'description': 'Coordinated outfit sets',
        },
      ],
    },
    'luxury-collection': {
      'name': 'Luxury Collection',
      'description': 'Premium and designer pieces',
      'subcategories': [
        {
          'id': 'evening-wear',
          'name': 'Evening Wear',
          'description': 'Formal and evening dresses',
        },
        {
          'id': 'formal-dresses',
          'name': 'Formal Dresses',
          'description': 'Business and cocktail attire',
        },
        {
          'id': 'luxury-accessories',
          'name': 'Luxury Accessories',
          'description': 'Designer bags, shoes, and accessories',
        },
        {
          'id': 'designer-collaborations',
          'name': 'Designer Collaborations',
          'description': 'Limited edition designer pieces',
        },
        {
          'id': 'premium-fabrics',
          'name': 'Premium Fabrics',
          'description': 'High-quality materials and textiles',
        },
      ],
    },
    'accessories': {
      'name': 'Accessories',
      'description': 'Jewelry, bags, and styling accessories',
      'subcategories': [
        {
          'id': 'jewelry',
          'name': 'Jewelry',
          'description': 'Necklaces, earrings, bracelets, and rings',
        },
        {
          'id': 'bags-purses',
          'name': 'Bags & Purses',
          'description': 'Handbags, clutches, and purses',
        },
        {
          'id': 'scarves-wraps',
          'name': 'Scarves & Wraps',
          'description': 'Fashion scarves and wraps',
        },
        {
          'id': 'hair-accessories',
          'name': 'Hair Accessories',
          'description': 'Hair clips, bands, and styling accessories',
        },
        {
          'id': 'shoes',
          'name': 'Shoes',
          'description': 'Footwear for all occasions',
        },
      ],
    },
    'others': {
      'name': 'Others',
      'description': 'Miscellaneous products and items',
      'subcategories': [
        {
          'id': 'home-decor',
          'name': 'Home Decor',
          'description': 'Home accessories and decorative items',
        },
        {
          'id': 'beauty-wellness',
          'name': 'Beauty & Wellness',
          'description': 'Skincare, cosmetics, and wellness products',
        },
        {
          'id': 'electronics',
          'name': 'Electronics',
          'description': 'Gadgets and electronic items',
        },
        {
          'id': 'gifts-special',
          'name': 'Gifts & Special Items',
          'description': 'Gift items and unique products',
        },
        {
          'id': 'miscellaneous',
          'name': 'Miscellaneous',
          'description': 'Other products and items',
        },
      ],
    },
  };

  // Legacy fallback mappings for backward compatibility
  static const Map<String, String> _fallbackPrimaryCategoryMappings = {
    'HABESHA KEMIS': 'traditional-wear',
    'CHIFFON': 'contemporary-fashion',
    'LEATHER': 'luxury-collection',
    'JEWELLERY': 'accessories',
    'OTHERS': 'others',
  };

  // Cache for navigation data
  static List<String>? _cachedBrands;
  static DateTime? _lastFetched;
  static const Duration _cacheExpiration = Duration(hours: 1);

  /// Check if cached data is still valid
  static bool _isCacheValid() {
    if (_lastFetched == null) return false;
    return DateTime.now().difference(_lastFetched!) < _cacheExpiration;
  }

  /// Get all available primary categories - using local simplified structure as primary source
  static Future<List<String>> getAllPrimaryCategories() async {
    if (_cachedBrands != null && _isCacheValid()) {
      return _cachedBrands!;
    }

    try {
      final response = await _apiService.get(
        ApiConfig.getUrl('/products/brands'),
      );
      final responseData = response.data;

      List<String> brands = [];
      if (responseData is List) {
        brands =
            responseData
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
      } else if (responseData is Map<String, dynamic>) {
        final data = responseData['data'];
        if (data is List) {
          brands =
              data
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
        }
      }

      if (brands.isNotEmpty) {
        _cachedBrands = brands;
        _lastFetched = DateTime.now();
        return brands;
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug(
          'NavigationService: Falling back to local brands due to API error: $e',
        );
      }
    }

    // Use simplified category structure as primary source (local data)
    final categories = _simplifiedCategories.keys.toList();
    _cachedBrands = categories;
    _lastFetched = DateTime.now();

    if (kDebugMode) {
      AppLogger.debug(
        'NavigationService: Loaded ${categories.length} primary categories from local data',
      );
    }
    return categories;

    // Legacy server fallback code below - kept for reference but not used
    /*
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
    */
  }

  /// Get secondary categories for a primary category - local first, server fallback
  static Future<List<CatalogItem>> getSecondaryCategories(
    String primaryCategory,
  ) async {
    try {
      final response = await _apiService.get(
        ApiConfig.getUrl('/products/categories'),
        queryParameters: {'brand': primaryCategory},
      );

      final responseData = response.data;
      List<String> categories = [];

      if (responseData is List) {
        categories =
            responseData
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
      } else if (responseData is Map<String, dynamic>) {
        final data = responseData['data'];
        if (data is List) {
          categories =
              data
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
        }
      }

      if (categories.isNotEmpty) {
        return categories
            .asMap()
            .entries
            .map(
              (entry) => CatalogItem(
                id:
                    '${primaryCategory.toLowerCase().replaceAll(' ', '-')}-${entry.value.toLowerCase().replaceAll(' ', '-')}',
                name: entry.value,
                brand: primaryCategory,
                categoryType: 'secondary',
                isSelected: entry.key == 0,
              ),
            )
            .toList();
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug(
          'NavigationService: Falling back to local categories due to API error: $e',
        );
      }
    }

    // Use simplified category structure as primary source (local data)
    final categoryData = _simplifiedCategories[primaryCategory];
    if (categoryData != null) {
      final results = _createSimplifiedCatalogItems(
        categoryData,
        primaryCategory,
      );
      return results;
    }

    // Try fallback mapping for legacy categories
    final mappedCategory =
        _fallbackPrimaryCategoryMappings.entries
            .firstWhere(
              (entry) =>
                  entry.key.toLowerCase() == primaryCategory.toLowerCase(),
              orElse: () => const MapEntry('', ''),
            )
            .value;

    if (mappedCategory.isNotEmpty) {
      final fallbackData = _simplifiedCategories[mappedCategory];
      if (fallbackData != null) {
        return _createSimplifiedCatalogItems(fallbackData, mappedCategory);
      }
    }

    // Only try server as last resort fallback
    try {
      final navigationData = await _apiService.getPrimaryCategoryNavigation(
        primaryCategory,
      );

      final primaryCategoryData =
          navigationData['primaryCategory'] as Map<String, dynamic>?;
      if (primaryCategoryData != null) {
        final secondaryCategories =
            primaryCategoryData['secondaryCategories'] as List<dynamic>? ?? [];

        final results =
            secondaryCategories.map((categoryData) {
              final category = categoryData as Map<String, dynamic>;
              return _createCatalogItemFromServer(category, primaryCategory);
            }).toList();

        if (kDebugMode) {
          AppLogger.debug(
            'NavigationService: Loaded ${results.length} secondary categories from server (fallback)',
          );
        }
        return results;
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        AppLogger.error(
          'NavigationService: Server fallback also failed',
          e,
          stackTrace,
        );
      }
    }

    if (kDebugMode) {
      AppLogger.debug(
        'NavigationService: No data found for $primaryCategory, returning empty list',
      );
    }
    return [];
  }

  /// Create CatalogItems from simplified structure
  static List<CatalogItem> _createSimplifiedCatalogItems(
    Map<String, dynamic> categoryData,
    String primaryCategory,
  ) {
    final subcategories = categoryData['subcategories'] as List<dynamic>? ?? [];

    final results =
        subcategories.map((subcat) {
          final subcategory = subcat as Map<String, dynamic>;
          final item = CatalogItem(
            id: subcategory['id'] ?? '',
            name: subcategory['name'] ?? '',
            brand: primaryCategory,
            categoryType: 'secondary',
            description: subcategory['description'] ?? '',
            metaItems: [], // Simplified - no meta items in new structure
            sections: {}, // Simplified - no sections in new structure
          );
          return item;
        }).toList();

    return results;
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

    for (final section in sectionsData) {
      if (section is Map<String, dynamic>) {
        final sectionName = section['name'] as String?;
        final items = List<String>.from(section['items'] ?? []);
        if (sectionName != null) {
          sections[sectionName] = items;
        }
      }
    }

    return CatalogItem(
      id: categoryData['slug'] ?? name.toLowerCase().replaceAll(' ', '-'),
      name: name,
      brand: brand,
      categoryType: 'secondary',
      description: categoryData['description'] ?? '',
      metaItems: metaItems,
      sections: sections,
    );
  }

  /// Get secondary category structure with complete data
  static Future<CatalogItem?> getSecondaryCategoryStructure(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    try {
      // Try to get from server first
      final navigationData = await _apiService.getPrimaryCategoryNavigation(
        primaryCategory,
      );

      final primaryCategoryData =
          navigationData['primaryCategory'] as Map<String, dynamic>?;
      if (primaryCategoryData != null) {
        final secondaryCategories =
            primaryCategoryData['secondaryCategories'] as List<dynamic>? ?? [];

        for (final categoryData in secondaryCategories) {
          final category = categoryData as Map<String, dynamic>;
          final displayName = category['displayName'] ?? category['name'] ?? '';

          if (displayName.toLowerCase() ==
              secondaryCategoryName.toLowerCase()) {
            return _createCatalogItemFromServer(category, primaryCategory);
          }
        }
      }
    } catch (e) {
      // Server failed, use simplified structure
    }

    // Use simplified structure as fallback
    final categoryData = _simplifiedCategories[primaryCategory];
    if (categoryData != null) {
      final subcategories =
          categoryData['subcategories'] as List<dynamic>? ?? [];

      for (final subcat in subcategories) {
        final subcategory = subcat as Map<String, dynamic>;
        final name = subcategory['name'] ?? '';

        if (name.toLowerCase() == secondaryCategoryName.toLowerCase()) {
          return CatalogItem(
            id: subcategory['id'] ?? '',
            name: name,
            brand: primaryCategory,
            categoryType: 'secondary',
            description: subcategory['description'] ?? '',
            metaItems: [],
            sections: {},
          );
        }
      }
    }

    return null;
  }

  /// Get tertiary categories from server (NEW API method)
  static Future<List<CatalogItem>> getTertiaryCategoriesFromAPI(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    try {
      final response = await _apiService.get(
        '/navigation/$primaryCategory/$secondaryCategoryName',
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final tertiaryData =
            response.data['data']['tertiaryCategories'] as List<dynamic>? ?? [];

        return tertiaryData.map((categoryData) {
          final category = categoryData as Map<String, dynamic>;
          return _createCatalogItemFromServer(category, primaryCategory);
        }).toList();
      }
    } catch (e) {
      // API call failed, return empty list
    }

    return [];
  }

  /// Get tertiary categories (legacy method for backward compatibility)
  static Future<List<CatalogItem>> getTertiaryCategoriesLegacy(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    final category = await getSecondaryCategoryStructure(
      primaryCategory,
      secondaryCategoryName,
    );
    if (category == null) return [];

    final categories = await getSecondaryCategories(primaryCategory);
    return categories
        .where((cat) => cat.name != secondaryCategoryName)
        .toList();
  }

  /// Get tertiary categories (local data - returns empty list since simplified structure doesn't include tertiary categories)
  static Future<List<CatalogItem>> getTertiaryCategories(
    String primaryCategory,
    String secondaryCategoryName,
  ) async {
    // For local data, the simplified 2-level structure doesn't include tertiary categories
    // Return empty list to indicate no tertiary categories available locally
    if (kDebugMode) {
      AppLogger.debug(
        'NavigationService: Tertiary categories not available in local data structure for $primaryCategory -> $secondaryCategoryName',
      );
    }
    return [];

    // Legacy code below - kept for reference but not used for local data
    /*
    // Try new API first
    final apiResults = await getTertiaryCategoriesFromAPI(
      primaryCategory,
      secondaryCategoryName,
    );
    if (apiResults.isNotEmpty) return apiResults;

    // Fallback to legacy method
    return getTertiaryCategoriesLegacy(primaryCategory, secondaryCategoryName);
    */
  }

  /// Get flat list of all navigation items for a primary category
  static Future<List<CatalogItem>> getFlatNavigationList(
    String primaryCategory,
  ) async {
    final secondaryCategories = await getSecondaryCategories(primaryCategory);
    final allItems = <CatalogItem>[];

    // Add secondary categories
    allItems.addAll(secondaryCategories);

    // Add section items from each secondary category
    for (final secondary in secondaryCategories) {
      secondary.sections.forEach((sectionName, items) {
        for (String item in items) {
          allItems.add(
            CatalogItem(
              id: '${primaryCategory}_${secondary.id}_${sectionName}_$item',
              name: item,
              categoryType: 'section',
              description: 'Section: $sectionName',
              parent: {
                'primary': primaryCategory,
                'secondary': secondary.id,
                'section': sectionName,
              },
            ),
          );
        }
      });
    }

    return allItems;
  }

  /// Generate sitemap for all navigation URLs
  static Future<List<Map<String, dynamic>>> generateSitemap() async {
    final sitemap = <Map<String, dynamic>>[];

    try {
      final primaryCategories = await getAllPrimaryCategories();

      for (final primary in primaryCategories) {
        // Add primary category URL
        sitemap.add({
          'url': '/$primary',
          'changefreq': 'weekly',
          'priority': 0.8,
          'lastmod': DateTime.now().toIso8601String(),
        });

        // Add secondary category URLs
        final secondaryCategories = await getSecondaryCategories(primary);
        for (final secondary in secondaryCategories) {
          sitemap.add({
            'url': '/$primary/${secondary.id}',
            'changefreq': 'weekly',
            'priority': 0.6,
            'lastmod': DateTime.now().toIso8601String(),
          });
        }
      }

      return sitemap;
    } catch (e) {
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

    // Add section items - simplified to avoid deprecated method
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        // Create section item directly without deprecated factory
        sections.add(
          CatalogItem(
            id:
                '${primaryCategory}_${secondaryCategoryName}_${sectionName}_$item',
            name: item,
            isSelected: false,
            categoryType: 'section', // Legacy type for backward compatibility
            description: 'Section: $sectionName',
            parent: {
              'primary': primaryCategory,
              'secondary': secondaryCategoryName,
              'section': sectionName,
            },
          ),
        );
      }
    });

    return sections;
  }

  /// Get primary category navigation items - simplified structure
  static Future<List<CatalogItem>> getPrimaryCategoryNavigationItems() async {
    final primaryCategories = await getAllPrimaryCategories();
    if (kDebugMode) {
      AppLogger.debug(
        'NavigationService: Loading ${primaryCategories.length} primary categories',
      );
    }

    final results =
        primaryCategories.asMap().entries.map((entry) {
          int index = entry.key;
          String categoryKey = entry.value;

          // Get display name from simplified structure
          final categoryData = _simplifiedCategories[categoryKey];
          final displayName =
              categoryData?['name'] ??
              categoryKey.replaceAll('-', ' ').toUpperCase();

          final item = CatalogItem(
            id: categoryKey,
            name: displayName,
            isSelected:
                index == 0, // First primary category is selected by default
            categoryType: 'primary',
            description: categoryData?['description'] ?? '',
          );

          return item;
        }).toList();

    return results;
  }

  /// Search navigation items by name from server
  static Future<List<CatalogItem>> searchNavigationItems(
    String query, {
    String? primaryCategory,
  }) async {
    if (query.isEmpty) return [];

    try {
      // Try server search first
      final searchResults = await _apiService.searchNavigation(
        query,
        brand: primaryCategory,
        limit: 20,
      );

      return searchResults.map((result) {
        return CatalogItem(
          id: result['id'] ?? '',
          name: result['name'] ?? '',
          categoryType: result['type'] ?? 'unknown',
          description: result['description'] ?? '',
        );
      }).toList();
    } catch (e) {
      // Server search failed, search in cached data
      return _searchInCachedData(query, primaryCategory);
    }
  }

  /// Search in locally cached navigation data
  static List<CatalogItem> _searchInCachedData(
    String query,
    String? primaryCategory,
  ) {
    final results = <CatalogItem>[];
    final lowerQuery = query.toLowerCase();

    // Search in simplified categories
    final categoriesToSearch =
        primaryCategory != null
            ? {primaryCategory: _simplifiedCategories[primaryCategory]}
            : _simplifiedCategories;

    categoriesToSearch.forEach((categoryKey, categoryData) {
      if (categoryData != null) {
        final subcategories =
            categoryData['subcategories'] as List<dynamic>? ?? [];

        for (final subcat in subcategories) {
          final subcategory = subcat as Map<String, dynamic>;
          final name = subcategory['name'] ?? '';
          final description = subcategory['description'] ?? '';

          if (name.toLowerCase().contains(lowerQuery) ||
              description.toLowerCase().contains(lowerQuery)) {
            results.add(
              CatalogItem(
                id: subcategory['id'] ?? '',
                name: name,
                brand: categoryKey,
                categoryType: 'secondary',
                description: description,
              ),
            );
          }
        }
      }
    });

    return results;
  }

  /// Get navigation breadcrumb for current selection
  static Future<List<Map<String, String>>> getNavigationBreadcrumb(
    String? primaryCategory,
    String? secondaryCategory,
    String? tertiaryCategory,
  ) async {
    final breadcrumbs = <Map<String, String>>[];

    if (primaryCategory != null) {
      final categoryData = _simplifiedCategories[primaryCategory];
      breadcrumbs.add({
        'name': categoryData?['name'] ?? primaryCategory,
        'url': '/$primaryCategory',
        'type': 'primary',
      });

      if (secondaryCategory != null) {
        final subcategories =
            categoryData?['subcategories'] as List<dynamic>? ?? [];
        for (final subcat in subcategories) {
          final subcategory = subcat as Map<String, dynamic>;
          if (subcategory['id'] == secondaryCategory) {
            breadcrumbs.add({
              'name': subcategory['name'] ?? secondaryCategory,
              'url': '/$primaryCategory/$secondaryCategory',
              'type': 'secondary',
            });
            break;
          }
        }
      }
    }

    return breadcrumbs;
  }

  /// Get sitemap data (alias for generateSitemap for provider compatibility)
  static Future<List<Map<String, dynamic>>> getSitemap() async {
    return await generateSitemap();
  }
}
