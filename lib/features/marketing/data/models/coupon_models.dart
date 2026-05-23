import 'package:flutter/material.dart';

/// Represents a coupon/discount code in the e-commerce system
class Coupon {
  final String id;
  final String code;
  final String title;
  final String description;
  final CouponType type;
  final double value;
  final double? minimumOrderValue;
  final double? maximumDiscount;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final int? usageLimit;
  final int usageCount;
  final bool isActive;
  final List<String> applicableCategories;
  final List<String> applicableProducts;
  final List<String> excludedProducts;
  final bool isFirstTimeOnly;
  final bool isPublic;
  final DateTime createdAt;
  final DateTime updatedAt;

  Coupon({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.value,
    this.minimumOrderValue,
    this.maximumDiscount,
    this.validFrom,
    this.validUntil,
    this.usageLimit,
    required this.usageCount,
    required this.isActive,
    required this.applicableCategories,
    required this.applicableProducts,
    required this.excludedProducts,
    required this.isFirstTimeOnly,
    required this.isPublic,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'] ?? json['_id'] ?? '',
      code: json['code'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      type: CouponType.values.firstWhere(
        (e) => e.name == (json['type'] ?? 'percentage'),
        orElse: () => CouponType.percentage,
      ),
      value: (json['value'] ?? 0).toDouble(),
      minimumOrderValue: (json['minimumOrderValue'] ?? json['minimum_order_value'])?.toDouble(),
      maximumDiscount: (json['maximumDiscount'] ?? json['maximum_discount'])?.toDouble(),
      validFrom:
          (json['validFrom'] ?? json['valid_from']) != null ? DateTime.parse((json['validFrom'] ?? json['valid_from'])) : null,
      validUntil:
          (json['validUntil'] ?? json['valid_until']) != null
              ? DateTime.parse((json['validUntil'] ?? json['valid_until']))
              : null,
      usageLimit: (json['usageLimit'] ?? json['usage_limit'])?.toInt(),
      usageCount: json['usageCount'] ?? json['usage_count'] ?? 0,
      isActive: json['isActive'] ?? json['is_active'] ?? false,
      applicableCategories: List<String>.from(
        json['applicableCategories'] ?? json['applicable_categories'] ?? [],
      ),
      applicableProducts: List<String>.from(json['applicableProducts'] ?? json['applicable_products'] ?? []),
      excludedProducts: List<String>.from(json['excludedProducts'] ?? json['excluded_products'] ?? []),
      isFirstTimeOnly: json['isFirstTimeOnly'] ?? json['is_first_time_only'] ?? false,
      isPublic: json['isPublic'] ?? json['is_public'] ?? true,
      createdAt: DateTime.parse(
        json['createdAt'] ?? json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] ?? json['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'title': title,
      'description': description,
      'type': type.name,
      'value': value,
      'minimumOrderValue': minimumOrderValue,
      'maximumDiscount': maximumDiscount,
      'validFrom': validFrom?.toIso8601String(),
      'validUntil': validUntil?.toIso8601String(),
      'usageLimit': usageLimit,
      'usageCount': usageCount,
      'isActive': isActive,
      'applicableCategories': applicableCategories,
      'applicableProducts': applicableProducts,
      'excludedProducts': excludedProducts,
      'isFirstTimeOnly': isFirstTimeOnly,
      'isPublic': isPublic,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Check if the coupon is currently valid
  bool get isValid {
    if (!isActive) return false;

    final now = DateTime.now();

    if (validFrom != null && now.isBefore(validFrom!)) return false;
    if (validUntil != null && now.isAfter(validUntil!)) return false;
    if (usageLimit != null && usageCount >= usageLimit!) return false;

    return true;
  }

  /// Check if the coupon is expired
  bool get isExpired {
    if (validUntil == null) return false;
    return DateTime.now().isAfter(validUntil!);
  }

  /// Check if the coupon has reached its usage limit
  bool get isUsageLimitReached {
    if (usageLimit == null) return false;
    return usageCount >= usageLimit!;
  }

  /// Calculate discount amount for a given order value
  double calculateDiscount(
    double orderValue, {
    List<String> productIds = const [],
  }) {
    if (!isValid) return 0.0;

    // Check minimum order value
    if (minimumOrderValue != null && orderValue < minimumOrderValue!) {
      return 0.0;
    }

    // Check if products are applicable (if specified)
    if (applicableProducts.isNotEmpty) {
      final hasApplicableProducts = productIds.any(
        (id) => applicableProducts.contains(id),
      );
      if (!hasApplicableProducts) return 0.0;
    }

    // Check excluded products
    if (excludedProducts.isNotEmpty) {
      final hasExcludedProducts = productIds.any(
        (id) => excludedProducts.contains(id),
      );
      if (hasExcludedProducts) return 0.0;
    }

    double discount = 0.0;

    switch (type) {
      case CouponType.percentage:
        discount = orderValue * (value / 100);
        break;
      case CouponType.fixedAmount:
        discount = value;
        break;
      case CouponType.buyOneGetOne:
        // BOGO logic would need product-specific implementation
        // This is a placeholder for the discount calculation
        discount = 0.0;
        break;
    }

    // Apply maximum discount limit if specified
    if (maximumDiscount != null && discount > maximumDiscount!) {
      discount = maximumDiscount!;
    }

    return discount;
  }

  /// Get display text for coupon type and value
  String get discountDisplayText {
    switch (type) {
      case CouponType.percentage:
        return '${value.toInt()}% OFF';
      case CouponType.fixedAmount:
        return '\$${value.toStringAsFixed(2)} OFF';
      case CouponType.buyOneGetOne:
        return 'BOGO';
    }
  }

  /// Get color for coupon based on type
  Color get typeColor {
    switch (type) {
      case CouponType.percentage:
        return Colors.green;
      case CouponType.fixedAmount:
        return Colors.blue;
      case CouponType.buyOneGetOne:
        return Colors.purple;
    }
  }

  /// Create a copy with updated fields
  Coupon copyWith({
    String? id,
    String? code,
    String? title,
    String? description,
    CouponType? type,
    double? value,
    double? minimumOrderValue,
    double? maximumDiscount,
    DateTime? validFrom,
    DateTime? validUntil,
    int? usageLimit,
    int? usageCount,
    bool? isActive,
    List<String>? applicableCategories,
    List<String>? applicableProducts,
    List<String>? excludedProducts,
    bool? isFirstTimeOnly,
    bool? isPublic,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Coupon(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      value: value ?? this.value,
      minimumOrderValue: minimumOrderValue ?? this.minimumOrderValue,
      maximumDiscount: maximumDiscount ?? this.maximumDiscount,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
      usageLimit: usageLimit ?? this.usageLimit,
      usageCount: usageCount ?? this.usageCount,
      isActive: isActive ?? this.isActive,
      applicableCategories: applicableCategories ?? this.applicableCategories,
      applicableProducts: applicableProducts ?? this.applicableProducts,
      excludedProducts: excludedProducts ?? this.excludedProducts,
      isFirstTimeOnly: isFirstTimeOnly ?? this.isFirstTimeOnly,
      isPublic: isPublic ?? this.isPublic,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Types of coupons available in the system
enum CouponType {
  percentage, // 10% OFF
  fixedAmount, // $5 OFF
  buyOneGetOne, // BOGO
}

/// Represents the result of applying a coupon to an order
class CouponApplication {
  final Coupon coupon;
  final double discountAmount;
  final bool isSuccessful;
  final String? errorMessage;
  final double originalAmount;
  final double finalAmount;

  CouponApplication({
    required this.coupon,
    required this.discountAmount,
    required this.isSuccessful,
    this.errorMessage,
    required this.originalAmount,
    required this.finalAmount,
  });

  factory CouponApplication.success({
    required Coupon coupon,
    required double discountAmount,
    required double originalAmount,
  }) {
    return CouponApplication(
      coupon: coupon,
      discountAmount: discountAmount,
      isSuccessful: true,
      originalAmount: originalAmount,
      finalAmount: originalAmount - discountAmount,
    );
  }

  factory CouponApplication.error({
    required Coupon coupon,
    required String errorMessage,
    required double originalAmount,
  }) {
    return CouponApplication(
      coupon: coupon,
      discountAmount: 0.0,
      isSuccessful: false,
      errorMessage: errorMessage,
      originalAmount: originalAmount,
      finalAmount: originalAmount,
    );
  }
}

/// Represents a promotional campaign
class PromotionalCampaign {
  final String id;
  final String name;
  final String description;
  final CampaignType type;
  final DateTime startDate;
  final DateTime endDate;
  final List<Coupon> coupons;
  final bool isActive;
  final int targetAudience;
  final Map<String, dynamic> rules;
  final Map<String, dynamic> analytics;

  PromotionalCampaign({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.coupons,
    required this.isActive,
    required this.targetAudience,
    required this.rules,
    required this.analytics,
  });

  factory PromotionalCampaign.fromJson(Map<String, dynamic> json) {
    return PromotionalCampaign(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: CampaignType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => CampaignType.discount,
      ),
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      coupons:
          (json['coupons'] as List? ?? [])
              .map((c) => Coupon.fromJson(c))
              .toList(),
      isActive: json['isActive'] ?? false,
      targetAudience: json['targetAudience'] ?? 0,
      rules: Map<String, dynamic>.from(json['rules'] ?? {}),
      analytics: Map<String, dynamic>.from(json['analytics'] ?? {}),
    );
  }

  bool get isCurrentlyActive {
    if (!isActive) return false;
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }
}

/// Types of promotional campaigns
enum CampaignType {
  discount,
  seasonal,
  clearance,
  newCustomer,
  loyalty,
  flashSale,
}

/// Represents a user's coupon usage history
class CouponUsage {
  final String id;
  final String userId;
  final String couponId;
  final String orderId;
  final double discountAmount;
  final DateTime usedAt;
  final Map<String, dynamic> orderDetails;

  CouponUsage({
    required this.id,
    required this.userId,
    required this.couponId,
    required this.orderId,
    required this.discountAmount,
    required this.usedAt,
    required this.orderDetails,
  });

  factory CouponUsage.fromJson(Map<String, dynamic> json) {
    return CouponUsage(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      couponId: json['couponId'] ?? '',
      orderId: json['orderId'] ?? '',
      discountAmount: (json['discountAmount'] ?? 0).toDouble(),
      usedAt: DateTime.parse(json['usedAt']),
      orderDetails: Map<String, dynamic>.from(json['orderDetails'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'couponId': couponId,
      'orderId': orderId,
      'discountAmount': discountAmount,
      'usedAt': usedAt.toIso8601String(),
      'orderDetails': orderDetails,
    };
  }
}
