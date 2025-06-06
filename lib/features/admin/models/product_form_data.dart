class ProductFormData {
  final String? id;
  final String name;
  final String description;
  final double price;
  final List<String> images;
  
  // Category & Brand
  final String brand;
  final String category;
  final String subcategory;
  
  // Classification
  final bool isNewIn;
  final bool isFeatured;
  final bool isBestseller;
  
  // Inventory
  final int stock;
  final bool isActive;
  
  // Additional
  final List<String> sizes;
  final List<String> colors;
  final List<String> tags;

  const ProductFormData({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.brand,
    required this.category,
    required this.subcategory,
    required this.isNewIn,
    required this.isFeatured,
    required this.isBestseller,
    required this.stock,
    required this.isActive,
    required this.sizes,
    required this.colors,
    required this.tags,
  });

  ProductFormData copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    List<String>? images,
    String? brand,
    String? category,
    String? subcategory,
    bool? isNewIn,
    bool? isFeatured,
    bool? isBestseller,
    int? stock,
    bool? isActive,
    List<String>? sizes,
    List<String>? colors,
    List<String>? tags,
  }) {
    return ProductFormData(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      images: images ?? this.images,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      isNewIn: isNewIn ?? this.isNewIn,
      isFeatured: isFeatured ?? this.isFeatured,
      isBestseller: isBestseller ?? this.isBestseller,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'images': images,
      'brand': brand,
      'category': category,
      'subcategory': subcategory,
      'isNewIn': isNewIn,
      'isFeatured': isFeatured,
      'isBestseller': isBestseller,
      'stock': stock,
      'isActive': isActive,
      'sizes': sizes,
      'colors': colors,
      'tags': tags,
    };
  }

  factory ProductFormData.fromJson(Map<String, dynamic> json) {
    return ProductFormData(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      images: List<String>.from(json['images'] ?? []),
      brand: json['brand'] ?? '',
      category: json['category'] ?? '',
      subcategory: json['subcategory'] ?? '',
      isNewIn: json['isNewIn'] ?? false,
      isFeatured: json['isFeatured'] ?? false,
      isBestseller: json['isBestseller'] ?? false,
      stock: json['stock'] ?? 0,
      isActive: json['isActive'] ?? true,
      sizes: List<String>.from(json['sizes'] ?? []),
      colors: List<String>.from(json['colors'] ?? []),
      tags: List<String>.from(json['tags'] ?? []),
    );
  }
}
