import 'dart:developer';
import 'attribute_models.dart';
import 'package:zemen/app/config/config.dart';

/// A model class representing a product in the e-commerce application.
///
/// This class matches the server-side Product model and includes additional
/// client-side properties for UI functionality with hierarchical Fashion Nova-style categories.
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category; // Unified category name from the catalog structure
  final String brand;
  final String section; // Section within the category
  final List<String> colors;
  final List<String> sizes;
  final List<String> images;
  final int countInStock;
  final double rating;
  final int numReviews;
  final String material;
  final String style; // NEW: Product style (e.g., "Casual", "Formal")
  final List<String> occasion; // NEW: Occasions (e.g., ["Date Night", "Work"])
  final List<String> tags; // NEW: Product tags for search and categorization
  final double? discount;
  final List<String> specifications;
  final List<Review> reviews;
  final String? thumbnailUrl;
  final bool isNewArrival;
  final bool isBestseller;
  final bool isOnSale;
  final String? selectedColor; // For tracking selected color
  final String? selectedSize; // For tracking selected size
  final String status; // Product approval status
  final String? sellerId; // Seller who created the product
  final String? sellerPhone; // Seller phone number for direct contact
  final String? rejectionReason; // Reason for rejection if rejected
  final String? sku; // NEW: Product SKU
  final String? metaDescription; // NEW: SEO meta description
  final List<String> keywords; // NEW: SEO keywords
  final String? slug; // NEW: URL slug
  final DateTime? createdAt; // NEW: Creation timestamp
  final DateTime? updatedAt; // NEW: Last update timestamp
  final List<String> careInstructions;
  final List<String> features;
  // Add missing field for originalPrice
  final double originalPrice;
  final List<Map<String, dynamic>>
  variants; // Product variants with color, size, images

  // Removed seller/trust related fields (kept model lean and server-aligned)
  // Reintroduce optional seller/trust fields for UI compatibility
  final bool hasWarranty;
  final bool isFreeShipping;
  final bool isFastDelivery;
  final String? sellerName;
  final bool isVerifiedSeller;
  final double sellerRating;
  final int sellerReviewCount;

  /// Backwards-compatible `isNew` (maps to `isNewArrival`)
  bool get isNew => isNewArrival;

  /// Returns discount percentage if discount is available
  double get discountPercentage =>
      // server stores `discount` as a percentage (e.g. 20 means 20%)
      discount ?? 0.0;

  /// Returns the first image URL or empty string if no images
  String get imageUrl => images.isNotEmpty ? images.first : '';

  /// Returns number of reviews
  int get reviewCount => numReviews;

  /// Returns available stock
  int get stock => countInStock;

  /// Returns the discounted price if a discount is available
  double get finalPrice =>
      discount != null && discount! > 0
          ? price - (price * (discount! / 100))
          : price;

  /// Returns true if the product is in stock
  bool get isInStock => countInStock > 0;

  /// Backward compatibility getter for color (renamed to colors)
  List<String> get color => colors;

  /// Extract unique color labels from variants (preferred over colors array)
  List<String> get variantColors {
    if (variants.isEmpty) return colors;
    return variants
        .map((v) {
          // Try attributeLabels first (new format)
          if (v['attributeLabels'] != null && v['attributeLabels'] is Map) {
            return v['attributeLabels']['color'] as String?;
          }
          // Fallback to legacy format
          return v['colorLabel'] as String?;
        })
        .whereType<String>()
        .toSet()
        .toList();
  }

  /// Extract unique size labels from variants
  List<String> get variantSizes {
    if (variants.isEmpty) return sizes;
    return variants
        .map((v) {
          // Try attributeLabels first (new format)
          if (v['attributeLabels'] != null && v['attributeLabels'] is Map) {
            return v['attributeLabels']['size'] as String?;
          }
          // Fallback to legacy format
          return v['sizeLabel'] as String?;
        })
        .whereType<String>()
        .toSet()
        .toList();
  }

  /// Convert variants to ProductVariant objects if needed
  List<ProductVariant>? get productVariants {
    if (variants.isEmpty) return null;
    try {
      return variants.map((v) {
        // Extract attributes and attributeLabels from backend response
        Map<String, String> attributes = {};
        Map<String, String> attributeLabels = {};

        // Backend sends attributes and attributeLabels as objects
        if (v['attributes'] != null) {
          final attrsData = v['attributes'];
          if (attrsData is Map) {
            attrsData.forEach((key, value) {
              attributes[key.toString()] = value.toString();
            });
          }
        }

        if (v['attributeLabels'] != null) {
          final labelsData = v['attributeLabels'];
          if (labelsData is Map) {
            labelsData.forEach((key, value) {
              attributeLabels[key.toString()] = value.toString();
            });
          }
        }

        // Fallback to legacy format (colorId, sizeId, colorLabel, sizeLabel)
        if (attributes.isEmpty) {
          attributes = {
            'color': v['colorId'] ?? v['color'] ?? '',
            'size': v['sizeId'] ?? v['size'] ?? '',
          };
        }

        if (attributeLabels.isEmpty) {
          attributeLabels = {
            'color': v['colorLabel'] ?? v['color'] ?? '',
            'size': v['sizeLabel'] ?? v['size'] ?? '',
          };
        }

        return ProductVariant(
          id: v['id'] ?? v['_id'] ?? '',
          productId: id,
          sku: v['sku'] ?? '',
          attributes: attributes,
          attributeLabels: attributeLabels,
          images:
              (v['images'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          stock: v['stock'] ?? 0,
          priceAdjustment: v['priceAdjustment']?.toDouble(),
          isActive: v['isActive'] ?? true,
          createdAt:
              DateTime.tryParse(v['createdAt']?.toString() ?? '') ??
              DateTime.now(),
          updatedAt:
              DateTime.tryParse(v['updatedAt']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();
    } catch (e) {
      log('Error converting variants: $e');
      return null;
    }
  }

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.brand,
    this.section = '',
    required this.colors,
    this.sizes = const [],
    required this.images,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.material,
    this.style = '',
    this.tags = const [],
    this.discount,
    required this.specifications,
    required this.reviews,
    this.thumbnailUrl,
    this.selectedColor,
    this.selectedSize,
    required this.status,
    this.sellerId,
    this.sellerPhone,
    this.rejectionReason,
    this.sku,
    this.metaDescription,
    this.keywords = const [],
    this.slug,
    this.createdAt,
    this.updatedAt,
    this.careInstructions = const [],
    this.features = const [],
    this.occasion = const [],
    this.originalPrice = 0.0,
    this.variants = const [],
    this.isNewArrival = false,
    this.isBestseller = false,
    this.isOnSale = false,
    // seller/trust-related fields (optional)
    this.hasWarranty = false,
    this.isFreeShipping = false,
    this.isFastDelivery = false,
    this.sellerName,
    this.isVerifiedSeller = false,
    this.sellerRating = 0.0,
    this.sellerReviewCount = 0,
  });

  /// Creates a Product instance from a JSON map
  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      final rawVariants =
        (json['variants'] as List<dynamic>?)
          ?.map((v) => Map<String, dynamic>.from(v as Map))
          .toList() ??
        [];
      final parsedImages = _resolveProductImages(json, rawVariants);
      final parsedThumbnail = _resolveThumbnail(json, parsedImages);

      final sellerJson = json['seller'];
        final sellerIdFromField =
          sellerJson is String || sellerJson is num
            ? sellerJson.toString()
            : null;
      final sellerMap = sellerJson is Map<String, dynamic>
        ? sellerJson
        : (sellerJson is Map ? Map<String, dynamic>.from(sellerJson) : null);
      final sellerProfile = sellerMap?['sellerProfile'];
      final sellerProfileMap = sellerProfile is Map<String, dynamic>
        ? sellerProfile
        : (sellerProfile is Map ? Map<String, dynamic>.from(sellerProfile) : null);
      final businessAddress = sellerProfileMap?['businessAddress'];
      final businessAddressMap = businessAddress is Map<String, dynamic>
        ? businessAddress
        : (businessAddress is Map
          ? Map<String, dynamic>.from(businessAddress)
          : null);

      return Product(
        id: json['_id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: _toDouble(json['price']),
        category: json['category']?.toString() ?? '',
        brand: json['brand']?.toString() ?? '',
        section: json['section']?.toString() ?? '',
        colors: _toStringList(json['color'] ?? json['colors']),
        sizes: _toStringList(json['size'] ?? json['sizes']),
        images: parsedImages,
        countInStock: _toInt(json['countInStock']),
        rating: _toDouble(json['rating']),
        numReviews: _toInt(json['numReviews']),
        material: json['material']?.toString() ?? '',
        style: json['style']?.toString() ?? '',
        tags: _toStringList(json['tags']),
        discount: json['discount'] != null ? _toDouble(json['discount']) : null,
        specifications: _toStringList(json['specifications']),
        reviews:
            (json['reviews'] as List<dynamic>?)
                ?.map((reviewJson) => Review.fromJson(reviewJson))
                .toList() ??
            [],
        thumbnailUrl: parsedThumbnail,
        // map server `isNewArrival` directly
        occasion: _toStringList(json['occasion']),
        originalPrice: _toDouble(json['originalPrice']),
        isNewArrival: json['isNewArrival'] ?? false,
        isBestseller: json['isBestseller'] ?? false,
        isOnSale: json['isOnSale'] ?? false,
        selectedColor: json['selectedColor']?.toString(),
        selectedSize: json['selectedSize']?.toString(),
        status: json['status']?.toString() ?? 'active',
        sellerId:
          json['sellerId']?.toString() ??
          sellerIdFromField ??
          sellerMap?['_id']?.toString() ??
          sellerMap?['id']?.toString(),
        sellerPhone:
          json['sellerPhone']?.toString() ??
          businessAddressMap?['phone']?.toString(),
        rejectionReason: json['rejectionReason']?.toString(),
        sku: json['sku']?.toString(),
        metaDescription: json['metaDescription']?.toString(),
        keywords: _toStringList(json['keywords']),
        slug: json['slug']?.toString(),
        createdAt:
            json['createdAt'] != null
                ? DateTime.tryParse(json['createdAt'].toString())
                : null,
        updatedAt:
            json['updatedAt'] != null
                ? DateTime.tryParse(json['updatedAt'].toString())
                : null,
        variants: rawVariants,
        sellerName:
          json['sellerName']?.toString() ??
          sellerMap?['name']?.toString() ??
          sellerMap?['shopName']?.toString(),
      );
    } catch (e) {
      log('Error parsing Product from JSON: $e');
      log('Problematic JSON: $json');
      rethrow;
    }
  }

  /// Converts the Product instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'originalPrice': originalPrice,
      'category': category,
      'brand': brand,
      'section': section,
      'colors': colors,
      'sizes': sizes,
      'images': images,
      'countInStock': countInStock,
      'rating': rating,
      'numReviews': numReviews,
      'material': material,
      'style': style,
      'occasion': occasion,
      'tags': tags,
      'discount': discount,
      'specifications': specifications,
      'reviews': reviews.map((review) => review.toJson()).toList(),
      'thumbnailUrl': thumbnailUrl,
      'isNewArrival': isNewArrival,
      'isBestseller': isBestseller,
      'isOnSale': isOnSale,
      'selectedColor': selectedColor,
      'selectedSize': selectedSize,
      'status': status,
      'sellerId': sellerId,
      'sellerPhone': sellerPhone,
      'rejectionReason': rejectionReason,
      'sku': sku,
      'metaDescription': metaDescription,
      'keywords': keywords,
      'slug': slug,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'variants': variants,
    };
  }

  /// Creates a copy of this Product with the given fields replaced with new values
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? category,
    String? brand,
    String? section,
    List<String>? colors,
    List<String>? sizes,
    List<String>? images,
    int? countInStock,
    double? rating,
    int? numReviews,
    String? material,
    String? style,
    List<String>? tags,
    double? discount,
    List<String>? specifications,
    List<Review>? reviews,
    String? thumbnailUrl,
    bool? isNew,
    String? selectedColor,
    String? selectedSize,
    String? status,
    String? sellerId,
    String? sellerPhone,
    String? rejectionReason,
    String? sku,
    String? metaDescription,
    List<String>? keywords,
    String? slug,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      section: section ?? this.section,
      colors: colors ?? this.colors,
      sizes: sizes ?? this.sizes,
      images: images ?? this.images,
      countInStock: countInStock ?? this.countInStock,
      rating: rating ?? this.rating,
      numReviews: numReviews ?? this.numReviews,
      material: material ?? this.material,
      style: style ?? this.style,
      tags: tags ?? this.tags,
      discount: discount ?? this.discount,
      specifications: specifications ?? this.specifications,
      reviews: reviews ?? this.reviews,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      // preserve isNewArrival via isNew param for backward compat
      isNewArrival: isNew ?? isNewArrival,
      selectedColor: selectedColor ?? this.selectedColor,
      selectedSize: selectedSize ?? this.selectedSize,
      status: status ?? this.status,
      sellerId: sellerId ?? this.sellerId,
      sellerPhone: sellerPhone ?? this.sellerPhone,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      sku: sku ?? this.sku,
      metaDescription: metaDescription ?? this.metaDescription,
      keywords: keywords ?? this.keywords,
      slug: slug ?? this.slug,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper methods to safely convert values
  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static List<String> _toStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((item) => item?.toString() ?? '').toList();
    }
    if (value is String) return [value];
    return [];
  }

  static String? _normalizeNullableImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return _normalizeImageUrl(url);
  }

  static String _normalizeImageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return trimmed;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    // Handle malformed URLs missing scheme, e.g. "zemen.s3.us-west-1.idrivee2.com/products/x.jpg"
    if (trimmed.contains('.') && trimmed.contains('/')) {
      return 'https://$trimmed';
    }

    final serverBase = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final imageBase = ApiConfig.imageBaseUrl.replaceAll(RegExp(r'/+$'), '');

    // Support legacy local uploads (e.g., uploads/file.jpg or /uploads/file.jpg)
    if (trimmed.startsWith('/uploads/') || trimmed.startsWith('uploads/')) {
      final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      return '$serverBase$normalizedPath';
    }

    // Support raw object keys from object storage (e.g., products/uuid.jpg)
    if (!trimmed.startsWith('/')) {
      if (imageBase.isNotEmpty) {
        return '$imageBase/$trimmed';
      }
      return '$serverBase/$trimmed';
    }

    return '$serverBase$trimmed';
  }

  static List<String> _resolveProductImages(
    Map<String, dynamic> json,
    List<Map<String, dynamic>> variants,
  ) {
    final directImages = _toStringList(json['images']).map(_normalizeImageUrl).toList();
    if (directImages.isNotEmpty) return directImages;

    final singleImage = json['image']?.toString();
    if (singleImage != null && singleImage.trim().isNotEmpty) {
      return [_normalizeImageUrl(singleImage)];
    }

    final thumb = json['thumbnailUrl']?.toString();
    if (thumb != null && thumb.trim().isNotEmpty) {
      return [_normalizeImageUrl(thumb)];
    }

    for (final variant in variants) {
      final variantImages =
          _toStringList(variant['images']).map(_normalizeImageUrl).toList();
      if (variantImages.isNotEmpty) {
        return [variantImages.first];
      }
    }

    return const [];
  }

  static String? _resolveThumbnail(
    Map<String, dynamic> json,
    List<String> parsedImages,
  ) {
    final thumb = _normalizeNullableImageUrl(json['thumbnailUrl']?.toString());
    if (thumb != null && thumb.isNotEmpty) return thumb;
    if (parsedImages.isNotEmpty) return parsedImages.first;
    return null;
  }
}

/// A model class representing a product review.
class Review {
  final String id;
  final String userName;
  final String comment;
  final int rating;
  final DateTime? createdAt;

  Review({
    this.id = '',
    required this.userName,
    required this.comment,
    required this.rating,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'Anonymous',
      comment: json['comment']?.toString() ?? '',
      rating: json['rating'] != null ? Product._toInt(json['rating']) : 0,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userName': userName,
      'comment': comment,
      'rating': rating,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
