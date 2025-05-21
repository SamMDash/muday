
/// Model for recommended product data
class RecommendedProduct {
  final String id;
  final String name;
  final String description;
  final double price;
  final List<String> images;
  final String category;
  final String brand;  // Changed from String? to String
  final double? discount;
  final double rating;
  final int numReviews;
  final int countInStock;
  final List<String> color;  // Changed from String? to List<String>
  final String material;  // Changed from String? to String
  final String recommendationReason;
  final double? recommendationScore;

  RecommendedProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.category,
    required this.brand,
    this.discount,
    required this.rating,
    required this.numReviews,
    required this.countInStock,
    required this.color,
    required this.material,
    required this.recommendationReason,
    this.recommendationScore,
  });

  /// Get image URL or placeholder
  String get imageUrl => images.isNotEmpty ? images[0] : '';

  /// Maps recommendation reason codes to user-friendly descriptions
  String getReasonDescription() {
    switch (recommendationReason) {
      case 'wishlisted':
        return 'From Your Wishlist';
      case 'purchased':
        return 'Based On Your Purchases';
      case 'categoryInterest':
        return 'Categories You Like';
      case 'viewed':
        return 'Recently Viewed';
      case 'similar':
        return 'You Might Also Like';
      case 'newArrival':
        return 'New Arrivals';
      case 'trending':
        return 'Trending Now';
      default:
        return 'Recommended For You';
    }
  }

  /// Calculate the discounted price if applicable
  double get finalPrice => discount != null ? price * (1 - discount!) : price;

  /// Create from JSON map
  factory RecommendedProduct.fromJson(Map<String, dynamic> json) {
    return RecommendedProduct(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      images: List<String>.from(json['images'] ?? []),
      category: json['category'] ?? '',
      brand: json['brand'] ?? '',  // Default empty string instead of null
      discount: json['discount'] != null ? (json['discount'] as num).toDouble() : null,
      rating: (json['rating'] ?? 0).toDouble(),
      numReviews: json['numReviews'] ?? 0,
      countInStock: json['countInStock'] ?? 0,
      color: json['color'] != null 
        ? (json['color'] is List ? List<String>.from(json['color']) : [json['color'].toString()])
        : [], // Convert to List<String> or use empty list
      material: json['material'] ?? '',  // Default empty string instead of null
      recommendationReason: json['recommendationReason'] ?? 'trending',
      recommendationScore: json['recommendationScore'] != null 
          ? (json['recommendationScore'] as num).toDouble()
          : null,
    );
  }
}