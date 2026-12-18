import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/coupon_models.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('MarketingService');

/// Service for managing marketing campaigns, coupons, and promotional features
/// Loads data from Supabase
class MarketingService {
  final SupabaseClient _client;

  MarketingService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  // Singleton pattern (keeping for compatibility)
  static MarketingService? _instance;
  static MarketingService get instance => _instance ??= MarketingService(client: Supabase.instance.client);

  /// Get all available coupons
  Future<List<Coupon>> getAllCoupons({
    bool? isActive,
    bool? isPublic,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      var query = _client.from('discounts').select();

      if (isActive != null) query = query.eq('is_active', isActive);
      // 'is_public' might not be in our initial schema, but we can filter by role or other means if needed

      final from = (page - 1) * limit;
      final to = from + limit - 1;

      final response = await query
          .order('created_at', ascending: false)
          .range(from, to);

      final List<dynamic> data = response;
      return data.map((c) => Coupon.fromJson(c)).toList();
    } catch (e) {
      logger.e('Error fetching coupons from Supabase: $e');
      return [];
    }
  }

  /// Get public coupons (for customers)
  Future<List<Coupon>> getPublicCoupons() async {
    return getAllCoupons(isActive: true, isPublic: true);
  }

  /// Validate and apply a coupon to an order
  Future<CouponApplication> applyCoupon({
    required String couponCode,
    required double orderValue,
    required List<String> productIds,
    required String userId,
    List<String> categoryIds = const [],
  }) async {
    try {
      final response = await _client
          .from('discounts')
          .select()
          .eq('code', couponCode)
          .eq('is_active', true)
          .maybeSingle();

      if (response == null) {
        return CouponApplication.error(
          coupon: _createErrorCoupon(couponCode),
          errorMessage: 'Invalid or expired coupon code',
          originalAmount: orderValue,
        );
      }

      final coupon = Coupon.fromJson(response);
      
      if (!coupon.isValid) {
        return CouponApplication.error(
          coupon: coupon,
          errorMessage: 'Coupon is no longer valid',
          originalAmount: orderValue,
        );
      }

      final discount = coupon.calculateDiscount(
        orderValue,
        productIds: productIds,
      );

      if (discount <= 0) {
        return CouponApplication.error(
          coupon: coupon,
          errorMessage: 'Coupon conditions not met (e.g., minimum order value)',
          originalAmount: orderValue,
        );
      }

      return CouponApplication.success(
        coupon: coupon,
        discountAmount: discount,
        originalAmount: orderValue,
      );
    } catch (e) {
      logger.e('Error applying coupon in Supabase: $e');
      return CouponApplication.error(
        coupon: _createErrorCoupon(couponCode),
        errorMessage: 'Error validating coupon',
        originalAmount: orderValue,
      );
    }
  }

  /// Get coupon by code
  Future<Coupon?> getCouponByCode(String code) async {
    try {
      final response = await _client
          .from('discounts')
          .select()
          .eq('code', code)
          .maybeSingle();

      if (response != null) {
        return Coupon.fromJson(response);
      }
      return null;
    } catch (e) {
      logger.e('Error fetching coupon by code from Supabase: $e');
      return null;
    }
  }

  Coupon _createErrorCoupon(String code) {
    return Coupon(
      id: '',
      code: code,
      title: 'Invalid Coupon',
      description: '',
      type: CouponType.percentage,
      value: 0,
      usageCount: 0,
      isActive: false,
      applicableCategories: [],
      applicableProducts: [],
      excludedProducts: [],
      isFirstTimeOnly: false,
      isPublic: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
