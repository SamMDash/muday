import 'dart:developer';
import 'dart:convert';
import 'package:zemen/shared/utils/image_url_resolver.dart';

/// A model class representing a product in the e-commerce application.
///
/// This class matches the server-side Product model and includes additional
/// client-side properties for UI functionality with hierarchical e-commerce categories.
class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String currency; // Currency code (e.g., 'USD', 'ETB', 'EUR')
  final String category; // Legacy subcategory field
  final String brand; // Legacy main-category field
  final String mainCategory;
  final String subcategory;
  final String? productBrand;
  @Deprecated('Legacy listing field; use productBrand for an actual product brand.')
  @Deprecated('Legacy listing field; use productBrand for an actual product brand.')
  final String manufacturer;
  final String pricingStrategy; // Pricing strategy: fixed/dynamic/negotiable
  final String section; // Section within the category
  final String material;
  final String style;
  final List<String> occasion;
  final List<String> specifications;
  final List<String> careInstructions;
  final List<String> features;
  final List<String> images;
  final List<String> motionMedia;
  final String? videoUrl;
  final String? gifUrl;
  /// -1 means the seller has not specified an exact quantity.
  final int countInStock;
  final String availabilityStatus;
  final double rating;
  final int numReviews;
  final List<String> tags; // NEW: Product tags for search and categorization
  final double? discount;
  final List<Review> reviews;
  final String? thumbnailUrl;
  final bool isNewArrival;
  final bool isBestseller;
  final bool isOnSale;
  final String status; // Product moderation status
  final String listingState; // Seller-controlled public visibility: active or paused
  final String? sellerId; // Seller who created the product
  final String? sellerPhone; // Seller phone number for direct contact
  final String? sellerWebsite;
  final String? sellerInstagram;
  final String? sellerFacebook;
  final String? sellerTelegram;
  final String? rejectionReason; // Reason for rejection if rejected
  final String? sku; // NEW: Product SKU
  final DateTime? createdAt; // NEW: Creation timestamp
  final DateTime? updatedAt; // NEW: Last update timestamp
  // Add missing field for originalPrice
  final double originalPrice;

  // Removed seller/trust related fields (kept model lean and server-aligned)
  // Reintroduce optional seller/trust fields for UI compatibility
  final String? sellerName;
  final String? sellerAvatarUrl;
  final bool isVerifiedSeller;

  /// Backwards-compatible `isNew` (maps to `isNewArrival`)
  bool get isNew => isNewArrival;

  int? get _ageInDays {
    if (createdAt == null) return null;
    return DateTime.now().difference(createdAt!).inDays;
  }

  /// Score used to decide whether a product should be labeled as HOT.
  ///
  /// The app does not track direct sales velocity, so this combines the
  /// strongest signals available in the current schema: ratings, review
  /// volume, bestseller status, recency, promotions, and stock pressure.
  double get hotScore {
    if (status.toLowerCase() != 'approved') return 0.0;
    if (!isInStock) return 0.0;

    double score = 0.0;

    // Strong social proof matters most.
    score += (rating.clamp(0.0, 5.0) / 5.0) * 35.0;

    if (numReviews > 0) {
      final reviewMomentum = numReviews >= 50 ? 1.0 : (numReviews / 50.0);
      score += reviewMomentum * 20.0;
    }

    if (isBestseller) {
      score += 20.0;
    }

    final ageDays = _ageInDays;
    if (ageDays != null) {
      if (ageDays <= 7) {
        score += 15.0;
      } else if (ageDays <= 30) {
        score += 10.0;
      } else if (ageDays <= 90) {
        score += 5.0;
      }
    }

    if (isNewArrival) {
      score += 8.0;
    }

    if (isOnSale || (discount ?? 0) > 0) {
      score += 6.0;
    }

    if (countInStock > 0 && countInStock <= 5) {
      score += 6.0;
    }

    return score.clamp(0.0, 100.0);
  }

  /// Returns whether the product should show a HOT badge.
  bool get isHot => hotScore >= 55.0;

  /// Human-readable reasons that explain why the product is hot.
  List<String> get hotSignals {
    final signals = <String>[];
    final ageDays = _ageInDays;

    if (isBestseller) signals.add('bestseller');
    if (rating >= 4.5 && numReviews >= 5) signals.add('highly rated');
    if (numReviews >= 20) signals.add('popular');
    if (ageDays != null && ageDays <= 30) signals.add('recent launch');
    if (isOnSale || (discount ?? 0) > 0) signals.add('on sale');
    if (countInStock > 0 && countInStock <= 5) signals.add('limited stock');

    return signals;
  }

  /// E-commerce Trending Momentum Score.
  ///
  /// Combines Bayesian weighted ratings, review velocity, bestseller demand,
  /// promotional discount impact, stock urgency, and time-decay freshness.
  double get trendingScore {
    if (status.isNotEmpty && status.toLowerCase() != 'approved') return 0.0;
    if (!isInStock) return 0.0;

    // 1. Bayesian weighted rating
    const double priorRating = 4.0;
    const double priorCount = 5.0;
    final double safeRating = rating.clamp(0.0, 5.0);
    final double weightedRating =
        ((numReviews * safeRating) + (priorCount * priorRating)) /
        (numReviews + priorCount);
    double baseScore = (weightedRating / 5.0) * 35.0;

    // 2. Sales velocity & demand
    if (isBestseller) {
      baseScore += 25.0;
    }
    if (numReviews > 0) {
      final double reviewVolume = numReviews >= 40 ? 1.0 : (numReviews / 40.0);
      baseScore += reviewVolume * 15.0;
    }

    // 3. Promotional lift & scarcity urgency
    if (isOnSale || (discount != null && discount! > 0)) {
      final double discPct = discountPercentage.clamp(0.0, 50.0);
      baseScore += (discPct / 50.0) * 12.0;
    }
    if (countInStock > 0 && countInStock <= 8) {
      baseScore += 8.0;
    }

    // 4. Time decay freshness multiplier
    double recencyMultiplier = 1.0;
    final int? age = _ageInDays;
    if (age != null) {
      if (age <= 7) {
        recencyMultiplier = 1.40;
      } else if (age <= 14) {
        recencyMultiplier = 1.30;
      } else if (age <= 30) {
        recencyMultiplier = 1.20;
      } else if (age <= 60) {
        recencyMultiplier = 1.10;
      } else if (age <= 90) {
        recencyMultiplier = 1.05;
      }
    } else if (isNewArrival) {
      recencyMultiplier = 1.30;
    }

    // 5. Merchant trust factor
    final double trustMultiplier = isVerifiedSeller ? 1.10 : 1.00;

    return baseScore * recencyMultiplier * trustMultiplier;
  }

  /// Returns discount percentage if discount is available
  double get discountPercentage =>
      // server stores `discount` as a percentage (e.g. 20 means 20%)
      discount ?? 0.0;

  /// Returns the first image URL or empty string if no images
  String get imageUrl => images.isNotEmpty ? images.first : '';

  /// Returns the first available video URL 
  String get primaryVideoUrl {
    final candidates = [
      videoUrl,
      ...motionMedia.where((media) => _looksLikeVideo(media)),
    ];
    for (final candidate in candidates) {
      final normalized = candidate?.trim();
      if (normalized != null && normalized.isNotEmpty) {
        return normalizeImageUrlForDisplay(normalized);
      }
    }
    return '';
  }

  /// Returns the first available motion media URL (video, gif, animation), falling back to the primary image.
  String get primaryMotionMediaUrl {
    final candidates = [
      primaryVideoUrl,
      gifUrl,
      ...motionMedia,
      imageUrl,
    ];
    for (final candidate in candidates) {
      final normalized = candidate?.trim();
      if (normalized != null && normalized.isNotEmpty) {
        return normalizeImageUrlForDisplay(normalized);
      }
    }
    return '';
  }

  bool get hasVideo => primaryVideoUrl.isNotEmpty;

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
  bool get isInStock =>
      (availabilityStatus == 'available' && countInStock != 0) ||
      (availabilityStatus == 'limited' && countInStock > 0);

  String get availabilityLabel {
    if (availabilityStatus == 'sold') return 'Sold';
    if (availabilityStatus == 'out_of_stock' ||
        (availabilityStatus == 'available' && countInStock == 0)) {
      return 'Out of stock';
    }
    if (availabilityStatus == 'limited') {
      return countInStock > 0 ? 'Limited quantity · $countInStock available' : 'Limited quantity';
    }
    return 'Available';
  }

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.currency = 'ETB', // Default to ETB (Ethiopian Birr)
    required this.category,
    required this.brand,
    String? mainCategory,
    String? subcategory,
    this.productBrand,
    this.manufacturer = '',
    this.pricingStrategy = 'fixed',
    this.section = '',
    this.material = '',
    this.style = '',
    this.occasion = const [],
    this.specifications = const [],
    this.careInstructions = const [],
    this.features = const [],
    required this.images,
    this.motionMedia = const [],
    this.videoUrl,
    this.gifUrl,
    required this.countInStock,
    this.availabilityStatus = 'available',
    required this.rating,
    required this.numReviews,
    this.tags = const [],
    this.discount,
    required this.reviews,
    this.thumbnailUrl,
    required this.status,
    this.listingState = 'active',
    this.sellerId,
    this.sellerPhone,
    this.sellerWebsite,
    this.sellerInstagram,
    this.sellerFacebook,
    this.sellerTelegram,
    this.rejectionReason,
    this.sku,
    this.createdAt,
    this.updatedAt,
    this.originalPrice = 0.0,
    this.isNewArrival = false,
    this.isBestseller = false,
    this.isOnSale = false,
    this.sellerName,
    this.sellerAvatarUrl,
    this.isVerifiedSeller = false,
  }) : mainCategory = mainCategory ?? brand,
       subcategory = subcategory ?? category;

  /// Creates a Product instance from a JSON map
  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      final parsedImages = _resolveProductImages(json);
      final parsedThumbnail = _resolveThumbnail(json, parsedImages);
      final parsedVideoUrl = _resolveVideoUrl(json);
      final parsedGifUrl = _resolveGifUrl(json);
      final parsedMotionMedia = _resolveMotionMedia(json);

      final sellerJson = json['seller'];
      final sellerIdFromField =
          sellerJson is String || sellerJson is num
              ? sellerJson.toString()
              : null;
      final sellerMap =
          sellerJson is Map<String, dynamic>
              ? sellerJson
              : (sellerJson is Map
                  ? Map<String, dynamic>.from(sellerJson)
                  : null);
      final sellerProfile = json['sellerProfile'] ?? sellerMap?['sellerProfile'];
      final sellerProfileMap =
          sellerProfile is Map<String, dynamic>
              ? sellerProfile
              : (sellerProfile is Map
                  ? Map<String, dynamic>.from(sellerProfile)
                  : null);
      final businessAddress = sellerProfileMap?['businessAddress'];
      final businessAddressMap =
          businessAddress is Map<String, dynamic>
              ? businessAddress
              : (businessAddress is Map
                  ? Map<String, dynamic>.from(businessAddress)
                  : null);
      final socialMedia = sellerProfileMap?['socialMedia'];
      final socialMediaMap =
          socialMedia is Map<String, dynamic>
              ? socialMedia
              : (socialMedia is Map
                  ? Map<String, dynamic>.from(socialMedia)
                  : null);

      final rawStock = json['countInStock'] ?? json['count_in_stock'];
      final rawAvailability =
          json['availabilityStatus'] ?? json['availability_status'];
      final parsedAvailability = rawAvailability?.toString() ??
          (rawStock == null || _toInt(rawStock) > 0 ? 'available' : 'out_of_stock');

      // Robust ID parsing
      String id = '';
      final rawId = json['_id'] ?? json['id'] ?? json['sId'];
      if (rawId != null) {
        if (rawId is String) {
          id = rawId;
        } else if (rawId is Map && rawId.containsKey('\$oid')) {
          id = rawId['\$oid'].toString();
        } else {
          id = rawId.toString();
        }
      }

      return Product(
        id: id,
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: _toDouble(json['price']),
        currency:
            json['currency']?.toString() ??
            'ETB', // Default to ETB if not provided
        category: (json['subcategory'] ?? json['category'])?.toString() ?? '',
        brand: (json['main_category'] ?? json['brand'])?.toString() ?? '',
        mainCategory: (json['main_category'] ?? json['brand'])?.toString() ?? '',
        subcategory: (json['subcategory'] ?? json['category'])?.toString() ?? '',
        productBrand: json['product_brand']?.toString(),
        manufacturer: json['manufacturer']?.toString() ?? '',
        pricingStrategy: (json['pricingStrategy'] ?? json['pricing_strategy'])?.toString() ?? 'fixed',
        section: json['section']?.toString() ?? '',
        material: json['material']?.toString() ?? '',
        style: json['style']?.toString() ?? '',
        occasion: _toStringList(json['occasion']),
        specifications: _toStringList(json['specifications']),
        careInstructions: _toStringList(json['careInstructions'] ?? json['care_instructions']),
        features: _toStringList(json['features']),
        images: parsedImages,
        motionMedia: parsedMotionMedia,
        videoUrl: parsedVideoUrl,
        gifUrl: parsedGifUrl,
        countInStock:
            rawStock == null &&
                    (parsedAvailability == 'available' ||
                        parsedAvailability == 'limited')
                ? -1
                : _toInt(rawStock),
        availabilityStatus: parsedAvailability,
        rating: _toDouble(json['rating']),
        numReviews: _toInt(json['numReviews'] ?? json['num_reviews']),
        tags: _toStringList(json['tags']),
        discount: json['discount'] != null ? _toDouble(json['discount']) : null,
        reviews:
            (json['reviews'] as List<dynamic>?)
                ?.map((reviewJson) => Review.fromJson(reviewJson))
                .toList() ??
            [],
        thumbnailUrl: parsedThumbnail,
        // map server `isNewArrival` directly
        originalPrice: _toDouble(json['originalPrice'] ?? json['original_price']),
        isNewArrival: json['isNewArrival'] ?? json['is_new_arrival'] ?? false,
        isBestseller: json['isBestseller'] ?? json['is_bestseller'] ?? false,
        isOnSale: json['isOnSale'] ?? json['is_on_sale'] ?? false,
        status: json['status']?.toString() ?? 'pending',
        listingState: (json['listingState'] ?? json['listing_state'])?.toString() ?? 'active',
        sellerId:
            json['sellerId']?.toString() ??
            json['seller_id']?.toString() ??
            sellerIdFromField ??
            sellerMap?['_id']?.toString() ??
            sellerMap?['id']?.toString(),
        sellerPhone:
            json['sellerPhone']?.toString() ??
            json['seller_phone']?.toString() ??
            businessAddressMap?['phone']?.toString() ??
            sellerMap?['phoneNumber']?.toString() ??
            sellerMap?['phone_number']?.toString() ??
            json['phoneNumber']?.toString() ??
            json['phone_number']?.toString(),
        sellerWebsite:
          json['sellerWebsite']?.toString() ??
          json['seller_website']?.toString() ??
          sellerProfileMap?['website']?.toString(),
        sellerInstagram:
          json['sellerInstagram']?.toString() ??
          json['seller_instagram']?.toString() ??
          socialMediaMap?['instagram']?.toString(),
        sellerFacebook:
          json['sellerFacebook']?.toString() ??
          json['seller_facebook']?.toString() ??
          socialMediaMap?['facebook']?.toString(),
        sellerTelegram:
          json['sellerTelegram']?.toString() ??
          json['seller_telegram']?.toString() ??
          socialMediaMap?['telegram']?.toString(),
        rejectionReason: (json['rejectionReason'] ?? json['rejection_reason'])?.toString(),
        sku: json['sku']?.toString(),
        createdAt:
            (json['createdAt'] ?? json['created_at']) != null
                ? DateTime.tryParse((json['createdAt'] ?? json['created_at']).toString())
                : null,
        updatedAt:
            (json['updatedAt'] ?? json['updated_at']) != null
                ? DateTime.tryParse((json['updatedAt'] ?? json['updated_at']).toString())
                : null,
        sellerName:
            json['sellerName']?.toString() ??
            json['seller_name']?.toString() ??
            sellerMap?['display_name']?.toString() ??
            sellerMap?['displayName']?.toString() ??
            sellerMap?['name']?.toString() ??
            sellerProfileMap?['shop_name']?.toString() ??
            sellerProfileMap?['business_name']?.toString() ??
            sellerProfileMap?['shopName']?.toString(),
        sellerAvatarUrl:
            json['sellerAvatarUrl']?.toString() ??
            sellerMap?['photo_url']?.toString() ??
            sellerMap?['photoUrl']?.toString() ??
            sellerMap?['avatar_url']?.toString() ??
            sellerMap?['avatarUrl']?.toString() ??
            sellerProfileMap?['logo_url']?.toString() ??
            sellerProfileMap?['logoUrl']?.toString(),
        isVerifiedSeller: sellerProfileMap?['is_verified'] == true ||
            sellerProfileMap?['isVerified'] == true,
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
      'currency': currency,
      'originalPrice': originalPrice,
      'category': category,
      'brand': brand,
      'mainCategory': mainCategory,
      'subcategory': subcategory,
      'productBrand': productBrand,
      'pricingStrategy': pricingStrategy,
      'section': section,
      'material': material,
      'style': style,
      'occasion': occasion,
      'specifications': specifications,
      'careInstructions': careInstructions,
      'features': features,
      'images': images,
      'motionMedia': motionMedia,
      'videoUrl': videoUrl,
      'gifUrl': gifUrl,
      'countInStock': countInStock < 0 ? null : countInStock,
      'availabilityStatus': availabilityStatus,
      'rating': rating,
      'numReviews': numReviews,
      'tags': tags,
      'discount': discount,
      'reviews': reviews.map((review) => review.toJson()).toList(),
      'thumbnailUrl': thumbnailUrl,
      'isNewArrival': isNewArrival,
      'isBestseller': isBestseller,
      'isOnSale': isOnSale,
      'status': status,
      'listing_state': listingState,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'sellerAvatarUrl': sellerAvatarUrl,
      'sellerPhone': sellerPhone,
      'sellerWebsite': sellerWebsite,
      'sellerInstagram': sellerInstagram,
      'sellerFacebook': sellerFacebook,
      'sellerTelegram': sellerTelegram,
      'rejectionReason': rejectionReason,
      'sku': sku,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Creates a copy of this Product with the given fields replaced with new values
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? currency,
    String? category,
    String? brand,
    String? mainCategory,
    String? subcategory,
    String? productBrand,
    String? section,
    List<String>? images,
    int? countInStock,
    String? availabilityStatus,
    double? rating,
    int? numReviews,
    String? manufacturer,
    String? pricingStrategy,
    String? material,
    String? style,
    List<String>? occasion,
    List<String>? specifications,
    List<String>? careInstructions,
    List<String>? features,
    List<String>? motionMedia,
    String? videoUrl,
    String? gifUrl,
    List<String>? tags,
    double? discount,
    List<Review>? reviews,
    String? thumbnailUrl,
    bool? isNew,
    String? status,
    String? listingState,
    String? sellerId,
    String? sellerPhone,
    String? sellerAvatarUrl,
    String? sellerWebsite,
    String? sellerInstagram,
    String? sellerFacebook,
    String? sellerTelegram,
    String? rejectionReason,
    String? sku,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      mainCategory: mainCategory ?? this.mainCategory,
      subcategory: subcategory ?? this.subcategory,
      productBrand: productBrand ?? this.productBrand,
      section: section ?? this.section,
      images: images ?? this.images,
      countInStock: countInStock ?? this.countInStock,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      rating: rating ?? this.rating,
      numReviews: numReviews ?? this.numReviews,
      manufacturer: manufacturer ?? this.manufacturer,
      pricingStrategy: pricingStrategy ?? this.pricingStrategy,
      material: material ?? this.material,
      style: style ?? this.style,
      occasion: occasion ?? this.occasion,
      specifications: specifications ?? this.specifications,
      careInstructions: careInstructions ?? this.careInstructions,
      features: features ?? this.features,
      motionMedia: motionMedia ?? this.motionMedia,
      videoUrl: videoUrl ?? this.videoUrl,
      gifUrl: gifUrl ?? this.gifUrl,
      tags: tags ?? this.tags,
      discount: discount ?? this.discount,
      reviews: reviews ?? this.reviews,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isNewArrival: isNew ?? isNewArrival,
      status: status ?? this.status,
      listingState: listingState ?? this.listingState,
      sellerId: sellerId ?? this.sellerId,
      sellerPhone: sellerPhone ?? this.sellerPhone,
      sellerWebsite: sellerWebsite ?? this.sellerWebsite,
      sellerInstagram: sellerInstagram ?? this.sellerInstagram,
      sellerFacebook: sellerFacebook ?? this.sellerFacebook,
      sellerTelegram: sellerTelegram ?? this.sellerTelegram,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      sku: sku ?? this.sku,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      originalPrice: originalPrice,
      isBestseller: isBestseller,
      isOnSale: isOnSale,
      sellerName: sellerName,
      sellerAvatarUrl: sellerAvatarUrl ?? this.sellerAvatarUrl,
      isVerifiedSeller: isVerifiedSeller,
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

  static bool _looksLikeVideo(String value) {
    final normalized = value.toLowerCase();
    return normalized.endsWith('.mp4') ||
        normalized.endsWith('.mov') ||
        normalized.endsWith('.webm') ||
        normalized.contains('video') ||
        normalized.contains('mp4');
  }

  static String? _resolveVideoUrl(Map<String, dynamic> json) {
    final rawVideo = json['videoUrl'] ??
        json['video_url'] ??
        json['video'] ??
        json['video_url'] ??
        json['mediaUrl'] ??
        json['media_url'];
    if (rawVideo is List && rawVideo.isNotEmpty) {
      final first = rawVideo.first?.toString() ?? '';
      if (first.isNotEmpty && _looksLikeVideo(first)) return normalizeImageUrlForDisplay(first);
    }
    if (rawVideo is String && rawVideo.isNotEmpty && _looksLikeVideo(rawVideo)) {
      return normalizeImageUrlForDisplay(rawVideo);
    }
    final rawVideoList = json['videoUrls'] ?? json['video_urls'];
    if (rawVideoList is List) {
      for (final item in rawVideoList) {
        final value = item?.toString() ?? '';
        if (value.isNotEmpty && _looksLikeVideo(value)) {
          return normalizeImageUrlForDisplay(value);
        }
      }
    }
    return null;
  }

  static String? _resolveGifUrl(Map<String, dynamic> json) {
    final rawGif = json['gifUrl'] ?? json['gif_url'] ?? json['gif'];
    if (rawGif is List && rawGif.isNotEmpty) {
      final value = rawGif.first?.toString() ?? '';
      if (value.isNotEmpty) return normalizeImageUrlForDisplay(value);
    }
    if (rawGif is String && rawGif.isNotEmpty) {
      return normalizeImageUrlForDisplay(rawGif);
    }
    return null;
  }

  static List<String> _resolveMotionMedia(Map<String, dynamic> json) {
    final rawMotionMedia = json['motionMedia'] ??
        json['motion_media'] ??
        json['motionMediaUrls'] ??
        json['motion_media_urls'] ??
        json['media'];
    if (rawMotionMedia is List) {
      return rawMotionMedia
          .map((item) => item?.toString() ?? '')
          .where((value) => value.isNotEmpty)
          .map(normalizeImageUrlForDisplay)
          .toList();
    }
    return [];
  }

  /// Helper to resolve product images with full URLs
  static List<String> _resolveProductImages(Map<String, dynamic> json) {
    final rawImages = json['images'];
    
    // Handle when images is already a List
    if (rawImages is List) {
      return rawImages
          .map((img) => normalizeImageUrlForDisplay(img.toString()))
          .toList();
    }
    
    // Handle when images is a JSON-encoded string (e.g., '["url1","url2"]')
    if (rawImages is String && rawImages.isNotEmpty) {
      try {
        // Try to parse as JSON array
        final decoded = jsonDecode(rawImages);
        if (decoded is List) {
          return decoded
              .map((img) => normalizeImageUrlForDisplay(img.toString()))
              .toList();
        }
      } catch (e) {
        // If JSON parsing fails, treat as single image URL
        return [normalizeImageUrlForDisplay(rawImages)];
      }
    }
    
    return [];
  }

  /// Helper to resolve thumbnail URL
  static String? _resolveThumbnail(Map<String, dynamic> json, List<String> images) {
    final rawThumb = json['thumbnailUrl'] ?? json['thumbnail_url'];
    if (rawThumb != null && rawThumb.toString().isNotEmpty) {
      return normalizeImageUrlForDisplay(rawThumb.toString());
    }
    return images.isNotEmpty ? images.first : null;
  }

  static String? normalizeNullableImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return normalizeImageUrlForDisplay(url);
  }

  /// Returns a list of all seller-related social/contact links that are present
  List<String> get sellerLinks {
    final links = <String>[];
    if (sellerPhone != null && sellerPhone!.isNotEmpty) links.add(sellerPhone!);
    if (sellerWebsite != null && sellerWebsite!.isNotEmpty) links.add(sellerWebsite!);
    if (sellerInstagram != null && sellerInstagram!.isNotEmpty) links.add(sellerInstagram!);
    return links;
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
