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
  final List<String> specifications;
  final List<Review> reviews;

  String get imageUrl => images.isNotEmpty ? images[0] : '';
  int get reviewsCount => numReviews;
  int get stock => countInStock;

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
    required this.specifications,
    required this.reviews,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      return Product(
        id: json['_id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: _toDouble(json['price']),
        category: json['category']?.toString() ?? '',
        color: _toStringList(json['color']),
        images: _toStringList(json['images']),
        brand: json['brand']?.toString() ?? '',
        countInStock: _toInt(json['countInStock']),
        rating: _toDouble(json['rating']),
        numReviews: _toInt(json['numReviews']),
        material: json['material']?.toString() ?? '',
        discount: json['discount'] != null ? _toDouble(json['discount']) : null,
        specifications: _toStringList(json['specifications']),
        reviews: (json['reviews'] as List<dynamic>?)?.map((reviewJson) => Review.fromJson(reviewJson)).toList() ?? [],
      );
    } catch (e) {
      print('Error parsing Product from JSON: $e');
      print('Problematic JSON: $json');
      rethrow;
    }
  }
  
  // Helper methods to safely convert values
  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }
  
  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
  
  static List<String> _toStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.map((item) => item?.toString() ?? '').toList();
    if (value is String) return [value];
    return [];
  }
}

class Review {
  final String userName;
  final String comment;
  final int rating;

  Review({
    required this.userName,
    required this.comment,
    required this.rating,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      userName: json['userName']?.toString() ?? 'Anonymous',
      comment: json['comment']?.toString() ?? '',
      rating: json['rating'] != null ? Product._toInt(json['rating']) : 0,
    );
  }
}