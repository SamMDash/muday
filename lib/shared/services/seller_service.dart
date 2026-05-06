import '../models/navigation_model.dart';
import '../../core/services/api/api_service.dart';
import 'package:zemen/app/config/config.dart';
import '../../features/products/data/models/product.dart';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Helper to construct full image URLs from relative paths
String _getFullImageUrl(String imageUrl) {
  if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
    // Already a full URL, return as-is
    return imageUrl;
  }
  // Remove leading slash if present to avoid double slashes
  final path = imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl;
  return '${ApiConfig.baseUrl}/$path';
}

/// Seller Service for marketplace navigation
/// Handles API calls to fetch sellers by category for the marketplace navigation
class SellerService {
  static final ApiService _apiService = ApiService();
  static const List<String> _preferredCategories = [
    'HABESHA KEMIS',
    'CHIFFON',
    'LEATHER',
    'JEWELLERY',
  ];

  static const Set<String> _validServerCategories = {
    'HABESHA KEMIS',
    'CHIFFON',
    'LEATHER',
    'JEWELLERY',
  };

  static List<String> get supportedCategories => List.unmodifiable(
    _preferredCategories,
  );

  static String normalizeCategoryForComparison(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty) return 'OTHERS';
    if (value.contains('habesha') || value.contains('kemis')) {
      return 'HABESHA KEMIS';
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
      return 'JEWELLERY';
    }
    return 'OTHERS';
  }

  // Cache for seller data
  static Map<String, List<SellerItem>>? _cachedSellers;
  static DateTime? _lastFetched;
  static const Duration _cacheExpiration = Duration(minutes: 30);

  /// Check if cached data is still valid
  static bool _isCacheValid() {
    if (_lastFetched == null) return false;
    return DateTime.now().difference(_lastFetched!) < _cacheExpiration;
  }

  // Internal cache helpers
  static List<SellerItem>? _getCached(String categoryUpper) {
    if (!_isCacheValid()) return null;
    if (_cachedSellers == null) return null;
    return _cachedSellers![categoryUpper];
  }

  static void _saveCached(String categoryUpper, List<SellerItem> sellers) {
    _cachedSellers ??= {};
    _cachedSellers![categoryUpper] = sellers;
    _lastFetched = DateTime.now();
  }

  static CategorySellersResult _fromCacheFallback(String categoryUpper) {
    final fallback = _cachedSellers?[categoryUpper] ?? const <SellerItem>[];
    return CategorySellersResult(
      sellers: fallback,
      category: categoryUpper,
      requestedCategory: categoryUpper,
      isFallback: !_validServerCategories.contains(categoryUpper),
    );
  }

  /// Get sellers by category including backend fallback metadata.
  static Future<CategorySellersResult> getSellersByCategoryResult(
    String category,
  ) async {
    final categoryUpper = category.toUpperCase();

    // fast path: valid cache for supported categories
    final cached = _getCached(categoryUpper);
    if (cached != null && _validServerCategories.contains(categoryUpper)) {
      return CategorySellersResult(
        sellers: cached,
        category: categoryUpper,
        requestedCategory: categoryUpper,
        isFallback: false,
      );
    }

    try {
      final encodedCategory = Uri.encodeComponent(categoryUpper);
      final url = ApiConfig.getUrl('/sellers/category/$encodedCategory');
      final response = await _apiService.get(url);

      final data = response.data;
      if (data['success'] == true && data['sellers'] is List) {
        final sellers =
            (data['sellers'] as List)
                .map((s) => SellerItem.fromJson(s))
                .toList();
        final resolvedCategory =
            data['category']?.toString().trim().toUpperCase() ?? '';
        if (resolvedCategory.isNotEmpty) {
          _saveCached(resolvedCategory, sellers);
        }

        return CategorySellersResult(
          sellers: sellers,
          category: resolvedCategory.isNotEmpty ? resolvedCategory : categoryUpper,
          requestedCategory:
              data['requestedCategory']?.toString().trim().toUpperCase() ??
              categoryUpper,
          isFallback: data['isFallback'] == true,
        );
      }
    } catch (e) {
      // ignore and return cache fallback
    }

    return _fromCacheFallback(categoryUpper);
  }

  /// Get sellers by category
  static Future<List<SellerItem>> getSellersByCategory(String category) async {
    final result = await getSellersByCategoryResult(category);
    return result.sellers;
  }

  /// Get all sellers across all categories
  static Future<Map<String, List<SellerItem>>> getAllSellers() async {
    if (_cachedSellers != null && _isCacheValid()) {
      return _cachedSellers!;
    }

    final categories = _preferredCategories;
    final Map<String, List<SellerItem>> allSellers = {};

    for (final category in categories) {
      try {
        final sellers = await getSellersByCategory(category);
        allSellers[category] = sellers;
      } catch (e) {
        allSellers[category] = [];
      }
    }

    _cachedSellers = allSellers;
    _lastFetched = DateTime.now();
    return allSellers;
  }

  /// Get top featured sellers (highest rated/most popular) for home screen
  /// Returns up to [limit] sellers sorted by rating and sales
  static Future<List<SellerItem>> getTopSellers({int limit = 6}) async {
    try {
      // Fetch all sellers from all categories
      final allSellersMap = await getAllSellers();

      // Flatten all sellers into a single list
      final List<SellerItem> allSellers = [];
      allSellersMap.forEach((category, sellers) {
        allSellers.addAll(sellers);
      });

      // Remove duplicates (in case a seller appears in multiple categories)
      final uniqueSellers = <String, SellerItem>{};
      for (var seller in allSellers) {
        uniqueSellers[seller.id] = seller;
      }

      // Sort by rating (descending) and total sales (descending)
      final sortedSellers =
          uniqueSellers.values.toList()..sort((a, b) {
            // First sort by rating
            final ratingComparison = b.rating.compareTo(a.rating);
            if (ratingComparison != 0) return ratingComparison;

            // If rating is same, sort by total sales
            return b.totalSales.compareTo(a.totalSales);
          });

      // Return top sellers up to limit
      return sortedSellers.take(limit).toList();
    } catch (e) {
      // Return empty list on error
      return [];
    }
  }

  /// Get seller profile by ID with products
  static Future<SellerProfile?> getSellerProfile(String sellerId) async {
    try {
      final encodedId = Uri.encodeComponent(sellerId);
      final response = await _apiService.get(
        ApiConfig.getUrl('/sellers/$encodedId'),
      );
      final data = response.data;

      if (data['success'] == true && data['seller'] != null) {
        return SellerProfile.fromJson(data);
      }
      return null;
    } catch (e, stack) {
      if (kDebugMode) {
        AppLogger.error('SellerService.getSellerProfile failed for id: $sellerId', e, stack);
      }

      // Attempt to return a cached seller profile if available so the
      // UI can still open a seller page when the backend is temporarily failing.
      try {
        // Ensure cache is populated where possible
        if (_cachedSellers == null || !_isCacheValid()) {
          // Try a best-effort population from preferred categories
          await getAllSellers();
        }

        for (final entry in (_cachedSellers ?? {}).entries) {
          SellerItem? found;
          for (final s in entry.value) {
            if (s.id.toString().trim() == sellerId.toString().trim()) {
              found = s;
              break;
            }
          }
          if (found != null) {
            return SellerProfile(
              seller: found,
              products: const [],
              followersCount: 0,
              reportsCount: 0,
            );
          }
        }
      } catch (_) {
        // ignore fallback errors
      }

      return null;
    }
  }

  /// Clear cache
  static void clearCache() {
    _cachedSellers = null;
    _lastFetched = null;
  }

  /// Follow a seller (requires auth headers from ApiService)
  /// Follow seller. Returns updated followers count on success, null on failure.
  static Future<int?> followSeller(String sellerId) async {
    return await _postCount('/sellers/$sellerId/follow', 'followersCount');
  }

  /// Report a seller
  /// Report seller. Returns updated reports count on success, null on failure.
  static Future<int?> reportSeller(String sellerId, String reason) async {
    return await _postCount('/sellers/$sellerId/report', 'reportsCount', {
      'reason': reason,
    });
  }

  /// Helper to POST and extract an integer count field from the response
  static Future<int?> _postCount(
    String path,
    String countKey, [
    Map<String, dynamic>? data,
  ]) async {
    try {
      // Ensure full API path
      final response = await _apiService.post(
        path.startsWith('http') ? path : ApiConfig.getUrl(path),
        data: data ?? {},
      );
      final d = response.data;
      if (d != null && d['success'] == true && d[countKey] != null) {
        // Accept cases where the server returns an int or a number-like value
        final val = d[countKey];
        if (val is int) return val;
        if (val is num) return val.toInt();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Contact seller via server-side email
  static Future<bool> contactSeller(
    String sellerId, {
    required String subject,
    required String message,
    String? fromEmail,
  }) async {
    try {
      final response = await _apiService.post(
        ApiConfig.getUrl('/sellers/$sellerId/contact'),
        data: {'subject': subject, 'message': message, 'fromEmail': fromEmail},
      );
      return response.data['success'] == true;
    } catch (e) {
      return false;
    }
  }

  /// Get categories with seller counts (now using local static data)
  static Future<List<CatalogItem>> getCategoriesWithSellerCounts() async {
    try {
      final response = await _apiService.get(
        ApiConfig.getUrl('/products/brands'),
      );
      final dynamic responseData = response.data;

      List<String> rawBrands = [];
      if (responseData is List) {
        rawBrands = responseData.map((e) => e.toString()).toList();
      } else if (responseData is Map<String, dynamic>) {
        final data = responseData['data'];
        if (data is List) {
          rawBrands = data.map((e) => e.toString()).toList();
        }
      }

      final brands =
          rawBrands.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

      if (brands.isNotEmpty) {
        // Sort brands according to _preferredCategories
        final sortedBrands = [...brands];
        sortedBrands.sort((a, b) {
          final indexA = _preferredCategories.indexOf(a.toUpperCase());
          final indexB = _preferredCategories.indexOf(b.toUpperCase());
          
          if (indexA != -1 && indexB != -1) return indexA.compareTo(indexB);
          if (indexA != -1) return -1;
          if (indexB != -1) return 1;
          return a.compareTo(b);
        });
        return _buildCatalogItems(sortedBrands);
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        AppLogger.error(
          'SellerService: failed to fetch categories from server, using fallback',
          e,
          stackTrace,
        );
      }
    }

    return _buildCatalogItems(_preferredCategories);
  }

  static List<CatalogItem> _buildCatalogItems(List<String> categories) {
    return categories.asMap().entries.map((entry) {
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
    return SellerProfile(
      seller: SellerItem.fromJson(json['seller']),
      products:
          (json['products'] as List? ?? [])
              .map((p) => Product.fromJson(p))
              .toList(),
      followersCount: json['followersCount'] ?? 0,
      reportsCount: json['reportsCount'] ?? 0,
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

/// Seller item model for marketplace
class SellerItem {
  final String id;
  final String name;
  final String businessName;
  final String? businessDescription;
  final String businessCategory;
  final List<String> businessImages;
  final double rating;
  final int totalSales;
  final bool isVerified;
  final int? establishedYear;
  final List<String> specialties;
  final DateTime? joinedMarketplaceAt;
  final Map<String, String> socialMedia;
  final Map<String, String> businessAddress;

  // Additional trust-related properties
  final String businessType;
  final String businessLocation;
  final String email;
  final String phone;
  // Seller registration & approval status
  final String registrationType; // 'admin' or 'self-registered'
  final String approvalStatus; // 'pending', 'approved', or 'rejected'
  final String? approvalRejectionReason; // Reason if rejected

  SellerItem({
    required this.id,
    required this.name,
    required this.businessName,
    this.businessDescription,
    required this.businessCategory,
    required this.businessImages,
    required this.rating,
    required this.totalSales,
    required this.isVerified,
    this.establishedYear,
    required this.specialties,
    this.joinedMarketplaceAt,
    required this.socialMedia,
    required this.businessAddress,
    this.businessType = 'Retail',
    this.businessLocation = 'Unknown',
    this.email = 'contact@store.com',
    this.phone = '+1-555-0123',
    this.registrationType = 'admin',
    this.approvalStatus = 'approved',
    this.approvalRejectionReason,
  });

  factory SellerItem.fromJson(Map<String, dynamic> json) {
    // Convert relative image paths to full URLs
    List<String> processedImages = [];
    if (json['businessImages'] != null) {
      processedImages =
          (json['businessImages'] as List).map((img) {
            final imageUrl = img.toString();
            return _getFullImageUrl(imageUrl);
          }).toList();
    }

    // Debug: Log raw image data
    if (kDebugMode) {
      AppLogger.debug(
        'SellerItem.fromJson: businessImages raw = ${json['businessImages']}',
      );
      AppLogger.debug(
        'SellerItem.fromJson: processedImages = $processedImages',
      );
    }

    // Extract business address info
    final businessAddress = Map<String, String>.from(
      json['businessAddress'] ?? {},
    );

    // Build location string from address
    String location = 'Unknown';
    if (businessAddress['city']?.isNotEmpty == true) {
      location = businessAddress['city']!;
      if (businessAddress['region']?.isNotEmpty == true) {
        location += ', ${businessAddress['region']}';
      }
    } else if (businessAddress['region']?.isNotEmpty == true) {
      location = businessAddress['region']!;
    }

    // Robust ID parsing
    String id = '';
    final rawId = json['_id'] ?? json['id'];
    if (rawId != null) {
      if (rawId is String) {
        id = rawId;
      } else if (rawId is Map && rawId.containsKey('\$oid')) {
        id = rawId['\$oid'].toString();
      } else {
        id = rawId.toString();
      }
    }

    return SellerItem(
      id: id,
      name: json['name'] ?? '',
      businessName: json['businessName'] ?? '',
      businessDescription: json['businessDescription'],
      businessCategory: json['businessCategory'] ?? '',
      businessImages: processedImages,
      rating: (json['rating'] ?? 0).toDouble(),
      totalSales: json['totalSales'] ?? 0,
      isVerified: json['isVerified'] ?? false,
      establishedYear: json['establishedYear'],
      specialties: List<String>.from(json['specialties'] ?? []),
      joinedMarketplaceAt:
          json['joinedMarketplaceAt'] != null
              ? DateTime.parse(json['joinedMarketplaceAt'])
              : null,
      socialMedia: Map<String, String>.from(json['socialMedia'] ?? {}),
      businessAddress: businessAddress,
      businessType: json['businessType'] ?? 'Retail Store',
      businessLocation: json['businessLocation'] ?? location,
      email: json['email'] ?? '',
      phone: businessAddress['phone'] ?? json['phone'] ?? '',
      registrationType: json['registrationType'] ?? 'admin',
      approvalStatus: json['approvalStatus'] ?? 'approved',
      approvalRejectionReason: json['approvalRejectionReason'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'businessName': businessName,
      'businessDescription': businessDescription,
      'businessCategory': businessCategory,
      'businessImages': businessImages,
      'rating': rating,
      'totalSales': totalSales,
      'isVerified': isVerified,
      'establishedYear': establishedYear,
      'specialties': specialties,
      'joinedMarketplaceAt': joinedMarketplaceAt?.toIso8601String(),
      'socialMedia': socialMedia,
      'businessAddress': businessAddress,
    };
  }
}
