// Navigation data models for the dynamic navigation system

/// Complete navigation response from the server
class NavigationResponse {
  final bool success;
  final NavigationData data;
  final int count;

  NavigationResponse({
    required this.success,
    required this.data,
    required this.count,
  });

  factory NavigationResponse.fromJson(Map<String, dynamic> json) {
    return NavigationResponse(
      success: json['success'] ?? false,
      data: NavigationData.fromJson(json['data']),
      count: json['count'] ?? 0,
    );
  }
}

/// Navigation data containing metadata and brands
class NavigationData {
  final NavigationMetadata metadata;
  final Map<String, BrandNavigation> brands;

  NavigationData({
    required this.metadata,
    required this.brands,
  });

  factory NavigationData.fromJson(Map<String, dynamic> json) {
    final metadata = NavigationMetadata.fromJson(json['metadata']);
    final brandsData = json['brands'] as Map<String, dynamic>;
    
    final brands = <String, BrandNavigation>{};
    brandsData.forEach((key, value) {
      brands[key] = BrandNavigation.fromJson(value);
    });

    return NavigationData(
      metadata: metadata,
      brands: brands,
    );
  }

  /// Get list of all brands
  List<Brand> getBrandsList() {
    return brands.entries.map((entry) {
      final brandNav = entry.value;
      return Brand(
        category: entry.key,
        name: brandNav.primaryCategory.name,
        displayName: brandNav.primaryCategory.displayName,
        isSelected: false, // Will be set by state management
      );
    }).toList();
  }
}

/// Navigation metadata
class NavigationMetadata {
  final String lastUpdated;
  final String version;
  final String structure;
  final int totalBrands;

  NavigationMetadata({
    required this.lastUpdated,
    required this.version,
    required this.structure,
    required this.totalBrands,
  });

  factory NavigationMetadata.fromJson(Map<String, dynamic> json) {
    return NavigationMetadata(
      lastUpdated: json['lastUpdated'] ?? '',
      version: json['version'] ?? '1.0.0',
      structure: json['structure'] ?? 'hierarchical',
      totalBrands: json['totalBrands'] ?? 0,
    );
  }
}

/// Brand navigation structure
class BrandNavigation {
  final PrimaryCategory primaryCategory;
  final List<SecondaryCategory> secondaryCategories;
  final String category;

  BrandNavigation({
    required this.primaryCategory,
    required this.secondaryCategories,
    required this.category,
  });

  factory BrandNavigation.fromJson(Map<String, dynamic> json) {
    final primaryCategory = PrimaryCategory.fromJson(json['primaryCategory']);
    final secondaryCategoriesData = json['secondaryCategories'] as List? ?? 
                                   json['primaryCategory']['secondaryCategories'] as List? ?? 
                                   [];
    
    final secondaryCategories = secondaryCategoriesData
        .map((item) => SecondaryCategory.fromJson(item))
        .toList();

    return BrandNavigation(
      primaryCategory: primaryCategory,
      secondaryCategories: secondaryCategories,
      category: json['category'] ?? '',
    );
  }
}

/// Primary category (brand level)
class PrimaryCategory {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;
  final List<SecondaryCategory> secondaryCategories;

  PrimaryCategory({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
    required this.secondaryCategories,
  });

  factory PrimaryCategory.fromJson(Map<String, dynamic> json) {
    final secondaryCategoriesData = json['secondaryCategories'] as List? ?? [];
    final secondaryCategories = secondaryCategoriesData
        .map((item) => SecondaryCategory.fromJson(item))
        .toList();

    return PrimaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      secondaryCategories: secondaryCategories,
    );
  }
}

/// Secondary category (main categories like NEW IN, CLOTHING, etc.)
class SecondaryCategory {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;
  final List<String> metaItems;
  final List<CategorySection> sections;

  SecondaryCategory({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
    required this.metaItems,
    required this.sections,
  });

  factory SecondaryCategory.fromJson(Map<String, dynamic> json) {
    final metaItemsData = json['metaItems'] as List? ?? [];
    final metaItems = metaItemsData.map((item) => item.toString()).toList();

    final sectionsData = json['sections'] as List? ?? [];
    final sections = sectionsData
        .map((item) => CategorySection.fromJson(item))
        .toList();

    return SecondaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      metaItems: metaItems,
      sections: sections,
    );
  }
}

/// Category section (grouping within secondary categories)
class CategorySection {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;
  final List<TertiaryCategory> tertiaryCategories;

  CategorySection({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
    required this.tertiaryCategories,
  });

  factory CategorySection.fromJson(Map<String, dynamic> json) {
    final tertiaryCategoriesData = json['tertiaryCategories'] as List? ?? [];
    final tertiaryCategories = tertiaryCategoriesData
        .map((item) => TertiaryCategory.fromJson(item))
        .toList();

    return CategorySection(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      tertiaryCategories: tertiaryCategories,
    );
  }
}

/// Tertiary category (final level items)
class TertiaryCategory {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;

  TertiaryCategory({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
  });

  factory TertiaryCategory.fromJson(Map<String, dynamic> json) {
    return TertiaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
    );
  }
}

/// Navigation URLs for different contexts
class NavigationUrls {
  final String canonical;
  final String relative;
  final String absolute;

  NavigationUrls({
    required this.canonical,
    required this.relative,
    required this.absolute,
  });

  factory NavigationUrls.fromJson(Map<String, dynamic> json) {
    return NavigationUrls(
      canonical: json['canonical'] ?? '',
      relative: json['relative'] ?? '',
      absolute: json['absolute'] ?? '',
    );
  }
}

/// Brand model for brand selection
class Brand {
  final String category;
  final String name;
  final String displayName;
  final bool isSelected;

  Brand({
    required this.category,
    required this.name,
    required this.displayName,
    required this.isSelected,
  });

  factory Brand.fromJson(Map<String, dynamic> json) {
    return Brand(
      category: json['category'] ?? '',
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      isSelected: false,
    );
  }

  Brand copyWith({
    String? category,
    String? name,
    String? displayName,
    bool? isSelected,
  }) {
    return Brand(
      category: category ?? this.category,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

/// Search result model
class SearchResult {
  final String category;
  final String primaryCategory;
  final String secondaryCategory;
  final String section;
  final SearchResultItem item;

  SearchResult({
    required this.category,
    required this.primaryCategory,
    required this.secondaryCategory,
    required this.section,
    required this.item,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      category: json['category'] ?? '',
      primaryCategory: json['primaryCategory'] ?? '',
      secondaryCategory: json['secondaryCategory'] ?? '',
      section: json['section'] ?? '',
      item: SearchResultItem.fromJson(json['item'] ?? {}),
    );
  }
}

/// Search result item
class SearchResultItem {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;

  SearchResultItem({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
  });

  factory SearchResultItem.fromJson(Map<String, dynamic> json) {
    return SearchResultItem(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
    );
  }
}
