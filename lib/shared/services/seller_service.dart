import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import '../models/navigation_model.dart';
import '../../features/products/data/models/product.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import '../constants/catalog_taxonomy.dart';

/// Seller Service for marketplace navigation
/// Handles Supabase calls to fetch sellers (users with role 'seller')
class SellerService {
  static final SupabaseClient _client = Supabase.instance.client;
  static final LocalEntityStore _localStore =
      LocalEntityStore(supabase: _client);

  static const List<String> _preferredCategories =
      CatalogTaxonomy.primaryCategories;

  static String? get _authenticatedUserId {
    final auth = _client.auth;
    final userId = auth.currentUser?.id;
    if (userId == null || userId.isEmpty || auth.currentSession == null) {
      return null;
    }
    return userId;
  }

  static int _toCount(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static Map<String, dynamic> _sellerProfileMap(Map<String, dynamic> seller) {
    final raw = seller['seller_profile'] ?? seller['seller_profiles'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return {};
  }

  static List<String> get supportedCategories =>
      List.unmodifiable(_preferredCategories);

  static String normalizeCategoryForComparison(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty) return 'OTHERS';
    if (value.contains('habesha') || value.contains('kemis')) {
      return 'HABESHA DRESS';
    }
    if (value.contains('chiffon')) {
      return 'CHIFFON';
    }
    if (value.contains('leather')) {
      return 'LEATHER';
    }
    if (value.contains('jewell') ||
        value.contains('jewel') ||
        value.contains('jewelry')) {
      return 'JEWELRIES';
    }
    return 'OTHERS';
  }

  /// Get sellers by category from Supabase 'profiles' table
  static Future<CategorySellersResult> getSellersByCategoryResult(
    String category,
  ) async {
    final categoryUpper = category.toUpperCase();
    final entityType = 'seller_category_$categoryUpper';
    final requestUserId = _authenticatedUserId;
    if (requestUserId == null) {
      return CategorySellersResult(
        sellers: [],
        category: categoryUpper,
        requestedCategory: categoryUpper,
        isFallback: true,
      );
    }

    // Return the last committed local snapshot immediately, then reconcile silently.
    try {
      final cached = await _localStore.getAll(entityType, expectedUserId: requestUserId);
      if (_authenticatedUserId != requestUserId) {
        return CategorySellersResult(sellers: [], category: categoryUpper,
            requestedCategory: categoryUpper, isFallback: true);
      }
      if (cached.isNotEmpty) {
        unawaited(_refreshSellerCategory(entityType, categoryUpper, requestUserId));
        return CategorySellersResult(
          sellers: cached.map((entry) => SellerItem.fromJson(entry.payload)).toList(),
          category: categoryUpper, requestedCategory: categoryUpper, isFallback: true);
      }
    } catch (cacheError) {
      AppLogger.getModuleLogger('SellerService')
          .w('Seller category local read deferred: $cacheError');
    }

    try {
      // Query public_profiles view for role='seller' and matching business category
      final response = await _client
          .from('public_profiles')
          .select('*')
          .eq('role', 'seller')
          .eq('business_category', categoryUpper);

      if (_authenticatedUserId != requestUserId) {
        return CategorySellersResult(
          sellers: [],
          category: categoryUpper,
          requestedCategory: categoryUpper,
          isFallback: true,
        );
      }
      final List<dynamic> data = response;
      final sellers = data.map((s) => SellerItem.fromJson(s)).toList();
      try {
        await _localStore.replaceSnapshot(
          entityType: entityType,
          expectedUserId: requestUserId,
          records: {
            for (final row in data)
              row['id'].toString(): Map<String, dynamic>.from(row as Map),
          },
        );
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Seller category cache write deferred: $cacheError');
      }
      if (_authenticatedUserId != requestUserId) {
        return CategorySellersResult(
          sellers: [],
          category: categoryUpper,
          requestedCategory: categoryUpper,
          isFallback: true,
        );
      }

      return CategorySellersResult(
        sellers: sellers,
        category: categoryUpper,
        requestedCategory: categoryUpper,
        isFallback: false,
      );
    } catch (e) {
      AppLogger.getModuleLogger(
        'SellerService',
      ).e('Error fetching sellers: $e');
      if (_authenticatedUserId != requestUserId) {
        return CategorySellersResult(
          sellers: [],
          category: categoryUpper,
          requestedCategory: categoryUpper,
          isFallback: true,
        );
      }
      try {
        final cached = await _localStore.getAll(
          entityType,
          expectedUserId: requestUserId,
        );
        if (_authenticatedUserId == requestUserId && cached.isNotEmpty) {
          return CategorySellersResult(
            sellers: cached.map((entry) => SellerItem.fromJson(entry.payload)).toList(),
            category: categoryUpper,
            requestedCategory: categoryUpper,
            isFallback: true,
          );
        }
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Seller category cache unavailable: $cacheError');
      }
      return CategorySellersResult(
        sellers: [],
        category: categoryUpper,
        requestedCategory: categoryUpper,
        isFallback: true,
      );
    }
  }

  /// Get sellers by category
  static Future<List<SellerItem>> getSellersByCategory(String category) async {
    final result = await getSellersByCategoryResult(category);
    return result.sellers;
  }

  /// Get all sellers across all categories
  static Future<Map<String, List<SellerItem>>> getAllSellers() async {
    final requestUserId = _authenticatedUserId;
    if (requestUserId == null) return {};
    final categories = _preferredCategories;
    final Map<String, List<SellerItem>> allSellers = {};

    for (final category in categories) {
      if (_authenticatedUserId != requestUserId) return {};
      try {
        final sellers = await getSellersByCategory(category);
        if (_authenticatedUserId != requestUserId) return {};
        allSellers[category] = sellers;
      } catch (e) {
        allSellers[category] = [];
      }
    }

    return _authenticatedUserId == requestUserId ? allSellers : {};
  }

  /// Get top featured sellers from Supabase
  static Future<List<SellerItem>> getTopSellers({int limit = 6}) async {
    final requestUserId = _authenticatedUserId;
    if (requestUserId == null) return [];
    final entityType = 'seller_featured_$limit';
    try {
      final cached = await _localStore.getAll(entityType, expectedUserId: requestUserId);
      if (_authenticatedUserId != requestUserId) return [];
      if (cached.isNotEmpty) {
        unawaited(_refreshFeaturedSellers(entityType, limit, requestUserId));
        return cached.map((entry) => SellerItem.fromJson(entry.payload))
            .take(limit).toList(growable: false);
      }
    } catch (cacheError) {
      AppLogger.getModuleLogger('SellerService')
          .w('Featured seller local read deferred: $cacheError');
    }
    try {
      final response = await _client
          .from('public_profiles')
          .select('*')
          .eq('role', 'seller')
          .limit(limit);

      if (_authenticatedUserId != requestUserId) return [];
      final List<dynamic> data = response;
      final sellers = data.map((s) => SellerItem.fromJson(s)).toList();
      try {
        await _localStore.replaceSnapshot(
          entityType: entityType,
          expectedUserId: requestUserId,
          records: {
            for (final row in data)
              row['id'].toString(): Map<String, dynamic>.from(row as Map),
          },
        );
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Featured seller cache write deferred: $cacheError');
      }
      return _authenticatedUserId == requestUserId ? sellers : [];
    } catch (e) {
      AppLogger.getModuleLogger(
        'SellerService',
      ).e('Error fetching top sellers: $e');
      if (_authenticatedUserId != requestUserId) return [];
      try {
        final cached = await _localStore.getAll(
          entityType,
          expectedUserId: requestUserId,
        );
        if (_authenticatedUserId == requestUserId) {
          return cached.map((entry) => SellerItem.fromJson(entry.payload)).toList();
        }
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Featured seller cache unavailable: $cacheError');
      }
      return [];
    }
  }

  /// Get seller profile by ID with products from Supabase
  static Future<SellerProfile?> getSellerProfile(String sellerId) async {
    final requestUserId = _authenticatedUserId;
    if (requestUserId == null) return null;
    try {
      final cached = await _localStore.getById('seller_profile', sellerId);
      if (_authenticatedUserId != requestUserId) return null;
      if (cached != null) {
        final cachedSeller = Map<String, dynamic>.from(
          cached.payload['seller'] as Map,
        );
        final cachedProfile = _sellerProfileMap(cachedSeller);
        final cachedRole =
            (cachedSeller['role'] ?? 'seller').toString().toLowerCase();
        final cachedApproval =
            (cachedProfile['approval_status'] ??
                    cachedProfile['approvalStatus'] ??
                    'approved')
                .toString()
                .toLowerCase();
        if (cachedRole != 'seller' || cachedApproval != 'approved') {
          return null;
        }
        unawaited(_refreshSellerProfile(sellerId, requestUserId));
        return _sellerProfileFromPayload(cached.payload);
      }
    } catch (cacheError) {
      AppLogger.getModuleLogger('SellerService')
          .w('Seller profile local read deferred: $cacheError');
    }
    try {
      // 1. Fetch seller info from public_profiles
      final sellerResponse =
          await _client
              .from('public_profiles')
              .select('*')
              .eq('id', sellerId)
              .maybeSingle();

      if (_authenticatedUserId != requestUserId || sellerResponse == null) {
        return null;
      }

      // Ensure a buyer profile cannot be accidentally interpreted as a seller
      final role = (sellerResponse['role'] ?? '').toString().toLowerCase();
      final approval = (sellerResponse['approval_status'] ?? '').toString().toLowerCase();
      if (role != 'seller' || (approval.isNotEmpty && approval != 'approved')) {
        return null;
      }

      final seller = SellerItem.fromJson(sellerResponse);

      // 2. Fetch seller's products
      final productsResponse = await _client
          .from('products')
          .select()
          .eq('seller_id', sellerId)
          .eq('status', 'approved');

      if (_authenticatedUserId != requestUserId) return null;
      final List<dynamic> productsData = productsResponse;
      final products = productsData.map((p) => Product.fromJson(p)).toList();

      try {
        await _localStore.replaceSnapshot(
          entityType: 'seller_profile',
          expectedUserId: requestUserId,
          records: {
            sellerId: {
              'seller': Map<String, dynamic>.from(sellerResponse),
              'products': productsData
                  .map((item) => Map<String, dynamic>.from(item as Map))
                  .toList(),
            },
          },
        );
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Seller profile cache write deferred: $cacheError');
      }
      if (_authenticatedUserId != requestUserId) return null;
      final sellerProfile = _sellerProfileMap(sellerResponse);
      return SellerProfile(
        seller: seller,
        products: products,
        followersCount: _toCount(
          sellerProfile['followers_count'] ?? sellerProfile['followersCount'],
        ),
        reportsCount: _toCount(
          sellerProfile['reports_count'] ?? sellerProfile['reportsCount'],
        ),
      );
    } catch (e) {
      AppLogger.getModuleLogger(
        'SellerService',
      ).e('Error fetching seller profile: $e');
      if (_authenticatedUserId != requestUserId) return null;
      try {
        final cached = await _localStore.getById('seller_profile', sellerId);
        if (_authenticatedUserId != requestUserId || cached == null) return null;
        final sellerJson = Map<String, dynamic>.from(cached.payload['seller'] as Map);
        final seller = SellerItem.fromJson(sellerJson);
        final rawProducts = cached.payload['products'] as List? ?? const [];
        final products = rawProducts
            .map((item) => Product.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
        final sellerProfile = _sellerProfileMap(sellerJson);
        return SellerProfile(
          seller: seller,
          products: products,
          followersCount: _toCount(
            sellerProfile['followers_count'] ?? sellerProfile['followersCount'],
          ),
          reportsCount: _toCount(
            sellerProfile['reports_count'] ?? sellerProfile['reportsCount'],
          ),
        );
      } catch (cacheError) {
        AppLogger.getModuleLogger('SellerService')
            .w('Seller profile cache unavailable: $cacheError');
        return null;
      }
    }
  }

  static Future<void> _refreshSellerCategory(String entityType, String category,
      String expectedUserId) async {
    try {
      final response = await _client.from('public_profiles').select('*')
          .eq('role', 'seller').eq('business_category', category);
      if (_authenticatedUserId != expectedUserId) return;
      final rows = List<Map<String, dynamic>>.from(response);
      await _localStore.replaceSnapshot(entityType: entityType,
          expectedUserId: expectedUserId,
          records: {for (final row in rows) row['id'].toString(): row});
    } catch (e) {
      AppLogger.getModuleLogger('SellerService')
          .w('Background seller category refresh deferred (${e.runtimeType})');
    }
  }

  static Future<void> _refreshFeaturedSellers(String entityType, int limit,
      String expectedUserId) async {
    try {
      final response = await _client.from('public_profiles').select('*')
          .eq('role', 'seller').limit(limit);
      if (_authenticatedUserId != expectedUserId) return;
      final rows = List<Map<String, dynamic>>.from(response);
      await _localStore.replaceSnapshot(entityType: entityType,
          expectedUserId: expectedUserId,
          records: {for (final row in rows) row['id'].toString(): row});
    } catch (e) {
      AppLogger.getModuleLogger('SellerService')
          .w('Background featured seller refresh deferred (${e.runtimeType})');
    }
  }

  static SellerProfile _sellerProfileFromPayload(Map<String, dynamic> payload) {
    final sellerJson = Map<String, dynamic>.from(payload['seller'] as Map);
    final seller = SellerItem.fromJson(sellerJson);
    final rawProducts = payload['products'] as List? ?? const [];
    final products = rawProducts.map((item) =>
        Product.fromJson(Map<String, dynamic>.from(item as Map))).toList(growable: false);
    final profile = _sellerProfileMap(sellerJson);
    return SellerProfile(
      seller: seller, products: products,
      followersCount: _toCount(profile['followers_count'] ?? profile['followersCount']),
      reportsCount: _toCount(profile['reports_count'] ?? profile['reportsCount']));
  }

  static Future<void> _refreshSellerProfile(String sellerId, String expectedUserId) async {
    try {
      final sellerResponse = await _client.from('public_profiles').select('*')
          .eq('id', sellerId).maybeSingle();
      if (_authenticatedUserId != expectedUserId || sellerResponse == null) return;
      final role = (sellerResponse['role'] ?? '').toString().toLowerCase();
      final approval = (sellerResponse['approval_status'] ?? '').toString().toLowerCase();
      if (role != 'seller' || (approval.isNotEmpty && approval != 'approved')) return;
      final response = await _client.from('products').select()
          .eq('seller_id', sellerId).eq('status', 'approved');
      if (_authenticatedUserId != expectedUserId) return;
      final products = List<Map<String, dynamic>>.from(response);
      await _localStore.replaceSnapshot(entityType: 'seller_profile',
          expectedUserId: expectedUserId,
          records: {sellerId: {'seller': Map<String, dynamic>.from(sellerResponse),
            'products': products}});
    } catch (e) {
      AppLogger.getModuleLogger('SellerService')
          .w('Background seller profile refresh deferred (${e.runtimeType})');
    }
  }

  /// Follow a seller in Supabase
  static Future<int?> followSeller(String sellerId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null || _authenticatedUserId != user.id) return null;

      // This is a placeholder for a more complex follow logic (e.g., a follows table)
      // For now, we'll just mock success if the user is authenticated
      return 1;
    } catch (e) {
      return null;
    }
  }

  /// Contact seller via Supabase (Placeholder)
  static Future<bool> contactSeller(
    String sellerId, {
    required String subject,
    required String message,
    String? fromEmail,
  }) async {
    try {
      final requestUserId = _authenticatedUserId;
      if (requestUserId == null) return false;
      // In a real Supabase app, you might insert into a 'contact_requests' table
      // and have an Edge Function send the email.
      if (_authenticatedUserId != requestUserId) return false;
      await _client.from('chat_messages').insert({
        'receiver_id': sellerId,
        'message': '$subject: $message',
        'sender_id': requestUserId,
      });
      return _authenticatedUserId == requestUserId;
    } catch (e) {
      return false;
    }
  }

  /// Report a seller in Supabase
  static Future<int?> reportSeller(String sellerId, String reason) async {
    try {
      if (_authenticatedUserId == null) return null;
      // Logic for reporting a seller (e.g., inserting into a reports table)
      return 1;
    } catch (e) {
      return null;
    }
  }

  /// Clear cache (Placeholder for compatibility)
  static void clearCache() {
    // No-op for now as we don't have a static cache in this implementation
  }

  /// Get categories with seller counts from Supabase
  static Future<List<CatalogItem>> getCategoriesWithSellerCounts() async {
    // In Supabase, we can just return our preferred categories for now
    return _preferredCategories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value;

      return CatalogItem(
        id: category.toLowerCase().replaceAll(' ', '-'),
        name: category,
        isSelected: index == 0,
        categoryType: 'primary',
      );
    }).toList();
  }
}

/// Seller profile model with products and additional data
class SellerProfile {
  final SellerItem seller;
  final List<Product> products;
  final int followersCount;
  final int reportsCount;

  SellerProfile({
    required this.seller,
    required this.products,
    required this.followersCount,
    required this.reportsCount,
  });

  factory SellerProfile.fromJson(Map<String, dynamic> json) {
    final sellerJson = Map<String, dynamic>.from(
      (json['seller'] as Map?) ?? json,
    );
    final profile = SellerService._sellerProfileMap(sellerJson);
    final rawProducts = json['products'] as List? ?? const [];
    return SellerProfile(
      seller: SellerItem.fromJson(sellerJson),
      products: rawProducts
          .map((product) => Product.fromJson(
                Map<String, dynamic>.from(product as Map),
              ))
          .toList(growable: false),
      followersCount: SellerService._toCount(
        json['followersCount'] ??
            profile['followers_count'] ??
            profile['followersCount'],
      ),
      reportsCount: SellerService._toCount(
        json['reportsCount'] ??
            profile['reports_count'] ??
            profile['reportsCount'],
      ),
    );
  }
}

class CategorySellersResult {
  final List<SellerItem> sellers;
  final String category;
  final String requestedCategory;
  final bool isFallback;

  const CategorySellersResult({
    required this.sellers,
    required this.category,
    required this.requestedCategory,
    required this.isFallback,
  });
}

/// Simplified Seller Item Model for Marketplace
class SellerItem {
  final String id;
  final String name;
  final String? shopName;
  final String? imageUrl;
  final double rating;
  final int totalSales;
  final String? category;
  final bool isVerified;

  // Added missing fields for UI compatibility
  final List<String> businessImages;
  final String businessName;
  final String registrationType;
  final String approvalStatus;
  final List<String> specialties;
  final DateTime? joinedMarketplaceAt;
  final String? businessDescription;
  final String businessCategory;
  final String businessType;
  final String email;
  final Map<String, String> businessAddress;
  final String phone;
  final String businessLocation;
  final int establishedYear;

  SellerItem({
    required this.id,
    required this.name,
    this.shopName,
    this.imageUrl,
    this.rating = 0.0,
    this.totalSales = 0,
    this.category,
    this.isVerified = false,
    this.businessImages = const [],
    this.businessName = '',
    this.registrationType = 'self-registered',
    this.approvalStatus = 'approved',
    this.specialties = const [],
    this.joinedMarketplaceAt,
    this.businessDescription,
    this.businessCategory = '',
    this.businessType = 'Retail',
    this.email = '',
    this.businessAddress = const {},
    this.phone = '',
    this.businessLocation = 'Unknown',
    this.establishedYear = 2024,
  });

  String? get primaryImageUrl =>
      imageUrl ?? (businessImages.isNotEmpty ? businessImages.first : null);

  factory SellerItem.fromJson(Map<String, dynamic> json) {
    // Safely extract seller profile (can be a Map or a List containing a Map)
    Map<String, dynamic> profile = {};
    final rawSeller =
        json['seller_profile'] ??
        json['seller_profiles'] ??
        json['sellerProfile'] ??
        json['sellerProfiles'];
    if (rawSeller is Map) {
      profile = Map<String, dynamic>.from(rawSeller);
    } else if (rawSeller is List && rawSeller.isNotEmpty) {
      profile = Map<String, dynamic>.from(rawSeller.first);
    } else {
      profile = Map<String, dynamic>.from(json);
    }

    // Address can be 'businessAddress' or 'business_address'
    final addressRaw =
        profile['businessAddress'] ?? profile['business_address'];
    final address =
        addressRaw is Map<String, dynamic> ? addressRaw : <String, dynamic>{};

    String location = 'Unknown';
    if (address['city']?.isNotEmpty == true) {
      location = address['city']!;
      if (address['region']?.isNotEmpty == true) {
        location += ', ${address['region']}';
      }
    }

    final String bName =
        (profile['shopName'] ??
                profile['shop_name'] ??
                profile['businessName'] ??
                profile['business_name'] ??
                json['display_name'] ??
                json['name'] ??
                'Unknown Shop')
            .toString();

    // Resolve the seller's primary image using a standard fallback chain.
    final resolvedImageUrl = resolveSellerImageUrl(json, profile: profile);

    // Extract and normalize business images from the most common payload
    // shapes. Logo / avatar / photo keys are identity images used for the
    // primary-image fallback chain, not gallery entries, so exclude them.
    final normalizedBusinessImages = resolveSellerImageList(
      json,
      profile: profile,
      excludeKeys: const {
        'logo_url',
        'logoUrl',
        'photo_url',
        'photoUrl',
        'avatar_url',
        'avatarUrl',
        'profile_image_url',
        'profileImageUrl',
      },
    );

    return SellerItem(
      id: json['id']?.toString() ?? '',
      name:
          (json['display_name'] ?? json['name'] ?? 'Unknown Seller').toString(),
      shopName: bName,
      imageUrl: resolvedImageUrl,
      rating: ((profile['rating'] ?? 0.0) as num).toDouble(),
      totalSales:
          ((profile['totalSales'] ?? profile['total_sales'] ?? 0) as num)
              .toInt(),
      category:
          (profile['businessCategory'] ?? profile['business_category'])
              ?.toString(),
      isVerified:
          profile['isVerified'] == true || profile['is_verified'] == true,
      businessImages: normalizedBusinessImages,
      businessName: bName,
      registrationType:
          (profile['registrationType'] ?? profile['registration_type'])
              ?.toString() ??
          'self-registered',
      approvalStatus:
          (profile['approvalStatus'] ?? profile['approval_status'])
              ?.toString() ??
          'approved',
      specialties:
          (profile['specialties'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      joinedMarketplaceAt:
          json['created_at'] != null
              ? DateTime.parse(json['created_at'].toString())
              : null,
      businessDescription:
          (profile['businessDescription'] ?? profile['business_description'])
              ?.toString(),
      businessCategory:
          (profile['businessCategory'] ?? profile['business_category'])
              ?.toString() ??
          '',
      businessType:
          (profile['businessType'] ?? profile['business_type'])?.toString() ??
          'Retail',
      email: json['email']?.toString() ?? '',
      businessAddress: address.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      ),
      phone: json['phone']?.toString() ?? address['phone']?.toString() ?? '',
      businessLocation: location,
      establishedYear:
          (profile['establishedYear'] ?? profile['established_year']) != null
              ? ((profile['establishedYear'] ?? profile['established_year'])
                      as num)
                  .toInt()
              : 2024,
    );
  }
}
