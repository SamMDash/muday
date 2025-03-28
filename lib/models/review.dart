import 'package:flutter/foundation.dart';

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

  /// Constructor
  Review({
    required this.id,
    required this.userId,
    required this.userName,
    required this.productId,
    required this.rating,
    required this.title,
    required this.comment,
    this.userImage,
    required this.createdAt,
    required this.updatedAt,
    this.helpfulCount = 0,
    this.isHelpful = false,
  });

  /// Create a Review from JSON
  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'],
      userId: json['userId'],
      userName: json['userName'],
      productId: json['productId'],
      rating: (json['rating'] is int) 
          ? (json['rating'] as int).toDouble() 
          : json['rating'],
      title: json['title'],
      comment: json['comment'],
      userImage: json['userImage'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      helpfulCount: json['helpfulCount'] ?? 0,
      isHelpful: json['isHelpful'] ?? false,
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
      'userImage': userImage,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'helpfulCount': helpfulCount,
      'isHelpful': isHelpful,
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
    String? userImage,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? helpfulCount,
    bool? isHelpful,
  }) {
    return Review(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      productId: productId ?? this.productId,
      rating: rating ?? this.rating,
      title: title ?? this.title,
      comment: comment ?? this.comment,
      userImage: userImage ?? this.userImage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      isHelpful: isHelpful ?? this.isHelpful,
    );
  }
}