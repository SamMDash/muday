/// Enhanced Review model with trust and verification features
class Review {
  final String id;
  final String? userId;
  final String userName;
  final String comment;
  final int rating;
  final DateTime? createdAt;

  // Enhanced trust features
  final String? title;
  final List<String>? images;
  final bool? isVerifiedPurchase;
  final int? helpfulCount;
  final PurchaseDetails? purchaseDetails;
  final String? sellerResponse;
  final DateTime? sellerResponseDate;

  Review({
    this.id = '',
    this.userId,
    required this.userName,
    required this.comment,
    required this.rating,
    this.createdAt,
    this.title,
    this.images,
    this.isVerifiedPurchase,
    this.helpfulCount,
    this.purchaseDetails,
    this.sellerResponse,
    this.sellerResponseDate,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user_id']?.toString(),
      userName: json['userName']?.toString() ?? 'Anonymous',
      comment: json['comment']?.toString() ?? '',
      rating: json['rating'] != null ? _toInt(json['rating']) : 0,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      title: json['title']?.toString(),
      images: _toStringList(json['images']),
      isVerifiedPurchase: json['isVerifiedPurchase'] as bool?,
      helpfulCount:
          json['helpfulCount'] != null ? _toInt(json['helpfulCount']) : 0,
      purchaseDetails:
          json['purchaseDetails'] != null
              ? PurchaseDetails.fromJson(json['purchaseDetails'])
              : null,
      sellerResponse: json['sellerResponse']?.toString(),
      sellerResponseDate:
          json['sellerResponseDate'] != null
              ? DateTime.tryParse(json['sellerResponseDate'].toString())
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
      'title': title,
      'images': images,
      'isVerifiedPurchase': isVerifiedPurchase,
      'helpfulCount': helpfulCount,
      'purchaseDetails': purchaseDetails?.toJson(),
      'sellerResponse': sellerResponse,
      'sellerResponseDate': sellerResponseDate?.toIso8601String(),
    };
  }

  // Helper methods
  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  static List<String> _toStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((item) => item?.toString() ?? '').toList();
    }
    if (value is String) return [value];
    return [];
  }
}

/// Purchase details for verified purchase reviews
class PurchaseDetails {
  final String orderId;
  final DateTime purchaseDate;
  final String? variant;
  final double? pricePaid;

  PurchaseDetails({
    required this.orderId,
    required this.purchaseDate,
    this.variant,
    this.pricePaid,
  });

  factory PurchaseDetails.fromJson(Map<String, dynamic> json) {
    return PurchaseDetails(
      orderId: json['orderId']?.toString() ?? '',
      purchaseDate:
          DateTime.tryParse(json['purchaseDate']?.toString() ?? '') ??
          DateTime.now(),
      variant: json['variant']?.toString(),
      pricePaid:
          json['pricePaid'] != null ? _toDouble(json['pricePaid']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'purchaseDate': purchaseDate.toIso8601String(),
      'variant': variant,
      'pricePaid': pricePaid,
    };
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
