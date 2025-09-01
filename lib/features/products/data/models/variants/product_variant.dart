import 'package:json_annotation/json_annotation.dart';

part 'product_variant.g.dart';

@JsonSerializable()
class ProductVariant {
  final String id;
  final String productId;
  final String sku;
  final String size;
  final String color;
  final String? material;
  final double price;
  final double? compareAtPrice; // Original price for discount display
  final int stock;
  final int minStock; // Minimum stock threshold
  final String? barcode;
  final double? weight;
  final Map<String, String>? dimensions; // width, height, depth
  final String? imageUrl; // Specific image for this variant
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProductVariant({
    required this.id,
    required this.productId,
    required this.sku,
    required this.size,
    required this.color,
    this.material,
    required this.price,
    this.compareAtPrice,
    required this.stock,
    this.minStock = 5,
    this.barcode,
    this.weight,
    this.dimensions,
    this.imageUrl,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => _$ProductVariantFromJson(json);
  Map<String, dynamic> toJson() => _$ProductVariantToJson(this);

  ProductVariant copyWith({
    String? id,
    String? productId,
    String? sku,
    String? size,
    String? color,
    String? material,
    double? price,
    double? compareAtPrice,
    int? stock,
    int? minStock,
    String? barcode,
    double? weight,
    Map<String, String>? dimensions,
    String? imageUrl,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      sku: sku ?? this.sku,
      size: size ?? this.size,
      color: color ?? this.color,
      material: material ?? this.material,
      price: price ?? this.price,
      compareAtPrice: compareAtPrice ?? this.compareAtPrice,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      barcode: barcode ?? this.barcode,
      weight: weight ?? this.weight,
      dimensions: dimensions ?? this.dimensions,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Getters for convenient access
  bool get isInStock => stock > 0 && isActive;
  bool get isLowStock => stock <= minStock && stock > 0;
  bool get isOutOfStock => stock <= 0;
  double get discountPercentage => compareAtPrice != null && compareAtPrice! > price 
      ? ((compareAtPrice! - price) / compareAtPrice! * 100) 
      : 0;
  bool get hasDiscount => discountPercentage > 0;

  // Display helpers
  String get displayName => '$color / $size${material != null ? ' / $material' : ''}';
  String get stockStatus {
    if (isOutOfStock) return 'Out of Stock';
    if (isLowStock) return 'Low Stock';
    return 'In Stock';
  }

  @override
  String toString() => 'ProductVariant(id: $id, sku: $sku, displayName: $displayName, stock: $stock)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductVariant && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

@JsonSerializable()
class VariantOption {
  final String type; // 'color', 'size', 'material'
  final String value;
  final String? displayName;
  final String? hexColor; // For color options
  final String? imageUrl; // For visual representation
  final bool isAvailable;
  final int sortOrder;

  VariantOption({
    required this.type,
    required this.value,
    this.displayName,
    this.hexColor,
    this.imageUrl,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  factory VariantOption.fromJson(Map<String, dynamic> json) => _$VariantOptionFromJson(json);
  Map<String, dynamic> toJson() => _$VariantOptionToJson(this);

  String get display => displayName ?? value;

  @override
  String toString() => 'VariantOption(type: $type, value: $value, display: $display)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VariantOption && other.type == type && other.value == value;
  }

  @override
  int get hashCode => '$type:$value'.hashCode;
}

@JsonSerializable()
class ProductWithVariants {
  final String id;
  final String name;
  final String description;
  final String category;
  final String brand;
  final List<String> images;
  final double rating;
  final int numReviews;
  final List<ProductVariant> variants;
  final List<VariantOption> availableColors;
  final List<VariantOption> availableSizes;
  final List<VariantOption> availableMaterials;
  final ProductVariant? selectedVariant;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProductWithVariants({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.brand,
    required this.images,
    required this.rating,
    required this.numReviews,
    required this.variants,
    required this.availableColors,
    required this.availableSizes,
    required this.availableMaterials,
    this.selectedVariant,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductWithVariants.fromJson(Map<String, dynamic> json) => _$ProductWithVariantsFromJson(json);
  Map<String, dynamic> toJson() => _$ProductWithVariantsToJson(this);

  // Convenience getters
  double get minPrice => variants.isEmpty ? 0 : variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  double get maxPrice => variants.isEmpty ? 0 : variants.map((v) => v.price).reduce((a, b) => a > b ? a : b);
  bool get hasVariantPricing => minPrice != maxPrice;
  String get priceRange => hasVariantPricing ? '\$${minPrice.toStringAsFixed(2)} - \$${maxPrice.toStringAsFixed(2)}' : '\$${minPrice.toStringAsFixed(2)}';
  
  int get totalStock => variants.fold(0, (sum, variant) => sum + variant.stock);
  bool get isInStock => variants.any((variant) => variant.isInStock);
  bool get hasLowStock => variants.any((variant) => variant.isLowStock);
  
  List<ProductVariant> get availableVariants => variants.where((v) => v.isInStock).toList();
  List<ProductVariant> get outOfStockVariants => variants.where((v) => v.isOutOfStock).toList();

  ProductVariant? getVariantBySizeAndColor(String size, String color) {
    try {
      return variants.firstWhere(
        (variant) => variant.size == size && variant.color == color && variant.isActive,
      );
    } catch (e) {
      return null;
    }
  }

  List<ProductVariant> getVariantsByColor(String color) {
    return variants.where((variant) => variant.color == color && variant.isActive).toList();
  }

  List<ProductVariant> getVariantsBySize(String size) {
    return variants.where((variant) => variant.size == size && variant.isActive).toList();
  }

  ProductWithVariants copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    String? brand,
    List<String>? images,
    double? rating,
    int? numReviews,
    List<ProductVariant>? variants,
    List<VariantOption>? availableColors,
    List<VariantOption>? availableSizes,
    List<VariantOption>? availableMaterials,
    ProductVariant? selectedVariant,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductWithVariants(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      images: images ?? this.images,
      rating: rating ?? this.rating,
      numReviews: numReviews ?? this.numReviews,
      variants: variants ?? this.variants,
      availableColors: availableColors ?? this.availableColors,
      availableSizes: availableSizes ?? this.availableSizes,
      availableMaterials: availableMaterials ?? this.availableMaterials,
      selectedVariant: selectedVariant ?? this.selectedVariant,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}