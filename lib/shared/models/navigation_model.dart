/// Navigation Item Model for hierarchical store navigation
/// This model handles the three-tier navigation structure:
/// - Primary Categories (women, men, kids, beauty, curve)
/// - Secondary Categories (NEW IN, CLOTHING, SHOES, etc.)
/// - Tertiary Categories (individual items within sections)
/// Aligned with backend Navigation.js model structure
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

  // Navigation-specific fields aligned with backend
  final List<String> metaItems; // "Shop All", "New In", etc.
  final Map<String, List<String>> sections; // Grouped tertiary categories
  final String? categoryType; // 'primary', 'secondary', 'tertiary', 'meta'
  final String? sectionName; // Which section this tertiary category belongs to

  // URL generation data (matching backend urls object)
  final Map<String, dynamic>? urls; // Generated URLs for different contexts
  final List<Map<String, String>> breadcrumbs; // Navigation breadcrumbs

  // Parent hierarchy information
  final Map<String, String>? parent; // primary, secondary, section info

  // Hierarchical structure (for backward compatibility)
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
    this.subcategories = const [],
  });

  /// Create from backend Navigation structure (secondary category)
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
    final metaItems = List<String>.from(
      secondaryCategoryData['metaItems'] ?? [],
    );
    final urls = secondaryCategoryData['urls'] as Map<String, dynamic>?;

    // Parse sections
    final sectionsData =
        secondaryCategoryData['sections'] as List<dynamic>? ?? [];
    final sections = <String, List<String>>{};

    for (var sectionData in sectionsData) {
      final section = sectionData as Map<String, dynamic>;
      final sectionName = section['name'] ?? section['displayName'] ?? '';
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
      id: slug,
      name: secondaryCategoryName,
      displayName: displayName,
      slug: slug,
      brand: primaryCategory,
      categoryType: 'secondary',
      metaItems: metaItems,
      sections: sections,
      urls: urls,
      parent: {'primary': primaryCategory, 'secondary': secondaryCategoryName},
    );
  }

  /// Create a tertiary category from section data
  factory CatalogItem.fromSectionItem(
    String itemName,
    String parentSecondaryCategoryName,
    String sectionName,
    String primaryCategory,
  ) {
    final slug =
        '${primaryCategory.toLowerCase()}-${parentSecondaryCategoryName.toLowerCase()}-${itemName.toLowerCase()}'
            .replaceAll(' ', '-');

    return CatalogItem(
      id: slug,
      name: itemName,
      displayName: itemName,
      slug: slug,
      parentId:
          '${primaryCategory.toLowerCase()}_${parentSecondaryCategoryName.toLowerCase().replaceAll(' ', '_')}',
      brand: primaryCategory,
      categoryType: 'tertiary',
      sectionName: sectionName,
      parent: {
        'primary': primaryCategory,
        'secondary': parentSecondaryCategoryName,
        'section': sectionName,
      },
    );
  }

  /// Create a meta item (like "Shop All", "New In")
  factory CatalogItem.fromMetaItem(
    String metaItemName,
    String parentSecondaryCategoryName,
    String primaryCategory,
  ) {
    final slug =
        '${primaryCategory.toLowerCase()}-${parentSecondaryCategoryName.toLowerCase()}-${metaItemName.toLowerCase()}'
            .replaceAll(' ', '-');

    return CatalogItem(
      id: slug,
      name: metaItemName,
      displayName: metaItemName,
      slug: slug,
      parentId:
          '${primaryCategory.toLowerCase()}_${parentSecondaryCategoryName.toLowerCase().replaceAll(' ', '_')}',
      brand: primaryCategory,
      categoryType: 'meta',
      parent: {
        'primary': primaryCategory,
        'secondary': parentSecondaryCategoryName,
      },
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
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      metaItems: List<String>.from(json['metaItems'] ?? []),
      sections: json['sections'] != null
          ? Map<String, List<String>>.from(
              json['sections'].map(
                (key, value) => MapEntry(key, List<String>.from(value ?? [])),
              ),
            )
          : {},
      categoryType: json['categoryType'],
      sectionName: json['sectionName'] ?? json['parent']?['section'],
      urls: json['urls'],
      breadcrumbs: json['breadcrumbs'] != null
          ? List<Map<String, String>>.from(
              (json['breadcrumbs'] as List).map(
                (item) => Map<String, String>.from(item),
              ),
            )
          : [],
      parent: json['parent'] != null
          ? Map<String, String>.from(json['parent'])
          : null,
      subcategories: json['subcategories'] != null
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

  /// Get all child categories recursively
  List<CatalogItem> getAllChildren() {
    List<CatalogItem> children = [];

    // Add direct subcategories
    children.addAll(subcategories);

    // Add children from sections
    sections.forEach((sectionName, items) {
      for (String item in items) {
        children.add(
          CatalogItem.fromSectionItem(item, name, sectionName, brand ?? ''),
        );
      }
    });

    // Add meta items
    for (String metaItem in metaItems) {
      children.add(CatalogItem.fromMetaItem(metaItem, name, brand ?? ''));
    }

    // Recursively add children of children
    for (CatalogItem child in List.from(children)) {
      children.addAll(child.getAllChildren());
    }

    return children;
  }

  /// Check if this category has children (tertiary categories)
  bool get hasChildren =>
      subcategories.isNotEmpty || sections.isNotEmpty || metaItems.isNotEmpty;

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

  /// Check if this is a tertiary category
  bool get isTertiaryCategory => categoryType == 'tertiary';

  /// Check if this is a meta item (like "Shop All", "New In")
  bool get isMetaItem => categoryType == 'meta';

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
