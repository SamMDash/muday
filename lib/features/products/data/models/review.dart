/// Model class representing a product review
class Review {
  /// Unique identifier for the review
  final String id;

  /// User ID of the reviewer
  final String userId;

  /// User's display name
  final String userName;

  /// Product ID that was reviewed
  final String productId;

  /// Rating given (1-5)
  final double rating;

  /// Review title
  final String title;

  /// Review content/comment
  final String comment;

  /// Optional seller reply to the review
  final String? sellerReply;

  /// User's profile image URL (optional)
  final String? userImage;

  /// When the review was created
  final DateTime createdAt;

  /// When the review was last updated
  final DateTime updatedAt;

  /// Helpful votes count
  final int helpfulCount;

  /// Whether the current user marked this review as helpful
  final bool isHelpful;

  /// Legacy database compatibility only. MUDAY does not verify product purchases,
  /// so this value must never be used as a public trust indicator.
  final bool isVerifiedPurchase;

  /// Constructor
  Review({
    required this.id,
    required this.userId,
    required this.userName,
    required this.productId,
    required this.rating,
    required this.title,
    required this.comment,
    this.sellerReply,
    this.userImage,
    required this.createdAt,
    required this.updatedAt,
    this.helpfulCount = 0,
    this.isHelpful = false,
    this.isVerifiedPurchase = false,
  });

  /// Create a Review from JSON
  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      userId: (json['userId'] ?? json['user_id'])?.toString() ?? '',
      userName: (json['userName'] ?? json['user_name'])?.toString() ?? 'Anonymous',
      productId: (json['productId'] ?? json['product_id'])?.toString() ?? '',
      rating:
          (json['rating'] is int)
              ? (json['rating'] as int).toDouble()
              : ((json['rating'] as num?)?.toDouble() ?? 0.0),
      title: json['title']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
        sellerReply: json['sellerReply']?.toString() ?? json['seller_reply']?.toString(),
      userImage:
          (json['userImage'] ?? json['user_image'])?.toString(),
      createdAt:
          (json['createdAt'] ?? json['created_at']) != null
              ? DateTime.tryParse((json['createdAt'] ?? json['created_at']).toString()) ??
                  DateTime.now()
              : DateTime.now(),
      updatedAt:
          (json['updatedAt'] ?? json['updated_at']) != null
              ? DateTime.tryParse((json['updatedAt'] ?? json['updated_at']).toString()) ??
                  DateTime.now()
              : DateTime.now(),
      helpfulCount: (json['helpfulCount'] ?? json['helpful_count'] as num?)?.toInt() ?? 0,
      isHelpful: (json['isHelpful'] ?? json['is_helpful']) == true,
      isVerifiedPurchase: (json['isVerifiedPurchase'] ?? json['is_verified_purchase']) == true,
    );
  }

  /// Convert Review to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'productId': productId,
      'rating': rating,
      'title': title,
      'comment': comment,
      'sellerReply': sellerReply,
      'userImage': userImage,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'helpfulCount': helpfulCount,
      'isHelpful': isHelpful,
      'isVerifiedPurchase': isVerifiedPurchase,
    };
  }

  /// Create a copy of this Review with given fields replaced with new values
  Review copyWith({
    String? id,
    String? userId,
    String? userName,
    String? productId,
    double? rating,
    String? title,
    String? comment,
    String? sellerReply,
    String? userImage,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? helpfulCount,
    bool? isHelpful,
    bool? isVerifiedPurchase,
  }) {
    return Review(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      productId: productId ?? this.productId,
      rating: rating ?? this.rating,
      title: title ?? this.title,
      comment: comment ?? this.comment,
      sellerReply: sellerReply ?? this.sellerReply,
      userImage: userImage ?? this.userImage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      isHelpful: isHelpful ?? this.isHelpful,
      isVerifiedPurchase: isVerifiedPurchase ?? this.isVerifiedPurchase,
    );
  }
}
