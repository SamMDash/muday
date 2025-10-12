/// Discount model representing a coupon or discount code
class Discount {
  final String id;
  final String code;
  final String description;
  final DiscountType type;
  final double value;
  final double minimumOrderValue;
  final double? maximumDiscount;
  final int? usageLimit;
  final int usedCount;
  final int userUsageLimit;
  final bool isActive;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Discount({
    required this.id,
    required this.code,
    required this.description,
    required this.type,
    required this.value,
    required this.minimumOrderValue,
    this.maximumDiscount,
    this.usageLimit,
    required this.usedCount,
    required this.userUsageLimit,
    required this.isActive,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create Discount from JSON response
  factory Discount.fromJson(Map<String, dynamic> json) {
    return Discount(
      id: json['_id'] ?? json['id'] ?? '',
      code: json['code'] ?? '',
      description: json['description'] ?? '',
      type: DiscountType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DiscountType.percentage,
      ),
      value: (json['value'] ?? 0).toDouble(),
      minimumOrderValue: (json['minimumOrderValue'] ?? 0).toDouble(),
      maximumDiscount:
          json['maximumDiscount'] != null
              ? json['maximumDiscount'].toDouble()
              : null,
      usageLimit: json['usageLimit'],
      usedCount: json['usedCount'] ?? 0,
      userUsageLimit: json['userUsageLimit'] ?? 1,
      isActive: json['isActive'] ?? true,
      startDate:
          json['startDate'] != null
              ? DateTime.parse(json['startDate'])
              : DateTime.now(),
      endDate:
          json['endDate'] != null
              ? DateTime.parse(json['endDate'])
              : DateTime.now().add(const Duration(days: 365)),
      createdAt:
          json['createdAt'] != null
              ? DateTime.parse(json['createdAt'])
              : DateTime.now(),
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.parse(json['updatedAt'])
              : DateTime.now(),
    );
  }

  /// Convert Discount to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'code': code,
      'description': description,
      'type': type.name,
      'value': value,
      'minimumOrderValue': minimumOrderValue,
      'maximumDiscount': maximumDiscount,
      'usageLimit': usageLimit,
      'usedCount': usedCount,
      'userUsageLimit': userUsageLimit,
      'isActive': isActive,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Check if discount is valid for current date
  bool get isValidDate {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  /// Check if discount has usage limit remaining
  bool get hasUsageRemaining {
    return usageLimit == null || usedCount < usageLimit!;
  }

  /// Check if discount is currently valid
  bool get isValid => isActive && isValidDate && hasUsageRemaining;

  @override
  String toString() {
    return 'Discount(code: $code, type: $type, value: $value, isValid: $isValid)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Discount && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Enum for discount types
enum DiscountType { percentage, fixed, freeShipping }

/// Applied discount in cart with calculated amount
class AppliedDiscount {
  final Discount discount;
  final double discountAmount;

  const AppliedDiscount({required this.discount, required this.discountAmount});

  /// Create AppliedDiscount from JSON
  factory AppliedDiscount.fromJson(Map<String, dynamic> json) {
    return AppliedDiscount(
      discount: Discount.fromJson(json['discount'] ?? {}),
      discountAmount: (json['discountAmount'] ?? 0).toDouble(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {'discount': discount.toJson(), 'discountAmount': discountAmount};
  }

  @override
  String toString() {
    return 'AppliedDiscount(code: ${discount.code}, amount: $discountAmount)';
  }
}

/// Discount validation result
class DiscountValidationResult {
  final bool isValid;
  final String? errorMessage;
  final Discount? discount;
  final double discountAmount;

  const DiscountValidationResult({
    required this.isValid,
    this.errorMessage,
    this.discount,
    this.discountAmount = 0,
  });

  /// Success result
  factory DiscountValidationResult.success(Discount discount, double amount) {
    return DiscountValidationResult(
      isValid: true,
      discount: discount,
      discountAmount: amount,
    );
  }

  /// Error result
  factory DiscountValidationResult.error(String message) {
    return DiscountValidationResult(isValid: false, errorMessage: message);
  }

  @override
  String toString() {
    return 'DiscountValidationResult(isValid: $isValid, error: $errorMessage, amount: $discountAmount)';
  }
}
