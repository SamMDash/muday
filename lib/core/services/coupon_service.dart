import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/coupon.dart';

class CouponService extends ChangeNotifier {
  static final CouponService _instance = CouponService._internal();
  factory CouponService() => _instance;
  CouponService._internal();

  final List<Coupon> _availableCoupons = [];
  final List<String> _userCoupons = [];
  Coupon? _appliedCoupon;

  List<Coupon> get availableCoupons => _availableCoupons;
  List<String> get userCoupons => _userCoupons;
  Coupon? get appliedCoupon => _appliedCoupon;

  /// Initialize the coupon service with sample coupons
  Future<void> initialize() async {
    await _loadUserCoupons();
    _initializeSampleCoupons();
    notifyListeners();
  }

  /// Initialize sample coupons for demonstration
  void _initializeSampleCoupons() {
    _availableCoupons.clear();
    _availableCoupons.addAll([
      Coupon(
        id: '1',
        code: 'WELCOME10',
        title: 'Welcome Discount',
        description: 'Get 10% off your first order',
        type: CouponType.percentage,
        value: 10,
        minimumOrderAmount: 25.0,
        maximumDiscount: 50.0,
        expiryDate: DateTime.now().add(const Duration(days: 30)),
        usageLimit: 1,
        isFirstTimeUserOnly: true,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      Coupon(
        id: '2',
        code: 'SAVE15',
        title: '15% Off Everything',
        description: 'Save 15% on all products',
        type: CouponType.percentage,
        value: 15,
        minimumOrderAmount: 50.0,
        maximumDiscount: 100.0,
        expiryDate: DateTime.now().add(const Duration(days: 7)),
        usageLimit: 100,
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      Coupon(
        id: '3',
        code: 'FREESHIP',
        title: 'Free Shipping',
        description: 'Free shipping on orders over \$30',
        type: CouponType.freeShipping,
        value: 0,
        minimumOrderAmount: 30.0,
        expiryDate: DateTime.now().add(const Duration(days: 14)),
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      Coupon(
        id: '4',
        code: 'FLASH25',
        title: 'Flash Sale',
        description: '\$25 off orders over \$100',
        type: CouponType.fixedAmount,
        value: 25,
        minimumOrderAmount: 100.0,
        expiryDate: DateTime.now().add(const Duration(hours: 48)),
        usageLimit: 50,
        createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      ),
      Coupon(
        id: '5',
        code: 'SUMMER20',
        title: 'Summer Sale',
        description: '20% off summer collection',
        type: CouponType.percentage,
        value: 20,
        minimumOrderAmount: 40.0,
        maximumDiscount: 80.0,
        applicableCategories: ['clothing', 'accessories'],
        expiryDate: DateTime.now().add(const Duration(days: 60)),
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      Coupon(
        id: '6',
        code: 'EXPIRED',
        title: 'Expired Coupon',
        description: 'This coupon has expired',
        type: CouponType.percentage,
        value: 30,
        expiryDate: DateTime.now().subtract(const Duration(days: 1)),
        status: CouponStatus.expired,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
    ]);
  }

  /// Load user's saved coupons
  Future<void> _loadUserCoupons() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCoupons = prefs.getStringList('user_coupons') ?? [];
    _userCoupons.clear();
    _userCoupons.addAll(savedCoupons);
  }

  /// Save user's coupons
  Future<void> _saveUserCoupons() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('user_coupons', _userCoupons);
  }

  /// Add a coupon to user's collection
  Future<bool> addCouponToUser(String couponCode) async {
    final coupon = getCouponByCode(couponCode);
    if (coupon != null && coupon.isValid && !_userCoupons.contains(couponCode)) {
      _userCoupons.add(couponCode);
      await _saveUserCoupons();
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Remove a coupon from user's collection
  Future<void> removeCouponFromUser(String couponCode) async {
    _userCoupons.remove(couponCode);
    await _saveUserCoupons();
    notifyListeners();
  }

  /// Get coupon by code
  Coupon? getCouponByCode(String code) {
    try {
      return _availableCoupons.firstWhere(
        (coupon) => coupon.code.toUpperCase() == code.toUpperCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Validate and apply coupon
  CouponValidationResult validateCoupon(String code, double orderAmount, List<String> itemCategories, {bool isFirstTimeUser = false}) {
    final coupon = getCouponByCode(code);
    
    if (coupon == null) {
      return CouponValidationResult(
        isValid: false,
        message: 'Invalid coupon code',
      );
    }

    if (!coupon.isValid) {
      if (coupon.status == CouponStatus.expired || 
          (coupon.expiryDate != null && DateTime.now().isAfter(coupon.expiryDate!))) {
        return CouponValidationResult(
          isValid: false,
          message: 'This coupon has expired',
        );
      }
      
      if (coupon.usageLimit != null && coupon.usedCount >= coupon.usageLimit!) {
        return CouponValidationResult(
          isValid: false,
          message: 'This coupon has reached its usage limit',
        );
      }

      return CouponValidationResult(
        isValid: false,
        message: 'This coupon is not available',
      );
    }

    if (coupon.isFirstTimeUserOnly && !isFirstTimeUser) {
      return CouponValidationResult(
        isValid: false,
        message: 'This coupon is for first-time users only',
      );
    }

    if (coupon.minimumOrderAmount != null && orderAmount < coupon.minimumOrderAmount!) {
      return CouponValidationResult(
        isValid: false,
        message: 'Minimum order amount is \$${coupon.minimumOrderAmount!.toStringAsFixed(2)}',
      );
    }

    // Check applicable categories
    if (coupon.applicableCategories != null && coupon.applicableCategories!.isNotEmpty) {
      final hasApplicableItem = itemCategories.any((category) => 
          coupon.applicableCategories!.contains(category));
      if (!hasApplicableItem) {
        return CouponValidationResult(
          isValid: false,
          message: 'This coupon is not applicable to items in your cart',
        );
      }
    }

    // Check excluded categories
    if (coupon.excludedCategories != null && coupon.excludedCategories!.isNotEmpty) {
      final hasExcludedItem = itemCategories.any((category) => 
          coupon.excludedCategories!.contains(category));
      if (hasExcludedItem) {
        return CouponValidationResult(
          isValid: false,
          message: 'This coupon cannot be applied to some items in your cart',
        );
      }
    }

    final discount = coupon.calculateDiscount(orderAmount, itemCategories);
    
    return CouponValidationResult(
      isValid: true,
      coupon: coupon,
      discountAmount: discount,
      message: 'Coupon applied successfully!',
    );
  }

  /// Apply coupon
  bool applyCoupon(Coupon coupon) {
    _appliedCoupon = coupon;
    notifyListeners();
    return true;
  }

  /// Remove applied coupon
  void removeAppliedCoupon() {
    _appliedCoupon = null;
    notifyListeners();
  }

  /// Get valid coupons for user
  List<Coupon> getValidCouponsForUser(bool isFirstTimeUser) {
    return _availableCoupons.where((coupon) {
      if (!coupon.isValid) return false;
      if (coupon.isFirstTimeUserOnly && !isFirstTimeUser) return false;
      return true;
    }).toList();
  }

  /// Get user's available coupons
  List<Coupon> getUserAvailableCoupons() {
    return _userCoupons
        .map((code) => getCouponByCode(code))
        .where((coupon) => coupon != null && coupon.isValid)
        .cast<Coupon>()
        .toList();
  }

  /// Get expiring soon coupons
  List<Coupon> getExpiringSoonCoupons() {
    return _availableCoupons.where((coupon) => 
        coupon.isValid && coupon.isExpiringSoon).toList();
  }

  /// Generate a personalized coupon code (mock implementation)
  String generatePersonalizedCoupon(String userId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'USER${userId.substring(0, 4).toUpperCase()}$timestamp'.substring(0, 12);
  }
}

class CouponValidationResult {
  final bool isValid;
  final Coupon? coupon;
  final double discountAmount;
  final String message;

  CouponValidationResult({
    required this.isValid,
    this.coupon,
    this.discountAmount = 0.0,
    required this.message,
  });
}