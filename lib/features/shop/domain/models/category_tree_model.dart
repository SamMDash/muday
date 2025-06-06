import '../../../home/domain/models/category_model.dart';

/// Enhanced category model that supports hierarchical structure
/// and can work with both static and dynamic data sources
class CategoryTreeModel {
  final String id;
  final String name;
  final String? parentId;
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
  
  // Hierarchical structure
  final List<CategoryTreeModel> subcategories;
  final List<String> metaItems; // "Shop All", "New In", etc.
  
  const CategoryTreeModel({
    required this.id,
    required this.name,
    this.parentId,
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
    this.subcategories = const [],
    this.metaItems = const [],
  });
  
  /// Create from JSON (API response)
  factory CategoryTreeModel.fromJson(Map<String, dynamic> json) {
    return CategoryTreeModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      parentId: json['parentId'],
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
      subcategories: (json['subcategories'] as List<dynamic>?)
          ?.map((sub) => CategoryTreeModel.fromJson(sub))
          .toList() ?? [],
      metaItems: List<String>.from(json['metaItems'] ?? []),
    );
  }
  
  /// Convert to JSON (for API requests)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parentId': parentId,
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
      'subcategories': subcategories.map((sub) => sub.toJson()).toList(),
      'metaItems': metaItems,
    };
  }
  
  /// Create from legacy CategoryModel
  factory CategoryTreeModel.fromCategoryModel(
    String name, {
    bool isSelected = false,
    String? id,
  }) {
    return CategoryTreeModel(
      id: id ?? name.toLowerCase().replaceAll(' ', '_'),
      name: name,
      isSelected: isSelected,
    );
  }
  
  /// Convert to legacy CategoryModel for backward compatibility
  CategoryModel toCategoryModel() {
    return CategoryModel(
      name: name,
      isSelected: isSelected,
    );
  }
  
  CategoryTreeModel copyWith({
    String? id,
    String? name,
    String? parentId,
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
    List<CategoryTreeModel>? subcategories,
    List<String>? metaItems,
  }) {
    return CategoryTreeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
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
      subcategories: subcategories ?? this.subcategories,
      metaItems: metaItems ?? this.metaItems,
    );
  }
  
  /// Get all child categories recursively
  List<CategoryTreeModel> getAllChildren() {
    List<CategoryTreeModel> children = [];
    for (var subcategory in subcategories) {
      children.add(subcategory);
      children.addAll(subcategory.getAllChildren());
    }
    return children;
  }
  
  /// Check if this category has children
  bool get hasChildren => subcategories.isNotEmpty;
  
  /// Get depth level in the hierarchy
  int getDepthLevel(List<CategoryTreeModel> allCategories) {
    if (parentId == null) return 0;
    final parent = allCategories.firstWhere(
      (cat) => cat.id == parentId,
      orElse: () => const CategoryTreeModel(id: '', name: ''),
    );
    if (parent.id.isEmpty) return 0;
    return 1 + parent.getDepthLevel(allCategories);
  }
  
  /// Check if category is highlighted (for special styling)
  bool get isHighlighted {
    const highlightedCategories = ['SALE', 'NOVA DEALS', 'SWIM', 'NOVABEAUTY', 'NEW IN'];
    return highlightedCategories.contains(name.toUpperCase());
  }
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryTreeModel &&
          runtimeType == other.runtimeType &&
          id == other.id;
          
  @override
  int get hashCode => id.hashCode;
    @override
  String toString() => 'CategoryTreeModel(id: $id, name: $name, children: ${subcategories.length})';
}
