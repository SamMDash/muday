import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../app/config/config.dart';
import '../../auth/utils/token_storage.dart';
import '../data/models/discount.dart';

/// Service for handling discount/coupon operations
class DiscountService {
  static const String _discountsEndpoint = '${ApiConfig.baseUrl}/discounts';

  /// Validate a discount coupon code
  static Future<DiscountValidationResult> validateCoupon(
    String code,
    double subtotal,
  ) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return DiscountValidationResult.error('Authentication required');
      }

      final response = await http
          .post(
            Uri.parse('$_discountsEndpoint/validate'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'code': code.toUpperCase().trim(),
              'subtotal': subtotal,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final discount = Discount.fromJson(data['discount']);
        final discountAmount = (data['discountAmount'] ?? 0).toDouble();

        return DiscountValidationResult.success(discount, discountAmount);
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        return DiscountValidationResult.error(
          errorData['message'] ?? 'Invalid coupon code',
        );
      } else if (response.statusCode == 404) {
        return DiscountValidationResult.error('Coupon code not found');
      } else {
        return DiscountValidationResult.error('Failed to validate coupon');
      }
    } catch (e) {
      return DiscountValidationResult.error(
        'Network error. Please check your connection and try again.',
      );
    }
  }

  /// Get all available discount codes (for admin purposes)
  static Future<List<Discount>> getAvailableDiscounts() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http
          .get(
            Uri.parse(_discountsEndpoint),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final discounts =
            (data['discounts'] as List?)
                ?.map((json) => Discount.fromJson(json))
                .toList() ??
            [];

        return discounts;
      } else {
        throw Exception('Failed to fetch discounts');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Calculate discount amount for a given discount and subtotal
  static double calculateDiscountAmount(Discount discount, double subtotal) {
    if (subtotal < discount.minimumOrderValue) {
      return 0;
    }

    double discountAmount;

    switch (discount.type) {
      case DiscountType.percentage:
        discountAmount = subtotal * (discount.value / 100);
        break;
      case DiscountType.fixed:
        discountAmount = discount.value;
        break;
      case DiscountType.freeShipping:
        // For now, assume shipping cost is fixed at 9.99
        // This could be made configurable later
        discountAmount = 9.99;
        break;
      default:
        discountAmount = 0;
    }

    // Apply maximum discount limit if set
    if (discount.maximumDiscount != null &&
        discountAmount > discount.maximumDiscount!) {
      discountAmount = discount.maximumDiscount!;
    }

    // Ensure discount doesn't exceed subtotal
    if (discountAmount > subtotal) {
      discountAmount = subtotal;
    }

    return double.parse(discountAmount.toStringAsFixed(2));
  }

  /// Check if a discount is valid for the current user and cart
  static bool isDiscountValidForCart(Discount discount, double subtotal) {
    return discount.isValid && subtotal >= discount.minimumOrderValue;
  }
}
