import 'package:flutter/foundation.dart';

/// Comprehensive discount and coupon service
class DiscountService {
  // Mock coupon database - in production, this would come from API
  static const Map<String, CouponData> _availableCoupons = {
    'WELCOME10': CouponData(
      code: 'WELCOME10',
      type: DiscountType.percentage,
      value: 0.10, // 10%
      description: '10% off your first order',
      minimumAmount: 25.0,
      maximumDiscount: 50.0,
      expirationDate: '2025-12-31',
      isActive: true,
      isFirstTimeOnly: true,
      applicableCategories: [],
    ),
    'SAVE5': CouponData(
      code: 'SAVE5',
      type: DiscountType.fixed,
      value: 5.0,
      description: '\$5 off any order',
      minimumAmount: 30.0,
      maximumDiscount: 5.0,
      expirationDate: '2025-06-30',
      isActive: true,
      isFirstTimeOnly: false,
      applicableCategories: [],
    ),
    'FASHION20': CouponData(
      code: 'FASHION20',
      type: DiscountType.percentage,
      value: 0.20, // 20%
      description: '20% off fashion items',
      minimumAmount: 50.0,
      maximumDiscount: 100.0,
      expirationDate: '2025-03-31',
      isActive: true,
      isFirstTimeOnly: false,
      applicableCategories: ['fashion', 'clothing', 'accessories'],
    ),
    'FREESHIP': CouponData(
      code: 'FREESHIP',
      type: DiscountType.freeShipping,
      value: 0.0,
      description: 'Free standard shipping',
      minimumAmount: 0.0,
      maximumDiscount: 20.0,
      expirationDate: '2025-12-31',
      isActive: true,
      isFirstTimeOnly: false,
      applicableCategories: [],
    ),
    'STUDENT15': CouponData(
      code: 'STUDENT15',
      type: DiscountType.percentage,
      value: 0.15, // 15%
      description: '15% student discount',
      minimumAmount: 20.0,
      maximumDiscount: 75.0,
      expirationDate: '2025-08-31',
      isActive: true,
      isFirstTimeOnly: false,
      applicableCategories: [],
      requiresVerification: true,
    ),
  };

  /// Apply discount code to cart
  static DiscountResult applyDiscount({
    required String code,
    required double subtotal,
    required double shippingCost,
    required List<DiscountableItem> items,
    bool isFirstTimeCustomer = false,
    bool isStudentVerified = false,
  }) {
    final normalizedCode = code.trim().toUpperCase();
    
    // Check if coupon exists
    if (!_availableCoupons.containsKey(normalizedCode)) {
      return DiscountResult.invalid('Coupon code not found');
    }

    final coupon = _availableCoupons[normalizedCode]!;
    
    // Validate coupon
    final validation = _validateCoupon(
      coupon,
      subtotal,
      items,
      isFirstTimeCustomer,
      isStudentVerified,
    );
    
    if (!validation.isValid) {
      return DiscountResult.invalid(validation.errorMessage);
    }

    // Calculate discount
    final discountAmount = _calculateDiscount(coupon, subtotal, shippingCost, items);
    
    return DiscountResult.success(
      coupon: coupon,
      discountAmount: discountAmount.productDiscount,
      shippingDiscount: discountAmount.shippingDiscount,
      applicableItems: discountAmount.applicableItems,
      savings: discountAmount.totalSavings,
    );
  }

  /// Validate coupon against business rules
  static CouponValidation _validateCoupon(
    CouponData coupon,
    double subtotal,
    List<DiscountableItem> items,
    bool isFirstTimeCustomer,
    bool isStudentVerified,
  ) {
    // Check if coupon is active
    if (!coupon.isActive) {
      return CouponValidation.invalid('This coupon is no longer active');
    }

    // Check expiration date
    final now = DateTime.now();
    final expirationDate = DateTime.parse('${coupon.expirationDate} 23:59:59');
    if (now.isAfter(expirationDate)) {
      return CouponValidation.invalid('This coupon has expired');
    }

    // Check minimum amount
    if (subtotal < coupon.minimumAmount) {
      final remaining = coupon.minimumAmount - subtotal;
      return CouponValidation.invalid(
        'Add \$${remaining.toStringAsFixed(2)} more to use this coupon',
      );
    }

    // Check first-time customer requirement
    if (coupon.isFirstTimeOnly && !isFirstTimeCustomer) {
      return CouponValidation.invalid('This coupon is only for first-time customers');
    }

    // Check student verification requirement
    if (coupon.requiresVerification && !isStudentVerified) {
      return CouponValidation.invalid('Student verification required for this discount');
    }

    // Check category restrictions
    if (coupon.applicableCategories.isNotEmpty) {
      final hasApplicableItems = items.any(
        (item) => coupon.applicableCategories.contains(item.category.toLowerCase()),
      );
      
      if (!hasApplicableItems) {
        final categories = coupon.applicableCategories.join(', ');
        return CouponValidation.invalid('This coupon only applies to: $categories');
      }
    }

    return CouponValidation.valid();
  }

  /// Calculate discount amounts
  static DiscountAmounts _calculateDiscount(
    CouponData coupon,
    double subtotal,
    double shippingCost,
    List<DiscountableItem> items,
  ) {
    final applicableItems = <DiscountableItem>[];
    double applicableAmount = 0;

    // Determine applicable items and amount
    if (coupon.applicableCategories.isEmpty) {
      // Applies to all items
      applicableItems.addAll(items);
      applicableAmount = subtotal;
    } else {
      // Applies only to specific categories
      for (final item in items) {
        if (coupon.applicableCategories.contains(item.category.toLowerCase())) {
          applicableItems.add(item);
          applicableAmount += item.price * item.quantity;
        }
      }
    }

    double productDiscount = 0;
    double shippingDiscount = 0;

    switch (coupon.type) {
      case DiscountType.percentage:
        productDiscount = applicableAmount * coupon.value;
        break;
      case DiscountType.fixed:
        productDiscount = coupon.value;
        break;
      case DiscountType.freeShipping:
        shippingDiscount = shippingCost;
        break;
      case DiscountType.buyOneGetOne:
        productDiscount = _calculateBOGODiscount(applicableItems);
        break;
    }

    // Apply maximum discount limit
    if (productDiscount > coupon.maximumDiscount) {
      productDiscount = coupon.maximumDiscount;
    }

    // Ensure discount doesn't exceed applicable amount
    if (productDiscount > applicableAmount) {
      productDiscount = applicableAmount;
    }

    final totalSavings = productDiscount + shippingDiscount;

    return DiscountAmounts(
      productDiscount: productDiscount,
      shippingDiscount: shippingDiscount,
      totalSavings: totalSavings,
      applicableItems: applicableItems,
    );
  }

  /// Calculate Buy-One-Get-One discount
  static double _calculateBOGODiscount(List<DiscountableItem> items) {
    double discount = 0;
    
    for (final item in items) {
      if (item.quantity >= 2) {
        final freeItems = (item.quantity / 2).floor();
        discount += freeItems * item.price;
      }
    }
    
    return discount;
  }

  /// Get available coupons for display
  static List<CouponData> getAvailableCoupons({
    bool includeInactive = false,
    List<String>? categories,
  }) {
    return _availableCoupons.values
        .where((coupon) => includeInactive || coupon.isActive)
        .where((coupon) {
          if (categories == null || categories.isEmpty) return true;
          if (coupon.applicableCategories.isEmpty) return true;
          return coupon.applicableCategories
              .any((category) => categories.contains(category));
        })
        .toList();
  }

  /// Auto-apply best available discount
  static DiscountResult? autoApplyBestDiscount({
    required double subtotal,
    required double shippingCost,
    required List<DiscountableItem> items,
    bool isFirstTimeCustomer = false,
    bool isStudentVerified = false,
  }) {
    DiscountResult? bestDiscount;
    double maxSavings = 0;

    for (final coupon in _availableCoupons.values) {
      final result = applyDiscount(
        code: coupon.code,
        subtotal: subtotal,
        shippingCost: shippingCost,
        items: items,
        isFirstTimeCustomer: isFirstTimeCustomer,
        isStudentVerified: isStudentVerified,
      );

      if (result.isValid && result.savings > maxSavings) {
        maxSavings = result.savings;
        bestDiscount = result;
      }
    }

    return bestDiscount;
  }

  /// Validate discount code format
  static bool isValidCouponFormat(String code) {
    // Basic format validation
    final regex = RegExp(r'^[A-Z0-9]{3,20}$');
    return regex.hasMatch(code.trim().toUpperCase());
  }

  /// Debug discount calculation
  static void debugDiscountCalculation(DiscountResult result) {
    if (kDebugMode) {
      if (result.isValid) {
        debugPrint('Discount applied: ${result.coupon?.code}');
        debugPrint('  Product discount: \$${result.discountAmount.toStringAsFixed(2)}');
        debugPrint('  Shipping discount: \$${result.shippingDiscount.toStringAsFixed(2)}');
        debugPrint('  Total savings: \$${result.savings.toStringAsFixed(2)}');
      } else {
        debugPrint('Discount failed: ${result.errorMessage}');
      }
    }
  }
}

/// Types of discounts supported
enum DiscountType {
  percentage,
  fixed,
  freeShipping,
  buyOneGetOne,
}

/// Coupon data structure
class CouponData {
  final String code;
  final DiscountType type;
  final double value;
  final String description;
  final double minimumAmount;
  final double maximumDiscount;
  final String expirationDate;
  final bool isActive;
  final bool isFirstTimeOnly;
  final List<String> applicableCategories;
  final bool requiresVerification;

  const CouponData({
    required this.code,
    required this.type,
    required this.value,
    required this.description,
    required this.minimumAmount,
    required this.maximumDiscount,
    required this.expirationDate,
    required this.isActive,
    required this.isFirstTimeOnly,
    required this.applicableCategories,
    this.requiresVerification = false,
  });

  /// Get formatted discount value for display
  String get formattedValue {
    switch (type) {
      case DiscountType.percentage:
        return '${(value * 100).toInt()}% OFF';
      case DiscountType.fixed:
        return '\$${value.toStringAsFixed(0)} OFF';
      case DiscountType.freeShipping:
        return 'FREE SHIPPING';
      case DiscountType.buyOneGetOne:
        return 'BUY ONE GET ONE FREE';
    }
  }
}

/// Item eligible for discounts
class DiscountableItem {
  final String id;
  final String name;
  final String category;
  final double price;
  final int quantity;

  const DiscountableItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
  });
}

/// Result of discount application
class DiscountResult {
  final bool isValid;
  final String? errorMessage;
  final CouponData? coupon;
  final double discountAmount;
  final double shippingDiscount;
  final List<DiscountableItem> applicableItems;
  final double savings;

  const DiscountResult._(
    this.isValid,
    this.errorMessage,
    this.coupon,
    this.discountAmount,
    this.shippingDiscount,
    this.applicableItems,
    this.savings,
  );

  factory DiscountResult.success({
    required CouponData coupon,
    required double discountAmount,
    required double shippingDiscount,
    required List<DiscountableItem> applicableItems,
    required double savings,
  }) {
    return DiscountResult._(
      true,
      null,
      coupon,
      discountAmount,
      shippingDiscount,
      applicableItems,
      savings,
    );
  }

  factory DiscountResult.invalid(String errorMessage) {
    return DiscountResult._(
      false,
      errorMessage,
      null,
      0.0,
      0.0,
      [],
      0.0,
    );
  }
}

/// Coupon validation result
class CouponValidation {
  final bool isValid;
  final String errorMessage;

  const CouponValidation._(this.isValid, this.errorMessage);

  factory CouponValidation.valid() => const CouponValidation._(true, '');
  factory CouponValidation.invalid(String message) => CouponValidation._(false, message);
}

/// Discount calculation amounts
class DiscountAmounts {
  final double productDiscount;
  final double shippingDiscount;
  final double totalSavings;
  final List<DiscountableItem> applicableItems;

  const DiscountAmounts({
    required this.productDiscount,
    required this.shippingDiscount,
    required this.totalSavings,
    required this.applicableItems,
  });
}