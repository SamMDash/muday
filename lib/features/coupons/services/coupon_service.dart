import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/services/database/offline_storage_service.dart';
import 'package:zemen/features/coupons/data/models/coupon.dart';

class CouponService {
  final http.Client _client;
  final OfflineStorageService _offlineStorageService;
  final Logger _logger = Logger();

  static Future<CouponService> create({
    http.Client? client,
    OfflineStorageService? offlineStorageService,
  }) async {
    return CouponService._internal(
      client: client ?? http.Client(),
      offlineStorageService: offlineStorageService ?? await OfflineStorageService.getInstance(),
    );
  }

  CouponService._internal({
    required http.Client client,
    required OfflineStorageService offlineStorageService,
  }) : _client = client,
       _offlineStorageService = offlineStorageService;

  /// Validate a coupon code
  Future<Coupon?> validateCoupon(String code, String userId) async {
    try {
      // Check offline first
      final offlineCoupon = await _getOfflineCoupon(code);
      
      bool isOnline = await _offlineStorageService.isOnline();
      if (!isOnline && offlineCoupon != null) {
        return _validateOfflineCoupon(offlineCoupon, userId);
      }

      // Online validation
      final response = await _client.post(
        Uri.parse('${ApiConfig.apiUrl}/coupons/validate'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'code': code,
          'userId': userId,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['coupon'] != null) {
          final coupon = Coupon.fromJson(data['coupon']);
          await _saveCouponOffline(coupon);
          return coupon;
        }
      }

      return null;
    } catch (e) {
      _logger.e('Error validating coupon: $e');
      // Fallback to offline validation
      if (offlineCoupon != null) {
        return _validateOfflineCoupon(offlineCoupon, userId);
      }
      return null;
    }
  }

  /// Apply a coupon to cart
  Future<Map<String, dynamic>?> applyCoupon({
    required String couponCode,
    required String userId,
    required double cartTotal,
    required List<String> productIds,
    required List<String> categoryIds,
  }) async {
    try {
      final coupon = await validateCoupon(couponCode, userId);
      if (coupon == null || !coupon.isValid) {
        return {
          'success': false,
          'message': 'Invalid or expired coupon code',
        };
      }

      final discount = coupon.calculateDiscount(cartTotal, productIds, categoryIds);
      if (discount <= 0) {
        return {
          'success': false,
          'message': 'This coupon is not applicable to your current cart',
        };
      }

      // Mark coupon as used (in a real app, this would be done after order completion)
      await _recordCouponUsage(coupon.id, userId);

      return {
        'success': true,
        'coupon': coupon,
        'discount': discount,
        'message': 'Coupon applied successfully!',
      };
    } catch (e) {
      _logger.e('Error applying coupon: $e');
      return {
        'success': false,
        'message': 'Failed to apply coupon. Please try again.',
      };
    }
  }

  /// Get all available coupons for a user
  Future<List<Coupon>> getAvailableCoupons(String userId) async {
    try {
      bool isOnline = await _offlineStorageService.isOnline();
      
      if (isOnline) {
        final response = await _client.get(
          Uri.parse('${ApiConfig.apiUrl}/coupons/available?userId=$userId'),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['success'] == true && data['coupons'] != null) {
            final coupons = (data['coupons'] as List)
                .map((json) => Coupon.fromJson(json))
                .toList();
            
            // Save to offline storage
            for (final coupon in coupons) {
              await _saveCouponOffline(coupon);
            }
            
            return coupons;
          }
        }
      }

      // Fallback to offline coupons
      return await _getOfflineCoupons();
    } catch (e) {
      _logger.e('Error fetching available coupons: $e');
      return await _getOfflineCoupons();
    }
  }

  /// Admin: Create a new coupon
  Future<Coupon?> createCoupon(Map<String, dynamic> couponData) async {
    try {
      final response = await _client.post(
        Uri.parse('${ApiConfig.apiUrl}/admin/coupons'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(couponData),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['coupon'] != null) {
          final coupon = Coupon.fromJson(data['coupon']);
          await _saveCouponOffline(coupon);
          return coupon;
        }
      }

      return null;
    } catch (e) {
      _logger.e('Error creating coupon: $e');
      return null;
    }
  }

  /// Admin: Get all coupons
  Future<List<Coupon>> getAllCoupons() async {
    try {
      final response = await _client.get(
        Uri.parse('${ApiConfig.apiUrl}/admin/coupons'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['coupons'] != null) {
          return (data['coupons'] as List)
              .map((json) => Coupon.fromJson(json))
              .toList();
        }
      }

      return [];
    } catch (e) {
      _logger.e('Error fetching all coupons: $e');
      return [];
    }
  }

  /// Get predefined promotional coupons
  List<Coupon> getPromotionalCoupons() {
    final now = DateTime.now();
    return [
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
  }

  // Private helper methods
  Future<Coupon?> _getOfflineCoupon(String code) async {
    try {
      final db = await _offlineStorageService.database;
      final result = await db.query(
        'coupons',
        where: 'code = ?',
        whereArgs: [code],
        limit: 1,
      );

      if (result.isNotEmpty) {
        return Coupon.fromJson(result.first);
      }
      return null;
    } catch (e) {
      _logger.e('Error getting offline coupon: $e');
      return null;
    }
  }

  Future<List<Coupon>> _getOfflineCoupons() async {
    try {
      final db = await _offlineStorageService.database;
      final result = await db.query('coupons');
      return result.map((json) => Coupon.fromJson(json)).toList();
    } catch (e) {
      _logger.e('Error getting offline coupons: $e');
      return [];
    }
  }

  Future<void> _saveCouponOffline(Coupon coupon) async {
    try {
      final db = await _offlineStorageService.database;
      await db.insert(
        'coupons',
        coupon.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      _logger.e('Error saving coupon offline: $e');
    }
  }

  Coupon? _validateOfflineCoupon(Coupon coupon, String userId) {
    if (!coupon.isValid) return null;
    
    // Additional offline validation logic can be added here
    // For now, return the coupon if it's valid
    return coupon;
  }

  Future<void> _recordCouponUsage(String couponId, String userId) async {
    try {
      // In a real app, this would make an API call to record usage
      // For now, just log it
      _logger.i('Coupon $couponId used by user $userId');
    } catch (e) {
      _logger.e('Error recording coupon usage: $e');
    }
  }
}