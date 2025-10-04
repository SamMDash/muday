/// Seller model representing a seller/brand profile
class Seller {
  final String id;
  final String name;
  final String displayName;
  final String email;
  final String? photoUrl;
  final String? coverImageUrl;
  final String? description;
  final String? location;
  final double rating;
  final int reviewCount;
  final int productCount;
  final List<String> categories;
  final bool isVerified;
  final DateTime? joinedDate;

  Seller({
    required this.id,
    required this.name,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.coverImageUrl,
    this.description,
    this.location,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.productCount = 0,
    this.categories = const [],
    this.isVerified = false,
    this.joinedDate,
  });

  factory Seller.fromJson(Map<String, dynamic> json) {
    return Seller(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      displayName:
          json['displayName']?.toString() ?? json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      photoUrl: json['photoUrl']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      description: json['description']?.toString(),
      location: json['location']?.toString(),
      rating: (json['rating'] ?? 0.0).toDouble(),
      reviewCount: (json['reviewCount'] ?? 0) as int,
      productCount: (json['productCount'] ?? 0) as int,
      categories:
          json['categories'] != null
              ? List<String>.from(json['categories'])
              : [],
      isVerified: json['isVerified'] ?? false,
      joinedDate:
          json['joinedDate'] != null
              ? DateTime.parse(json['joinedDate'])
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'coverImageUrl': coverImageUrl,
      'description': description,
      'location': location,
      'rating': rating,
      'reviewCount': reviewCount,
      'productCount': productCount,
      'categories': categories,
      'isVerified': isVerified,
      'joinedDate': joinedDate?.toIso8601String(),
    };
  }

  Seller copyWith({
    String? id,
    String? name,
    String? displayName,
    String? email,
    String? photoUrl,
    String? coverImageUrl,
    String? description,
    String? location,
    double? rating,
    int? reviewCount,
    int? productCount,
    List<String>? categories,
    bool? isVerified,
    DateTime? joinedDate,
  }) {
    return Seller(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      description: description ?? this.description,
      location: location ?? this.location,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      productCount: productCount ?? this.productCount,
      categories: categories ?? this.categories,
      isVerified: isVerified ?? this.isVerified,
      joinedDate: joinedDate ?? this.joinedDate,
    );
  }
}
