import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../data/models/coupon_models.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

/// Service for managing marketing campaigns, coupons, and promotional features
class MarketingService {
  static String get _baseUrl => '${ApiConfig.apiUrl}/marketing';
  final Logger _logger = Logger();

  // Singleton pattern
  static MarketingService? _instance;
  static MarketingService get instance => _instance ??= MarketingService._();
  MarketingService._();

  /// Get all available coupons
  Future<List<Coupon>> getAllCoupons({
    bool? isActive,
    bool? isPublic,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (isActive != null) queryParams['isActive'] = isActive.toString();
      if (isPublic != null) queryParams['isPublic'] = isPublic.toString();

      final uri = Uri.parse(
        '$_baseUrl/coupons',
      ).replace(queryParameters: queryParams);
      final response = await http.get(
        uri,
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final coupons =
            (data['coupons'] as List? ?? [])
                .map((c) => Coupon.fromJson(c))
                .toList();
        return coupons;
      } else if (response.statusCode == 404) {
        // Return mock data if API endpoint doesn't exist yet
        return _getMockCoupons();
      } else {
        throw Exception('Failed to fetch coupons: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching coupons: $e');
      // Return mock data as fallback
      return _getMockCoupons();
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
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final requestData = {
        'couponCode': couponCode,
        'orderValue': orderValue,
        'productIds': productIds,
        'categoryIds': categoryIds,
        'userId': userId,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/coupons/apply'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          final coupon = Coupon.fromJson(data['coupon']);
          return CouponApplication.success(
            coupon: coupon,
            discountAmount: (data['discountAmount'] ?? 0).toDouble(),
            originalAmount: orderValue,
          );
        } else {
          // Get the coupon info even if application failed
          final couponData = _getCouponByCode(couponCode);
          return CouponApplication.error(
            coupon: couponData ?? _createErrorCoupon(couponCode),
            errorMessage: data['message'] ?? 'Coupon application failed',
            originalAmount: orderValue,
          );
        }
      } else {
        throw Exception('Failed to apply coupon: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error applying coupon: $e');

      // Try to get coupon info for mock validation
      final mockCoupons = _getMockCoupons();
      final coupon = mockCoupons.firstWhere(
        (c) => c.code.toLowerCase() == couponCode.toLowerCase(),
        orElse: () => _createErrorCoupon(couponCode),
      );

      if (coupon.id.isNotEmpty && coupon.isValid) {
        final discount = coupon.calculateDiscount(
          orderValue,
          productIds: productIds,
        );
        return CouponApplication.success(
          coupon: coupon,
          discountAmount: discount,
          originalAmount: orderValue,
        );
      } else {
        return CouponApplication.error(
          coupon: coupon,
          errorMessage: 'Invalid or expired coupon code',
          originalAmount: orderValue,
        );
      }
    }
  }

  /// Get coupon by code
  Future<Coupon?> getCouponByCode(String code) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/coupons/code/$code'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Coupon.fromJson(data);
      } else {
        return null;
      }
    } catch (e) {
      _logger.e('Error fetching coupon by code: $e');
      return _getCouponByCode(code);
    }
  }

  /// Create a new coupon (admin only)
  Future<Coupon?> createCoupon(Coupon coupon) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/coupons'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(coupon.toJson()),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return Coupon.fromJson(data);
      } else {
        throw Exception('Failed to create coupon: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error creating coupon: $e');
      return null;
    }
  }

  /// Update a coupon (admin only)
  Future<Coupon?> updateCoupon(String couponId, Coupon coupon) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http.put(
        Uri.parse('$_baseUrl/coupons/$couponId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(coupon.toJson()),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Coupon.fromJson(data);
      } else {
        throw Exception('Failed to update coupon: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error updating coupon: $e');
      return null;
    }
  }

  /// Delete a coupon (admin only)
  Future<bool> deleteCoupon(String couponId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/coupons/$couponId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      return response.statusCode == 200;
    } catch (e) {
      _logger.e('Error deleting coupon: $e');
      return false;
    }
  }

  /// Get promotional campaigns
  Future<List<PromotionalCampaign>> getCampaigns({
    bool? isActive,
    CampaignType? type,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      final queryParams = <String, String>{};

      if (isActive != null) queryParams['isActive'] = isActive.toString();
      if (type != null) queryParams['type'] = type.name;

      final uri = Uri.parse(
        '$_baseUrl/campaigns',
      ).replace(queryParameters: queryParams);
      final response = await http.get(
        uri,
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['campaigns'] as List? ?? [])
            .map((c) => PromotionalCampaign.fromJson(c))
            .toList();
      } else {
        throw Exception('Failed to fetch campaigns: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching campaigns: $e');
      return _getMockCampaigns();
    }
  }

  /// Get user's coupon usage history
  Future<List<CouponUsage>> getUserCouponHistory(String userId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/usage/user/$userId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['usage'] as List? ?? [])
            .map((u) => CouponUsage.fromJson(u))
            .toList();
      } else {
        throw Exception('Failed to fetch coupon usage: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching coupon usage: $e');
      return [];
    }
  }

  // MARK: - Mock Data Methods (for development and fallback)

  List<Coupon> _getMockCoupons() {
    final now = DateTime.now();

    return [
      Coupon(
        id: 'coupon_1',
        code: 'WELCOME10',
        title: 'Welcome Discount',
        description: 'Get 10% off your first order',
        type: CouponType.percentage,
        value: 10.0,
        minimumOrderValue: 50.0,
        validFrom: now.subtract(const Duration(days: 30)),
        validUntil: now.add(const Duration(days: 60)),
        usageLimit: 1000,
        usageCount: 245,
        isActive: true,
        applicableCategories: [],
        applicableProducts: [],
        excludedProducts: [],
        isFirstTimeOnly: true,
        isPublic: true,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      ),
      Coupon(
        id: 'coupon_2',
        code: 'SAVE25',
        title: 'Save \$25',
        description: 'Save \$25 on orders over \$100',
        type: CouponType.fixedAmount,
        value: 25.0,
        minimumOrderValue: 100.0,
        validFrom: now.subtract(const Duration(days: 7)),
        validUntil: now.add(const Duration(days: 30)),
        usageLimit: 500,
        usageCount: 123,
        isActive: true,
        applicableCategories: ['habesha-kemis', 'chiffon'],
        applicableProducts: [],
        excludedProducts: [],
        isFirstTimeOnly: false,
        isPublic: true,
        createdAt: now.subtract(const Duration(days: 7)),
        updatedAt: now,
      ),
      Coupon(
        id: 'coupon_3',
        code: 'FREESHIP',
        title: 'Free Shipping',
        description: 'Free shipping on all orders',
        type: CouponType.freeShipping,
        value: 0.0,
        minimumOrderValue: 75.0,
        validFrom: now.subtract(const Duration(days: 14)),
        validUntil: now.add(const Duration(days: 45)),
        usageCount: 456,
        isActive: true,
        applicableCategories: [],
        applicableProducts: [],
        excludedProducts: [],
        isFirstTimeOnly: false,
        isPublic: true,
        createdAt: now.subtract(const Duration(days: 14)),
        updatedAt: now,
      ),
      Coupon(
        id: 'coupon_4',
        code: 'EXPIRED10',
        title: 'Expired Coupon',
        description: 'This coupon has expired',
        type: CouponType.percentage,
        value: 10.0,
        validFrom: now.subtract(const Duration(days: 60)),
        validUntil: now.subtract(const Duration(days: 10)),
        usageCount: 89,
        isActive: false,
        applicableCategories: [],
        applicableProducts: [],
        excludedProducts: [],
        isFirstTimeOnly: false,
        isPublic: false,
        createdAt: now.subtract(const Duration(days: 60)),
        updatedAt: now.subtract(const Duration(days: 10)),
      ),
    ];
  }

  List<PromotionalCampaign> _getMockCampaigns() {
    final now = DateTime.now();

    return [
      PromotionalCampaign(
        id: 'campaign_1',
        name: 'Summer Sale',
        description: 'Big summer discounts on fashion items',
        type: CampaignType.seasonal,
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now.add(const Duration(days: 23)),
        coupons: _getMockCoupons().take(2).toList(),
        isActive: true,
        targetAudience: 5000,
        rules: {
          'categories': ['habesha-kemis', 'chiffon'],
          'minOrderValue': 50.0,
        },
        analytics: {
          'impressions': 12500,
          'clicks': 890,
          'conversions': 234,
          'revenue': 45670.50,
        },
      ),
      PromotionalCampaign(
        id: 'campaign_2',
        name: 'New Customer Welcome',
        description: 'Welcome package for new customers',
        type: CampaignType.newCustomer,
        startDate: now.subtract(const Duration(days: 30)),
        endDate: now.add(const Duration(days: 60)),
        coupons: [_getMockCoupons().first],
        isActive: true,
        targetAudience: 1000,
        rules: {'firstTimeOnly': true},
        analytics: {
          'impressions': 3200,
          'clicks': 456,
          'conversions': 123,
          'revenue': 15420.00,
        },
      ),
    ];
  }

  Coupon? _getCouponByCode(String code) {
    final mockCoupons = _getMockCoupons();
    try {
      return mockCoupons.firstWhere(
        (c) => c.code.toLowerCase() == code.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  Coupon _createErrorCoupon(String code) {
    return Coupon(
      id: '',
      code: code,
      title: 'Invalid Coupon',
      description: 'This coupon code is not valid',
      type: CouponType.percentage,
      value: 0.0,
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
