enum CouponType {
  percentage,
  fixedAmount,
  freeShipping,
  buyOneGetOne,
}

enum CouponStatus {
  active,
  expired,
  used,
  disabled,
}

class Coupon {
  final String id;
  final String code;
  final String title;
  final String description;
  final CouponType type;
  final double value; // percentage (0-100) or fixed amount
  final double? minimumOrderAmount;
  final double? maximumDiscount;
  final DateTime? expiryDate;
  final int? usageLimit;
  final int usedCount;
  final CouponStatus status;
  final List<String>? applicableCategories;
  final List<String>? excludedCategories;
  final bool isFirstTimeUserOnly;
  final DateTime createdAt;

  Coupon({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.value,
    this.minimumOrderAmount,
    this.maximumDiscount,
    this.expiryDate,
    this.usageLimit,
    this.usedCount = 0,
    this.status = CouponStatus.active,
    this.applicableCategories,
    this.excludedCategories,
    this.isFirstTimeUserOnly = false,
    required this.createdAt,
  });

  bool get isValid {
    if (status != CouponStatus.active) return false;
    if (expiryDate != null && DateTime.now().isAfter(expiryDate!)) return false;
    if (usageLimit != null && usedCount >= usageLimit!) return false;
    return true;
  }

  bool get isExpiringSoon {
    if (expiryDate == null) return false;
    final daysUntilExpiry = expiryDate!.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 3;
  }

  double calculateDiscount(double orderAmount, List<String> itemCategories) {
    if (!isValid) return 0.0;
    
    // Check minimum order amount
    if (minimumOrderAmount != null && orderAmount < minimumOrderAmount!) {
      return 0.0;
    }

    // Check applicable categories
    if (applicableCategories != null && applicableCategories!.isNotEmpty) {
      final hasApplicableItem = itemCategories.any((category) => 
          applicableCategories!.contains(category));
      if (!hasApplicableItem) return 0.0;
    }

    // Check excluded categories
    if (excludedCategories != null && excludedCategories!.isNotEmpty) {
      final hasExcludedItem = itemCategories.any((category) => 
          excludedCategories!.contains(category));
      if (hasExcludedItem) return 0.0;
    }

    double discount = 0.0;
    
    switch (type) {
      case CouponType.percentage:
        discount = orderAmount * (value / 100);
        if (maximumDiscount != null && discount > maximumDiscount!) {
          discount = maximumDiscount!;
        }
        break;
      case CouponType.fixedAmount:
        discount = value;
        break;
      case CouponType.freeShipping:
        // This would typically be handled separately in shipping calculation
        discount = 0.0; // Shipping discount handled elsewhere
        break;
      case CouponType.buyOneGetOne:
        // BOGO logic would be more complex and product-specific
        discount = 0.0; // Simplified for this example
        break;
    }

    return discount;
  }

  String get discountText {
    switch (type) {
      case CouponType.percentage:
        return '${value.toInt()}% OFF';
      case CouponType.fixedAmount:
        return '\$${value.toStringAsFixed(2)} OFF';
      case CouponType.freeShipping:
        return 'FREE SHIPPING';
      case CouponType.buyOneGetOne:
        return 'BUY 1 GET 1';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'title': title,
      'description': description,
      'type': type.toString(),
      'value': value,
      'minimumOrderAmount': minimumOrderAmount,
      'maximumDiscount': maximumDiscount,
      'expiryDate': expiryDate?.toIso8601String(),
      'usageLimit': usageLimit,
      'usedCount': usedCount,
      'status': status.toString(),
      'applicableCategories': applicableCategories,
      'excludedCategories': excludedCategories,
      'isFirstTimeUserOnly': isFirstTimeUserOnly,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'],
      code: json['code'],
      title: json['title'],
      description: json['description'],
      type: CouponType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => CouponType.percentage,
      ),
      value: json['value']?.toDouble() ?? 0.0,
      minimumOrderAmount: json['minimumOrderAmount']?.toDouble(),
      maximumDiscount: json['maximumDiscount']?.toDouble(),
      expiryDate: json['expiryDate'] != null 
          ? DateTime.parse(json['expiryDate']) 
          : null,
      usageLimit: json['usageLimit'],
      usedCount: json['usedCount'] ?? 0,
      status: CouponStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => CouponStatus.active,
      ),
      applicableCategories: json['applicableCategories']?.cast<String>(),
      excludedCategories: json['excludedCategories']?.cast<String>(),
      isFirstTimeUserOnly: json['isFirstTimeUserOnly'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}