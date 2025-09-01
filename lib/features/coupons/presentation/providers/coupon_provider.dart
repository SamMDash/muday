import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/coupons/data/models/coupon.dart';
import 'package:zemen/features/coupons/services/coupon_service.dart';

// Coupon service provider
final couponServiceProvider = FutureProvider<CouponService>((ref) async {
  return await CouponService.create();
});

// Coupon state
class CouponState {
  final List<Coupon> availableCoupons;
  final Coupon? appliedCoupon;
  final double discountAmount;
  final bool isLoading;
  final String? error;
  final String? successMessage;

  const CouponState({
    required this.availableCoupons,
    this.appliedCoupon,
    required this.discountAmount,
    required this.isLoading,
    this.error,
    this.successMessage,
  });

  factory CouponState.initial() {
    return const CouponState(
      availableCoupons: [],
      appliedCoupon: null,
      discountAmount: 0.0,
      isLoading: false,
      error: null,
      successMessage: null,
    );
  }

  CouponState copyWith({
    List<Coupon>? availableCoupons,
    Coupon? appliedCoupon,
    double? discountAmount,
    bool? isLoading,
    String? error,
    String? successMessage,
    bool clearAppliedCoupon = false,
    bool clearError = false,
    bool clearSuccessMessage = false,
  }) {
    return CouponState(
      availableCoupons: availableCoupons ?? this.availableCoupons,
      appliedCoupon: clearAppliedCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      discountAmount: discountAmount ?? this.discountAmount,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      successMessage: clearSuccessMessage ? null : (successMessage ?? this.successMessage),
    );
  }
}

// Coupon notifier
class CouponNotifier extends StateNotifier<CouponState> {
  CouponService? _couponService;
  bool _isInitialized = false;

  CouponNotifier(CouponService couponService) : super(CouponState.initial()) {
    _couponService = couponService;
    _isInitialized = true;
    _loadPromotionalCoupons();
  }
  
  // Create with mock data for immediate use
  CouponNotifier.createWithMockData() : super(CouponState.initial()) {
    _loadMockCoupons();
  }

  void _loadPromotionalCoupons() {
    if (!_isInitialized || _couponService == null) return;
    final promotionalCoupons = _couponService!.getPromotionalCoupons();
    state = state.copyWith(availableCoupons: promotionalCoupons);
  }
  
  void _loadMockCoupons() {
    // Load mock promotional coupons for immediate functionality
    final now = DateTime.now();
    final mockCoupons = [
      Coupon(
        id: 'promo_bogo',
        code: 'BOGO',
        name: 'Buy One Get One Free',
        description: 'Buy One, Get One FREE Tops & Bottoms!',
        type: CouponType.bogo,
        status: CouponStatus.active,
        value: 50, // 50% discount
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now.add(const Duration(days: 30)),
        currentUses: 0,
        createdAt: now,
        updatedAt: now,
      ),
      Coupon(
        id: 'promo_welcome10',
        code: 'WELCOME10',
        name: 'Welcome Discount',
        description: 'Get 10% off your first order',
        type: CouponType.percentage,
        status: CouponStatus.active,
        value: 10,
        minimumPurchase: 50,
        maxUsesPerUser: 1,
        startDate: now.subtract(const Duration(days: 30)),
        endDate: now.add(const Duration(days: 60)),
        currentUses: 0,
        createdAt: now,
        updatedAt: now,
      ),
      Coupon(
        id: 'promo_save20',
        code: 'SAVE20',
        name: 'Save $20',
        description: 'Save $20 on orders over $100',
        type: CouponType.fixed,
        status: CouponStatus.active,
        value: 20,
        minimumPurchase: 100,
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now.add(const Duration(days: 14)),
        currentUses: 0,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    state = state.copyWith(availableCoupons: mockCoupons);
  }

  /// Load available coupons for a user
  Future<void> loadAvailableCoupons(String userId) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      if (_isInitialized && _couponService != null) {
        final coupons = await _couponService!.getAvailableCoupons(userId);
        state = state.copyWith(
          availableCoupons: coupons,
          isLoading: false,
        );
      } else {
        // Use mock data
        _loadMockCoupons();
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load coupons: $e',
      );
    }
  }

  /// Apply a coupon code
  Future<bool> applyCoupon({
    required String couponCode,
    required String userId,
    required double cartTotal,
    required List<String> productIds,
    required List<String> categoryIds,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccessMessage: true);

    try {
      // Find coupon from available coupons
      final coupon = state.availableCoupons.firstWhere(
        (c) => c.code.toUpperCase() == couponCode.toUpperCase(),
        orElse: () => throw Exception('Coupon not found'),
      );

      if (!coupon.isValid) {
        state = state.copyWith(
          isLoading: false,
          error: 'Coupon is expired or inactive',
        );
        return false;
      }

      final discount = coupon.calculateDiscount(cartTotal, productIds, categoryIds);
      if (discount <= 0) {
        state = state.copyWith(
          isLoading: false,
          error: 'This coupon is not applicable to your current cart',
        );
        return false;
      }

      state = state.copyWith(
        appliedCoupon: coupon,
        discountAmount: discount,
        isLoading: false,
        successMessage: 'Coupon applied successfully!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return false;
    }
  }

  /// Remove applied coupon
  void removeCoupon() {
    state = state.copyWith(
      clearAppliedCoupon: true,
      discountAmount: 0.0,
      clearSuccessMessage: true,
    );
  }

  /// Validate a coupon without applying it
  Future<Coupon?> validateCoupon(String code, String userId) async {
    try {
      if (_isInitialized && _couponService != null) {
        return await _couponService!.validateCoupon(code, userId);
      } else {
        // Use mock validation
        final coupon = state.availableCoupons.firstWhere(
          (c) => c.code.toUpperCase() == code.toUpperCase(),
          orElse: () => throw Exception('Coupon not found'),
        );
        return coupon.isValid ? coupon : null;
      }
    } catch (e) {
      return null;
    }
  }

  /// Get discount amount for display
  double getDiscountAmount() {
    return state.discountAmount;
  }

  /// Get applied coupon
  Coupon? getAppliedCoupon() {
    return state.appliedCoupon;
  }

  /// Clear error message
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Clear success message
  void clearSuccessMessage() {
    state = state.copyWith(clearSuccessMessage: true);
  }

  /// Reset coupon state
  void reset() {
    state = CouponState.initial();
    _loadMockCoupons();
  }
}

// Simple coupon provider with lazy initialization
final couponProvider = StateNotifierProvider<CouponNotifier, CouponState>((ref) {
  return CouponNotifier.createWithMockData();
});

// Extension to remove the complex initialization
// Remove the extension and async initialization for now

// Specific providers for easier access
final appliedCouponProvider = Provider<Coupon?>((ref) {
  return ref.watch(couponProvider).appliedCoupon;
});

final discountAmountProvider = Provider<double>((ref) {
  return ref.watch(couponProvider).discountAmount;
});

final availableCouponsProvider = Provider<List<Coupon>>((ref) {
  return ref.watch(couponProvider).availableCoupons;
});