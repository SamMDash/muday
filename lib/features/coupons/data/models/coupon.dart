import 'package:json_annotation/json_annotation.dart';

part 'coupon.g.dart';

enum CouponType {
  percentage,
  fixed,
  bogo, // Buy One Get One
  freeShipping,
}

enum CouponStatus {
  active,
  expired,
  disabled,
  used,
}

@JsonSerializable()
class Coupon {
  final String id;
  final String code;
  final String name;
  final String description;
  final CouponType type;
  final CouponStatus status;
  final double value; // Percentage (0-100) or fixed amount
  final double? minimumPurchase;
  final double? maximumDiscount;
  final List<String>? applicableCategories;
  final List<String>? applicableProducts;
  final DateTime startDate;
  final DateTime endDate;
  final int? maxUses;
  final int currentUses;
  final int? maxUsesPerUser;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  Coupon({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.type,
    required this.status,
    required this.value,
    this.minimumPurchase,
    this.maximumDiscount,
    this.applicableCategories,
    this.applicableProducts,
    required this.startDate,
    required this.endDate,
    this.maxUses,
    required this.currentUses,
    this.maxUsesPerUser,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) => _$CouponFromJson(json);
  Map<String, dynamic> toJson() => _$CouponToJson(this);

  Coupon copyWith({
    String? id,
    String? code,
    String? name,
    String? description,
    CouponType? type,
    CouponStatus? status,
    double? value,
    double? minimumPurchase,
    double? maximumDiscount,
    List<String>? applicableCategories,
    List<String>? applicableProducts,
    DateTime? startDate,
    DateTime? endDate,
    int? maxUses,
    int? currentUses,
    int? maxUsesPerUser,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Coupon(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      value: value ?? this.value,
      minimumPurchase: minimumPurchase ?? this.minimumPurchase,
      maximumDiscount: maximumDiscount ?? this.maximumDiscount,
      applicableCategories: applicableCategories ?? this.applicableCategories,
      applicableProducts: applicableProducts ?? this.applicableProducts,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      maxUses: maxUses ?? this.maxUses,
      currentUses: currentUses ?? this.currentUses,
      maxUsesPerUser: maxUsesPerUser ?? this.maxUsesPerUser,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isActive => status == CouponStatus.active;
  bool get isExpired => DateTime.now().isAfter(endDate);
  bool get hasStarted => DateTime.now().isAfter(startDate);
  bool get isValid => isActive && !isExpired && hasStarted;
  bool get hasReachedMaxUses => maxUses != null && currentUses >= maxUses!;

  double calculateDiscount(double cartTotal, List<String> productIds, List<String> categoryIds) {
    if (!isValid || hasReachedMaxUses) return 0;
    
    // Check minimum purchase requirement
    if (minimumPurchase != null && cartTotal < minimumPurchase!) return 0;
    
    // Check if coupon applies to the products/categories in cart
    if (applicableProducts != null && applicableProducts!.isNotEmpty) {
      final hasApplicableProduct = productIds.any((id) => applicableProducts!.contains(id));
      if (!hasApplicableProduct) return 0;
    }
    
    if (applicableCategories != null && applicableCategories!.isNotEmpty) {
      final hasApplicableCategory = categoryIds.any((id) => applicableCategories!.contains(id));
      if (!hasApplicableCategory) return 0;
    }
    
    double discount = 0;
    switch (type) {
      case CouponType.percentage:
        discount = cartTotal * (value / 100);
        break;
      case CouponType.fixed:
        discount = value;
        break;
      case CouponType.bogo:
        // BOGO logic would need more complex cart analysis
        // For now, treat as 50% discount
        discount = cartTotal * 0.5;
        break;
      case CouponType.freeShipping:
        // This would be handled differently in checkout
        discount = 0;
        break;
    }
    
    // Apply maximum discount limit if set
    if (maximumDiscount != null && discount > maximumDiscount!) {
      discount = maximumDiscount!;
    }
    
    return discount;
  }

  @override
  String toString() => 'Coupon(id: $id, code: $code, type: $type, value: $value)';
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Coupon && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}