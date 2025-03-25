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
  final double? discount;

  String get imageUrl => images.isNotEmpty ? images[0] : '';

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
    this.discount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['_id'],
      name: json['name'],
      description: json['description'],
      price: json['price'].toDouble(),
      category: json['category'],
      color: List<String>.from(json['color']),
      images: List<String>.from(json['images']),
      brand: json['brand'],
      countInStock: json['countInStock'],
      rating: json['rating'].toDouble(),
      numReviews: json['numReviews'],
      material: json['material'],
      discount: json['discount'] != null ? json['discount'].toDouble() : null,
    );
  }
}