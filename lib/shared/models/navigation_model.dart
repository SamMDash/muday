/// Simplified Navigation Item Model for 2-level hierarchical store navigation
/// This model handles the simplified two-tier navigation structure:
/// - Primary Categories (traditional-wear, contemporary-fashion, luxury-collection, accessories)
/// - Secondary Categories (subcategories with  /// Legacy methods for backward compatibility - deprecated in simplified structure
@Deprecated(
  'Use simplified 2-level category structure instead. Tertiary categories are no longer used.',
)
bool get isTertiaryCategory => false; // No longer used in 2-level structure

@Deprecated(
  'Use simplified 2-level category structure instead. Meta categories are no longer used.',
)
bool get isMetaCategory => false; // No longer used in 2-level structureh primary category)

/// Aligned with simplified backend Navigation.js model structure
class CatalogItem {
  final String id;
  final String name;
  final String? displayName; // User-friendly display name
  final String? slug; // URL-friendly slug
  final String? parentId;
  final String? brand; // Primary category (women, men, etc.)
  final bool isSelected;
  final bool isVisible;
  final bool isActive;
  final int displayOrder;
  final int sortOrder;
  final String? description;
  final String? iconUrl;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Simplified navigation structure - removed complex hierarchical fields
  // Kept only essential fields for 2-level navigation
  final List<String>
  metaItems; // Legacy support (now empty in simplified structure)
  final Map<String, List<String>>
  sections; // Legacy support (now empty in simplified structure)
  final String?
  categoryType; // 'primary', 'secondary' (removed 'tertiary', 'meta')
  final String?
  sectionName; // Legacy support (deprecated in simplified structure)

  // URL generation data (matching backend urls object)
  final Map<String, dynamic>? urls; // Generated URLs for different contexts
  final List<Map<String, String>> breadcrumbs; // Navigation breadcrumbs

  // Parent hierarchy information (simplified for 2-level structure)
  final Map<String, String>? parent; // primary, secondary info only

  // Marketplace-specific fields
  final int? sellerCount; // Number of sellers in this category

  // Simplified hierarchical structure (for 2-level navigation)
  final List<CatalogItem> subcategories;
  const CatalogItem({
    required this.id,
    required this.name,
    this.displayName,
    this.slug,
    this.parentId,
    this.brand,
    this.isSelected = false,
    this.isVisible = true,
    this.isActive = true,
    this.displayOrder = 0,
    this.sortOrder = 0,
    this.description,
    this.iconUrl,
    this.imageUrl,
    this.metadata,
    this.tags = const [],
    this.createdAt,
    this.updatedAt,
    this.metaItems = const [],
    this.sections = const {},
    this.categoryType,
    this.sectionName,
    this.urls,
    this.breadcrumbs = const [],
    this.parent,
    this.sellerCount,
    this.subcategories = const [],
  });

  /// Create from simplified backend Navigation structure (secondary category)
  factory CatalogItem.fromNavigationJson(
    String secondaryCategoryName,
    Map<String, dynamic> secondaryCategoryData,
    String primaryCategory,
  ) {
    final displayName =
        secondaryCategoryData['displayName'] ?? secondaryCategoryName;
    final slug =
        secondaryCategoryData['slug'] ??
        secondaryCategoryName.toLowerCase().replaceAll(' ', '-');
    final description = secondaryCategoryData['description'] ?? '';

    return CatalogItem(
      id: slug,
      name: secondaryCategoryName,
      displayName: displayName,
      slug: slug,
      brand: primaryCategory,
      categoryType: 'secondary',
      description: description,
      metaItems: [], // Simplified structure doesn't use meta items
      sections: {}, // Simplified structure doesn't use sections
      parent: {'primary': primaryCategory, 'secondary': secondaryCategoryName},
    );
  }

  /// Legacy factory for backward compatibility - deprecated in simplified structure
  @Deprecated(
    'Use simplified 2-level category structure instead. Section items are no longer used.',
  )
  factory CatalogItem.fromSectionItem(
    String itemName,
    String parentSecondaryCategoryName,
    String sectionName,
    String primaryCategory,
  ) {
    // In simplified 2-level structure, section items are no longer used
    // Return empty CatalogItem for backward compatibility
    return CatalogItem(
      id: 'deprecated-section-item',
      name: itemName,
      categoryType: 'deprecated',
    );
  }

  /// Legacy factory for backward compatibility - deprecated in simplified structure
  @Deprecated(
    'Use simplified 2-level category structure instead. Meta items are no longer used.',
  )
  factory CatalogItem.fromMetaItem(
    String metaItemName,
    String parentSecondaryCategoryName,
    String primaryCategory,
  ) {
    // In simplified 2-level structure, meta items are no longer used
    // Return empty CatalogItem for backward compatibility
    return CatalogItem(
      id: 'deprecated-meta-item',
      name: metaItemName,
      categoryType: 'deprecated',
    );
  }

  /// Create from API JSON response (matching backend Navigation model)
  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'] ?? json['_id'] ?? json['slug'] ?? '',
      name: json['name'] ?? '',
      displayName: json['displayName'],
      slug: json['slug'],
      parentId: json['parentId'],
      brand: json['brand'] ?? json['parent']?['primary'],
      isSelected: json['isSelected'] ?? false,
      isVisible: json['isVisible'] ?? json['isActive'] ?? true,
      isActive: json['isActive'] ?? true,
      displayOrder: json['displayOrder'] ?? json['sortOrder'] ?? 0,
      sortOrder: json['sortOrder'] ?? 0,
      description: json['description'],
      iconUrl: json['iconUrl'],
      imageUrl: json['imageUrl'],
      metadata: json['metadata'],
      tags: List<String>.from(json['tags'] ?? []),
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt:
          json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      metaItems: List<String>.from(json['metaItems'] ?? []),
      sections:
          json['sections'] != null
              ? Map<String, List<String>>.from(
                json['sections'].map(
                  (key, value) => MapEntry(key, List<String>.from(value ?? [])),
                ),
              )
              : {},
      categoryType: json['categoryType'],
      sectionName: json['sectionName'] ?? json['parent']?['section'],
      urls: json['urls'],
      breadcrumbs:
          json['breadcrumbs'] != null
              ? List<Map<String, String>>.from(
                (json['breadcrumbs'] as List).map(
                  (item) => Map<String, String>.from(item),
                ),
              )
              : [],
      parent:
          json['parent'] != null
              ? Map<String, String>.from(json['parent'])
              : null,
      subcategories:
          json['subcategories'] != null
              ? List<CatalogItem>.from(
                json['subcategories'].map((x) => CatalogItem.fromJson(x)),
              )
              : [],
    );
  }

  /// Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parentId': parentId,
      'brand': brand,
      'isSelected': isSelected,
      'isVisible': isVisible,
      'displayOrder': displayOrder,
      'description': description,
      'iconUrl': iconUrl,
      'imageUrl': imageUrl,
      'metadata': metadata,
      'tags': tags,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'metaItems': metaItems,
      'sections': sections,
      'categoryType': categoryType,
      'sectionName': sectionName,
      'subcategories': subcategories.map((x) => x.toJson()).toList(),
    };
  }

  CatalogItem copyWith({
    String? id,
    String? name,
    String? displayName,
    String? slug,
    String? parentId,
    String? brand,
    bool? isSelected,
    bool? isVisible,
    bool? isActive,
    int? displayOrder,
    int? sortOrder,
    String? description,
    String? iconUrl,
    String? imageUrl,
    Map<String, dynamic>? metadata,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? metaItems,
    Map<String, List<String>>? sections,
    String? categoryType,
    String? sectionName,
    Map<String, dynamic>? urls,
    List<Map<String, String>>? breadcrumbs,
    Map<String, String>? parent,
    List<CatalogItem>? subcategories,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      slug: slug ?? this.slug,
      parentId: parentId ?? this.parentId,
      brand: brand ?? this.brand,
      isSelected: isSelected ?? this.isSelected,
      isVisible: isVisible ?? this.isVisible,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      sortOrder: sortOrder ?? this.sortOrder,
      description: description ?? this.description,
      iconUrl: iconUrl ?? this.iconUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      metadata: metadata ?? this.metadata,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metaItems: metaItems ?? this.metaItems,
      sections: sections ?? this.sections,
      categoryType: categoryType ?? this.categoryType,
      sectionName: sectionName ?? this.sectionName,
      urls: urls ?? this.urls,
      breadcrumbs: breadcrumbs ?? this.breadcrumbs,
      parent: parent ?? this.parent,
      subcategories: subcategories ?? this.subcategories,
    );
  }

  /// Get all child categories - simplified for 2-level structure
  List<CatalogItem> getAllChildren() {
    // In simplified 2-level structure, only return direct subcategories
    return List.from(subcategories);
  }

  /// Check if this category has children - simplified for 2-level structure
  bool get hasChildren => subcategories.isNotEmpty;

  /// Check if secondary category should be highlighted (for special styling)
  bool get isHighlighted {
    const highlightedCategories = ['SALE', 'NEW IN', 'SWIM', 'BEAUTY'];
    return highlightedCategories.contains(name.toUpperCase());
  }

  /// Get highlight color for special secondary categories
  String? get highlightColor {
    switch (name.toUpperCase()) {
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

  /// Check if this is a primary category (top level)
  bool get isPrimaryCategory => categoryType == 'primary' || parentId == null;

  /// Check if this is a secondary category
  bool get isSecondaryCategory => categoryType == 'secondary';

  /// Legacy methods for backward compatibility - deprecated in simplified structure
  @Deprecated(
    'Use simplified 2-level category structure instead. Tertiary categories are no longer used.',
  )
  bool get isTertiaryCategory => false; // No longer used in 2-level structure

  @Deprecated(
    'Use simplified 2-level category structure instead. Meta items are no longer used.',
  )
  bool get isMetaItem => false; // No longer used in 2-level structure

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CatalogItem(id: $id, name: $name, brand: $brand, type: $categoryType)';
}
