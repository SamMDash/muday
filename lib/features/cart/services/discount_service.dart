import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/discount.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Service for handling discount/coupon operations via Supabase
class DiscountService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// Validate a discount coupon code
  static Future<DiscountValidationResult> validateCoupon(
    String code,
    double subtotal,
  ) async {
    try {
      final normalizedCode = code.toUpperCase().trim();
      
      // Query active discounts from Supabase
      final response = await _client
          .from('discounts')
          .select()
          .eq('code', normalizedCode)
          .eq('is_active', true)
          .single();

      final discount = Discount.fromJson(response);

      // Validate minimum order value
      if (subtotal < discount.minimumOrderValue) {
        return DiscountValidationResult.error(
          'Minimum order value of ${discount.minimumOrderValue} required',
        );
      }

      // Validate dates
      final now = DateTime.now();
      if (now.isBefore(discount.startDate)) {
        return DiscountValidationResult.error('Coupon is not yet valid');
      }
      if (now.isAfter(discount.endDate)) {
        return DiscountValidationResult.error('Coupon has expired');
      }

      // Validate usage limit
      if (discount.usageLimit != null && discount.usedCount >= discount.usageLimit!) {
        return DiscountValidationResult.error('Coupon usage limit reached');
      }

      // Calculate discount amount
      final discountAmount = calculateDiscountAmount(discount, subtotal);

      return DiscountValidationResult.success(discount, discountAmount);
    } catch (e) {
      AppLogger.getModuleLogger('DiscountService').e('Error validating coupon: $e');
      return DiscountValidationResult.error('Failed to validate coupon');
    }
  }

  /// Get all available discount codes for the current user
  static Future<List<Discount>> getAvailableDiscounts() async {
    try {
      final response = await _client
          .from('discounts')
          .select()
          .eq('is_active', true)
          .eq('is_public', true);

      final List<dynamic> data = response;
      return data.map((json) => Discount.fromJson(json)).toList();
    } catch (e) {
      AppLogger.getModuleLogger('DiscountService').e('Error fetching discounts: $e');
      return [];
    }
  }

  /// Calculate discount amount for a given discount and subtotal
  static double calculateDiscountAmount(Discount discount, double subtotal) {
    if (subtotal < discount.minimumOrderValue) {
      return 0;
    }

    double discountAmount;

    if (discount.type == DiscountType.percentage) {
      discountAmount = subtotal * (discount.value / 100);
      if (discount.maximumDiscount != null && 
          discountAmount > discount.maximumDiscount!) {
        discountAmount = discount.maximumDiscount!;
      }
    } else {
      discountAmount = discount.value;
    }

    return discountAmount > subtotal ? subtotal : discountAmount;
  }
}
