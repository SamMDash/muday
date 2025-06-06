/// Model for comprehensive product options used by sellers when adding products
class ProductOptions {
  final List<String> categories;
  final List<String> brands;
  final List<String> sizes;
  final List<String> colors;
  final List<String> materials;
  final List<String> mainCategories;
  final List<String> subCategories;
  final List<String> sections;
  final List<String> styles;
  final List<String> occasions;
  final List<String> tags;
  final Map<String, dynamic> hierarchicalCategories;

  const ProductOptions({
    required this.categories,
    required this.brands,
    required this.sizes,
    required this.colors,
    required this.materials,
    required this.mainCategories,
    required this.subCategories,
    required this.sections,
    required this.styles,
    required this.occasions,
    required this.tags,
    required this.hierarchicalCategories,
  });

  factory ProductOptions.fromJson(Map<String, dynamic> json) {
    return ProductOptions(
      categories: (json['categories'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      brands: (json['brands'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      sizes: (json['sizes'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      colors: (json['colors'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      materials: (json['materials'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      mainCategories: (json['mainCategories'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      subCategories: (json['subCategories'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      sections: (json['sections'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      styles: (json['styles'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      occasions: (json['occasions'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      tags: (json['tags'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList() ?? [],
      hierarchicalCategories: (json['hierarchicalCategories'] as Map<String, dynamic>?) ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categories': categories,
      'brands': brands,
      'sizes': sizes,
      'colors': colors,
      'materials': materials,
      'mainCategories': mainCategories,
      'subCategories': subCategories,
      'sections': sections,
      'styles': styles,
      'occasions': occasions,
      'tags': tags,
      'hierarchicalCategories': hierarchicalCategories,
    };
  }

  ProductOptions copyWith({
    List<String>? categories,
    List<String>? brands,
    List<String>? sizes,
    List<String>? colors,
    List<String>? materials,
    List<String>? mainCategories,
    List<String>? subCategories,
    List<String>? sections,
    List<String>? styles,
    List<String>? occasions,
    List<String>? tags,
    Map<String, dynamic>? hierarchicalCategories,
  }) {
    return ProductOptions(
      categories: categories ?? this.categories,
      brands: brands ?? this.brands,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      materials: materials ?? this.materials,
      mainCategories: mainCategories ?? this.mainCategories,
      subCategories: subCategories ?? this.subCategories,
      sections: sections ?? this.sections,
      styles: styles ?? this.styles,
      occasions: occasions ?? this.occasions,
      tags: tags ?? this.tags,
      hierarchicalCategories: hierarchicalCategories ?? this.hierarchicalCategories,
    );
  }
  @override
  String toString() {
    return 'ProductOptions(categories: ${categories.length}, brands: ${brands.length}, sizes: ${sizes.length}, colors: ${colors.length}, materials: ${materials.length}, mainCategories: ${mainCategories.length}, subCategories: ${subCategories.length}, sections: ${sections.length}, styles: ${styles.length}, occasions: ${occasions.length}, tags: ${tags.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductOptions &&
        other.categories == categories &&
        other.brands == brands &&
        other.sizes == sizes &&
        other.colors == colors &&
        other.materials == materials &&
        other.mainCategories == mainCategories &&
        other.subCategories == subCategories &&
        other.sections == sections &&
        other.styles == styles &&
        other.occasions == occasions &&
        other.tags == tags &&
        other.hierarchicalCategories == hierarchicalCategories;
  }

  @override
  int get hashCode {
    return categories.hashCode ^
        brands.hashCode ^
        sizes.hashCode ^
        colors.hashCode ^
        materials.hashCode ^
        mainCategories.hashCode ^
        subCategories.hashCode ^
        sections.hashCode ^
        styles.hashCode ^
        occasions.hashCode ^
        tags.hashCode ^
        hierarchicalCategories.hashCode;
  }

  /// Check if any options are available
  bool get hasAnyOptions {
    return categories.isNotEmpty ||
        brands.isNotEmpty ||
        sizes.isNotEmpty ||
        colors.isNotEmpty ||
        materials.isNotEmpty ||
        mainCategories.isNotEmpty ||
        subCategories.isNotEmpty ||
        sections.isNotEmpty ||
        styles.isNotEmpty ||
        occasions.isNotEmpty ||
        tags.isNotEmpty;
  }

  /// Get total number of available options
  int get totalOptionsCount {
    return categories.length +
        brands.length +
        sizes.length +
        colors.length +
        materials.length +
        mainCategories.length +
        subCategories.length +
        sections.length +
        styles.length +
        occasions.length +
        tags.length;
  }

  /// Get subcategories for a given main category
  List<String> getSubCategoriesFor(String mainCategory) {
    if (hierarchicalCategories.containsKey(mainCategory)) {
      final categoryData = hierarchicalCategories[mainCategory] as Map<String, dynamic>?;
      if (categoryData != null && categoryData.containsKey('subCategories')) {
        return (categoryData['subCategories'] as Map<String, dynamic>).keys.toList();
      }
    }
    return [];
  }

  /// Get sections for a given main category and subcategory
  List<String> getSectionsFor(String mainCategory, String subCategory) {
    if (hierarchicalCategories.containsKey(mainCategory)) {
      final categoryData = hierarchicalCategories[mainCategory] as Map<String, dynamic>?;
      if (categoryData != null && 
          categoryData.containsKey('subCategories') && 
          categoryData['subCategories'] is Map<String, dynamic>) {
        final subCategories = categoryData['subCategories'] as Map<String, dynamic>;
        if (subCategories.containsKey(subCategory)) {
          final subCategoryData = subCategories[subCategory];
          if (subCategoryData is List) {
            return subCategoryData.map((e) => e.toString()).toList();
          }
        }
      }
    }
    return [];
  }
}
