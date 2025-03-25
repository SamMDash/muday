class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> color;
  final List<String> images;
  final String brand;
  final int countInStock;
  final double rating;
  final int numReviews;
  final String material;
  final List<String> size;
  final bool featured;
  final bool isOnSale;
  final double salePrice;
  final int discount;
  final String createdAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.color,
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.material,
    required this.size,
    required this.featured,
    required this.isOnSale,
    required this.salePrice,
    required this.discount,
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      category: json['category'] ?? '',
      color: List<String>.from(json['color'] ?? []),
      images: List<String>.from(json['images'] ?? []),
      brand: json['brand'] ?? '',
      countInStock: json['countInStock'] ?? 0,
      rating: (json['rating'] ?? 0).toDouble(),
      numReviews: json['numReviews'] ?? 0,
      material: json['material'] ?? '',
      size: List<String>.from(json['size'] ?? []),
      featured: json['featured'] ?? false,
      isOnSale: json['isOnSale'] ?? false,
      salePrice: (json['salePrice'] ?? 0).toDouble(),
      discount: json['discount'] ?? 0,
      createdAt: json['createdAt'] ?? '',
    );
  }
}