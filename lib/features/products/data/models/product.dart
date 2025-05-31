import 'dart:developer';

/// A model class representing a product in the e-commerce application.
///
/// This class matches the server-side Product model and includes additional
/// client-side properties for UI functionality.
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> colors; // Renamed from color for consistency
  final List<String> sizes; // Added to match server model
  final List<String> images;
  final String brand;
  final int countInStock;
  final double rating;
  final int numReviews;
  final String material;
  final double? discount;
  final List<String> specifications;
  final List<Review> reviews;
  final String? thumbnailUrl;
  final bool isFeatured;
  final bool isNew;
  final String? selectedColor; // For tracking selected color
  final String? selectedSize; // Added for tracking selected size
  final String status; // Added for product approval status
  final String? sellerId; // Added for tracking seller
  final String? rejectionReason; // Added for rejected products

  /// Returns the first image URL or empty string if no images
  String get imageUrl => images.isNotEmpty ? images.first : '';
  
  /// Returns number of reviews
  int get reviewsCount => numReviews;
  
  /// Returns available stock
  int get stock => countInStock;
  
  /// Returns the discounted price if a discount is available
  double get finalPrice => discount != null && discount! > 0 
      ? price - (price * (discount! / 100))
      : price;
  
  /// Returns true if the product is in stock
  bool get isInStock => countInStock > 0;
  
  /// Backward compatibility getter for color (renamed to colors)
  List<String> get color => colors;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.colors,
    this.sizes = const [],
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.material,
    this.discount,
    required this.specifications,
    required this.reviews,
    this.thumbnailUrl,
    required this.isFeatured,
    required this.isNew,
    this.selectedColor,
    this.selectedSize,
    required this.status,
    this.sellerId,
    this.rejectionReason,
  });

  /// Creates a Product instance from a JSON map
  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      return Product(
        id: json['_id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: _toDouble(json['price']),
        category: json['category']?.toString() ?? '',
        colors: _toStringList(json['color'] ?? json['colors']), // Handle both field names
        sizes: _toStringList(json['size']), // Get sizes from server
        images: _toStringList(json['images']),
        brand: json['brand']?.toString() ?? '',
        countInStock: _toInt(json['countInStock']),
        rating: _toDouble(json['rating']),
        numReviews: _toInt(json['numReviews']),
        material: json['material']?.toString() ?? '',
        discount: json['discount'] != null ? _toDouble(json['discount']) : null,
        specifications: _toStringList(json['specifications']),
        reviews: (json['reviews'] as List<dynamic>?)?.map((reviewJson) => Review.fromJson(reviewJson)).toList() ?? [],
        thumbnailUrl: json['thumbnailUrl']?.toString(),
        isFeatured: json['featured'] ?? json['isFeatured'] ?? false, // Handle both field names
        isNew: json['isNew'] ?? false,
        selectedColor: json['selectedColor']?.toString(),
        selectedSize: json['selectedSize']?.toString(),
        status: json['status']?.toString() ?? 'active',
        sellerId: json['sellerId']?.toString(),
        rejectionReason: json['rejectionReason']?.toString(),
      );
    } catch (e) {
      log('Error parsing Product from JSON: $e');
      log('Problematic JSON: $json');
      rethrow;
    }
  }
  
  /// Converts the Product instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'category': category,
      'color': colors, // Use server field name
      'size': sizes, // Use server field name
      'images': images,
      'brand': brand,
      'countInStock': countInStock,
      'rating': rating,
      'numReviews': numReviews,
      'material': material,
      'discount': discount,
      'specifications': specifications,
      'reviews': reviews.map((review) => review.toJson()).toList(),
      'thumbnailUrl': thumbnailUrl,
      'featured': isFeatured, // Use server field name
      'isNew': isNew,
      'selectedColor': selectedColor,
      'selectedSize': selectedSize,
      'status': status,
      'sellerId': sellerId,
      'rejectionReason': rejectionReason,
    };
  }
  
  /// Creates a copy of this Product with the given fields replaced with new values
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? category,
    List<String>? colors,
    List<String>? sizes,
    List<String>? images,
    String? brand,
    int? countInStock,
    double? rating,
    int? numReviews,
    String? material,
    double? discount,
    List<String>? specifications,
    List<Review>? reviews,
    String? thumbnailUrl,
    bool? isFeatured,
    bool? isNew,
    String? selectedColor,
    String? selectedSize,
    String? status,
    String? sellerId,
    String? rejectionReason,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      colors: colors ?? this.colors,
      sizes: sizes ?? this.sizes,
      images: images ?? this.images,
      brand: brand ?? this.brand,
      countInStock: countInStock ?? this.countInStock,
      rating: rating ?? this.rating,
      numReviews: numReviews ?? this.numReviews,
      material: material ?? this.material,
      discount: discount ?? this.discount,
      specifications: specifications ?? this.specifications,
      reviews: reviews ?? this.reviews,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isFeatured: isFeatured ?? this.isFeatured,
      isNew: isNew ?? this.isNew,
      selectedColor: selectedColor ?? this.selectedColor,
      selectedSize: selectedSize ?? this.selectedSize,
      status: status ?? this.status,
      sellerId: sellerId ?? this.sellerId,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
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

/// A model class representing a product review.
class Review {
  final String id;
  final String userName;
  final String comment;
  final int rating;
  final DateTime? createdAt;

  Review({
    this.id = '',
    required this.userName,
    required this.comment,
    required this.rating,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'Anonymous',
      comment: json['comment']?.toString() ?? '',
      rating: json['rating'] != null ? Product._toInt(json['rating']) : 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userName': userName,
      'comment': comment,
      'rating': rating,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}