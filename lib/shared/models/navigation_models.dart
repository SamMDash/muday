/// Data models for navigation structure that match the backend API
/// Based on the hierarchical navigation structure from the server

/// Represents a navigation URL structure with different path variations
class NavigationUrls {
  final String basePage;
  final String collection;
  final String? nestedCollection;
  final ApiUrls api;
  final List<Breadcrumb> breadcrumbs;

  NavigationUrls({
    required this.basePage,
    required this.collection,
    this.nestedCollection,
    required this.api,
    required this.breadcrumbs,
  });

  factory NavigationUrls.fromJson(Map<String, dynamic> json) {
    return NavigationUrls(
      basePage: json['basePage'] ?? '',
      collection: json['collection'] ?? '',
      nestedCollection: json['nestedCollection'],
      api: ApiUrls.fromJson(json['api'] ?? {}),
      breadcrumbs: (json['breadcrumbs'] as List<dynamic>? ?? [])
          .map((item) => Breadcrumb.fromJson(item))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'basePage': basePage,
      'collection': collection,
      'nestedCollection': nestedCollection,
      'api': api.toJson(),
      'breadcrumbs': breadcrumbs.map((item) => item.toJson()).toList(),
    };
  }
}

/// API URL structure for navigation endpoints
class ApiUrls {
  final String category;
  final String? subcategory;
  final String? item;

  ApiUrls({
    required this.category,
    this.subcategory,
    this.item,
  });

  factory ApiUrls.fromJson(Map<String, dynamic> json) {
    return ApiUrls(
      category: json['category'] ?? '',
      subcategory: json['subcategory'],
      item: json['item'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'subcategory': subcategory,
      'item': item,
    };
  }
}

/// Breadcrumb navigation item
class Breadcrumb {
  final String name;
  final String url;

  Breadcrumb({
    required this.name,
    required this.url,
  });

  factory Breadcrumb.fromJson(Map<String, dynamic> json) {
    return Breadcrumb(
      name: json['name'] ?? '',
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'url': url,
    };
  }
}

/// Represents a tertiary category (deepest level in navigation)
class TertiaryCategory {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;
  final CategoryParent? parent;

  TertiaryCategory({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
    this.parent,
  });

  factory TertiaryCategory.fromJson(Map<String, dynamic> json) {
    return TertiaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      parent: json['parent'] != null ? CategoryParent.fromJson(json['parent']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'displayName': displayName,
      'slug': slug,
      'urls': urls.toJson(),
      'parent': parent?.toJson(),
    };
  }
}

/// Represents parent category information for navigation hierarchy
class CategoryParent {
  final String primary;
  final String secondary;
  final String section;

  CategoryParent({
    required this.primary,
    required this.secondary,
    required this.section,
  });

  factory CategoryParent.fromJson(Map<String, dynamic> json) {
    return CategoryParent(
      primary: json['primary'] ?? '',
      secondary: json['secondary'] ?? '',
      section: json['section'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primary': primary,
      'secondary': secondary,
      'section': section,
    };
  }
}

/// Represents a section within a secondary category
class NavigationSection {
  final String name;
  final String displayName;
  final String slug;
  final List<TertiaryCategory> tertiaryCategories;

  NavigationSection({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.tertiaryCategories,
  });

  factory NavigationSection.fromJson(Map<String, dynamic> json) {
    return NavigationSection(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      tertiaryCategories: (json['tertiaryCategories'] as List<dynamic>? ?? [])
          .map((item) => TertiaryCategory.fromJson(item))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'displayName': displayName,
      'slug': slug,
      'tertiaryCategories': tertiaryCategories.map((item) => item.toJson()).toList(),
    };
  }
}

/// Represents a secondary category within a brand navigation
class SecondaryCategory {
  final String name;
  final String displayName;
  final String slug;
  final NavigationUrls urls;
  final List<String> metaItems;
  final List<NavigationSection> sections;

  SecondaryCategory({
    required this.name,
    required this.displayName,
    required this.slug,
    required this.urls,
    required this.metaItems,
    required this.sections,
  });

  factory SecondaryCategory.fromJson(Map<String, dynamic> json) {
    return SecondaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      metaItems: List<String>.from(json['metaItems'] ?? []),
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map((item) => NavigationSection.fromJson(item))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'displayName': displayName,
      'slug': slug,
      'urls': urls.toJson(),
      'metaItems': metaItems,
      'sections': sections.map((item) => item.toJson()).toList(),
    };
  }

  /// Get all tertiary categories flattened from all sections
  List<TertiaryCategory> getAllTertiaryCategories() {
    return sections.expand((section) => section.tertiaryCategories).toList();
  }

  /// Get tertiary categories by section name
  List<TertiaryCategory> getTertiaryCategoriesBySection(String sectionName) {
    final section = sections.where((s) => s.name == sectionName).firstOrNull;
    return section?.tertiaryCategories ?? [];
  }
}

/// Represents a primary category item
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
    return PrimaryCategory(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      urls: NavigationUrls.fromJson(json['urls'] ?? {}),
      secondaryCategories: (json['secondaryCategories'] as List<dynamic>? ?? [])
          .map((item) => SecondaryCategory.fromJson(item))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'displayName': displayName,
      'slug': slug,
      'urls': urls.toJson(),
      'secondaryCategories': secondaryCategories.map((item) => item.toJson()).toList(),
    };
  }
}

/// Represents navigation data for a specific brand
class BrandNavigation {
  final PrimaryCategory primaryCategory;
  final List<SecondaryCategory> secondaryCategories;
  final String category;

  BrandNavigation({
    required this.primaryCategory,
    required this.secondaryCategories,
    required this.category,
  });

  factory BrandNavigation.fromJson(Map<String, dynamic> json, String category) {
    return BrandNavigation(
      primaryCategory: PrimaryCategory.fromJson(json['primaryCategory'] ?? {}),
      secondaryCategories: (json['secondaryCategories'] as List<dynamic>? ?? [])
          .map((item) => SecondaryCategory.fromJson(item))
          .toList(),
      category: category,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primaryCategory': primaryCategory.toJson(),
      'secondaryCategories': secondaryCategories.map((item) => item.toJson()).toList(),
      'category': category,
    };
  }
}

/// Represents a brand in the navigation system
class Brand {
  final String name;
  final String category;
  final String displayName;

  Brand({
    required this.name,
    required this.category,
    required this.displayName,
  });

  factory Brand.fromJson(Map<String, dynamic> json) {
    return Brand(
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      displayName: json['displayName'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'displayName': displayName,
    };
  }
}

/// Metadata for navigation structure
class NavigationMetadata {
  final String lastUpdated;
  final String version;
  final String structure;
  final int? totalBrands;

  NavigationMetadata({
    required this.lastUpdated,
    required this.version,
    required this.structure,
    this.totalBrands,
  });

  factory NavigationMetadata.fromJson(Map<String, dynamic> json) {
    return NavigationMetadata(
      lastUpdated: json['lastUpdated'] ?? '',
      version: json['version'] ?? '',
      structure: json['structure'] ?? '',
      totalBrands: json['totalBrands'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lastUpdated': lastUpdated,
      'version': version,
      'structure': structure,
      'totalBrands': totalBrands,
    };
  }
}

/// Complete navigation data structure
class NavigationData {
  final NavigationMetadata metadata;
  final Map<String, BrandNavigation> brands;

  NavigationData({
    required this.metadata,
    required this.brands,
  });

  factory NavigationData.fromJson(Map<String, dynamic> json) {
    final brandsJson = json['brands'] as Map<String, dynamic>? ?? {};
    final brands = brandsJson.map((key, value) => 
        MapEntry(key, BrandNavigation.fromJson(value, key)));

    return NavigationData(
      metadata: NavigationMetadata.fromJson(json['metadata'] ?? {}),
      brands: brands,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'metadata': metadata.toJson(),
      'brands': brands.map((key, value) => MapEntry(key, value.toJson())),
    };
  }

  /// Get list of all brands
  List<Brand> getBrandsList() {
    return brands.entries.map((entry) => Brand(
      name: entry.value.primaryCategory.displayName,
      category: entry.key,
      displayName: entry.value.primaryCategory.displayName,
    )).toList();
  }

  /// Get brand navigation by category
  BrandNavigation? getBrandNavigation(String category) {
    return brands[category];
  }

  /// Get all secondary categories for a brand
  List<SecondaryCategory> getSecondaryCategories(String category) {
    return brands[category]?.secondaryCategories ?? [];
  }
}

/// API response wrapper for navigation requests
class NavigationResponse {
  final bool success;
  final NavigationData data;
  final int count;
  final String? message;

  NavigationResponse({
    required this.success,
    required this.data,
    required this.count,
    this.message,
  });

  factory NavigationResponse.fromJson(Map<String, dynamic> json) {
    return NavigationResponse(
      success: json['success'] ?? false,
      data: NavigationData.fromJson(json['data'] ?? {}),
      count: json['count'] ?? 0,
      message: json['message'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data.toJson(),
      'count': count,
      'message': message,
    };
  }
}

/// Search result item from navigation search
class SearchResult {
  final String name;
  final String displayName;
  final String slug;
  final String? type;
  final String? brand;
  final String? category;
  final NavigationUrls? urls;

  SearchResult({
    required this.name,
    required this.displayName,
    required this.slug,
    this.type,
    this.brand,
    this.category,
    this.urls,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      name: json['name'] ?? '',
      displayName: json['displayName'] ?? '',
      slug: json['slug'] ?? '',
      type: json['type'],
      brand: json['brand'],
      category: json['category'],
      urls: json['urls'] != null ? NavigationUrls.fromJson(json['urls']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'displayName': displayName,
      'slug': slug,
      'type': type,
      'brand': brand,
      'category': category,
      'urls': urls?.toJson(),
    };
  }
}

/// Sitemap item for SEO and navigation mapping
class SitemapItem {
  final String url;
  final String changefreq;
  final double priority;
  final String lastmod;

  SitemapItem({
    required this.url,
    required this.changefreq,
    required this.priority,
    required this.lastmod,
  });

  factory SitemapItem.fromJson(Map<String, dynamic> json) {
    return SitemapItem(
      url: json['url'] ?? '',
      changefreq: json['changefreq'] ?? '',
      priority: (json['priority'] ?? 0.5).toDouble(),
      lastmod: json['lastmod'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'changefreq': changefreq,
      'priority': priority,
      'lastmod': lastmod,
    };
  }
}
