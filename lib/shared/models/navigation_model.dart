/// Catalog Item Model for store navigation
/// This model handles both flat categories and hierarchical structures
class CatalogItem {
  final String id;
  final String name;
  final String? parentId;
  final String? brand;
  final bool isSelected;
  final bool isVisible;
  final int displayOrder;
  final String? description;
  final String? iconUrl;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  
  // Fashion Nova specific fields
  final List<String> metaItems; // "Shop All", "New In", etc.
  final Map<String, List<String>> sections; // Grouped subcategories
  final String? categoryType; // 'main', 'subcategory', 'meta'
  final String? sectionName; // Which section this belongs to
  
  // Hierarchical structure (for backward compatibility)
  final List<CatalogItem> subcategories;
  
  const CatalogItem({
    required this.id,
    required this.name,
    this.parentId,
    this.brand,
    this.isSelected = false,
    this.isVisible = true,
    this.displayOrder = 0,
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
    this.subcategories = const [],
  });
  
  /// Create from Fashion Nova JSON structure
  factory CatalogItem.fromFashionNovaJson(
    String categoryName, 
    Map<String, dynamic> categoryData, 
    String brand,
  ) {
    return CatalogItem(
      id: '${brand.toLowerCase()}_${categoryName.toLowerCase().replaceAll(' ', '_')}',
      name: categoryName,
      brand: brand,
      metaItems: List<String>.from(categoryData['metaItems'] ?? []),
      sections: Map<String, List<String>>.from(
        (categoryData['sections'] ?? {}).map(
          (key, value) => MapEntry(key, List<String>.from(value)),
        ),
      ),
      categoryType: 'main',
    );
  }
  
  /// Create a subcategory from section data
  factory CatalogItem.fromSectionItem(
    String itemName,
    String parentCategoryName,
    String sectionName,
    String brand,
  ) {
    return CatalogItem(
      id: '${brand.toLowerCase()}_${parentCategoryName.toLowerCase().replaceAll(' ', '_')}_${itemName.toLowerCase().replaceAll(' ', '_')}',
      name: itemName,
      parentId: '${brand.toLowerCase()}_${parentCategoryName.toLowerCase().replaceAll(' ', '_')}',
      brand: brand,
      categoryType: 'subcategory',
      sectionName: sectionName,
    );
  }
  
  /// Create a meta item (like "Shop All")
  factory CatalogItem.fromMetaItem(
    String metaItemName,
    String parentCategoryName,
    String brand,
  ) {
    return CatalogItem(
      id: '${brand.toLowerCase()}_${parentCategoryName.toLowerCase().replaceAll(' ', '_')}_${metaItemName.toLowerCase().replaceAll(' ', '_')}',
      name: metaItemName,
      parentId: '${brand.toLowerCase()}_${parentCategoryName.toLowerCase().replaceAll(' ', '_')}',
      brand: brand,
      categoryType: 'meta',
    );
  }
  
  /// Create from API JSON response
  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      parentId: json['parentId'],
      brand: json['brand'],
      isSelected: json['isSelected'] ?? false,
      isVisible: json['isVisible'] ?? true,
      displayOrder: json['displayOrder'] ?? 0,
      description: json['description'],
      iconUrl: json['iconUrl'],
      imageUrl: json['imageUrl'],
      metadata: json['metadata'],
      tags: List<String>.from(json['tags'] ?? []),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      metaItems: List<String>.from(json['metaItems'] ?? []),
      sections: json['sections'] != null 
        ? Map<String, List<String>>.from(
            json['sections'].map(
              (key, value) => MapEntry(key, List<String>.from(value)),
            ),
          )
        : {},
      categoryType: json['categoryType'],
      sectionName: json['sectionName'],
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
    String? parentId,
    String? brand,
    bool? isSelected,
    bool? isVisible,
    int? displayOrder,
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
    List<CatalogItem>? subcategories,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
      brand: brand ?? this.brand,
      isSelected: isSelected ?? this.isSelected,
      isVisible: isVisible ?? this.isVisible,
      displayOrder: displayOrder ?? this.displayOrder,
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
        children.add(CatalogItem.fromSectionItem(item, name, sectionName, brand ?? ''));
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
  
  /// Check if this category has children
  bool get hasChildren => subcategories.isNotEmpty || sections.isNotEmpty || metaItems.isNotEmpty;
  
  /// Check if category should be highlighted (for special styling)
  bool get isHighlighted {
    const highlightedCategories = ['SALE', 'NOVA DEALS', 'SWIM', 'BEAUTY'];
    return highlightedCategories.contains(name.toUpperCase());
  }
  
  /// Get highlight color for special categories
  String? get highlightColor {
    switch (name.toUpperCase()) {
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
  
  /// Check if this is a main category (not a subcategory)
  bool get isMainCategory => categoryType == 'main' || parentId == null;
  
  /// Check if this is a meta item (like "Shop All")
  bool get isMetaItem => categoryType == 'meta';
  
  /// Check if this is a subcategory
  bool get isSubcategory => categoryType == 'subcategory';
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
  
  @override
  String toString() => 'CatalogItem(id: $id, name: $name, brand: $brand, type: $categoryType)';
}
