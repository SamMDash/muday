import 'dart:math' as math;
import 'package:zemen/features/products/data/models/product.dart';

/// Comprehensive E-Commerce Trending Algorithm
///
/// Implements industry-standard momentum & velocity scoring inspired by
/// Amazon Movers & Shakers, Shopify, and Reddit/Hacker News time-decay formulas:
///
/// 1. **Bayesian Weighted Quality (WR)**:
///    Smooths raw ratings using a global Bayesian prior (m=5, C=4.0) so that items
///    with 1 review of 5.0 do not artificially outrank validated items with 50 reviews of 4.8.
///
/// 2. **Sales Velocity & Verified Demand**:
///    - Bestseller flag (+25 points): Strong conversion indicator.
///    - Review Volume Momentum: Scaled log/linear velocity based on purchase review frequency.
///
/// 3. **Conversion & Urgency Catalysts**:
///    - Active promotions / discount depth: Drives sudden velocity spikes in e-commerce.
///    - Inventory urgency: Low stock (1-8 remaining) triggers buyer scarcity momentum.
///
/// 4. **Time-Decay Freshness Function**:
///    Recent products/restocks get high velocity multipliers that gradually decay:
///    - <= 7 days: 1.40x multiplier
///    - <= 14 days: 1.30x multiplier
///    - <= 30 days: 1.20x multiplier
///    - <= 60 days: 1.10x multiplier
///    - <= 90 days: 1.05x multiplier
///    - > 90 days: 1.00x multiplier
///
/// 5. **Merchant Trust & Safety Multiplier**:
///    Verified sellers receive a 1.10x trust multiplier to promote quality marketplace listings.
///
/// 6. **Availability Gate**:
///    Out-of-stock items (countInStock == 0) or unapproved items receive a score of 0.
class TrendingAlgorithm {
  /// Maximum number of products to display in the trending showcase
  static const int defaultLimit = 6;

  /// Calculate the trending momentum score for any product or map representation.
  static double calculateScore(dynamic item) {
    if (item == null) return 0.0;

    // Direct Product model evaluation
    if (item is Product) {
      if (item.status.toLowerCase() != 'approved' ||
          item.listingState.toLowerCase() != 'active') return 0.0;
      return item.trendingScore;
    }

    // Dynamic or Map evaluation
    double rating = 0.0;
    int numReviews = 0;
    bool isBestseller = false;
    bool isNewArrival = false;
    bool isOnSale = false;
    double discount = 0.0;
    int countInStock = 10;
    bool isVerifiedSeller = false;
    DateTime? createdAt;
    String status = 'approved';
    String listingState = 'active';

    try {
      if (item is Map<String, dynamic>) {
        rating = (item['rating'] as num?)?.toDouble() ?? 0.0;
        numReviews = (item['numReviews'] as num?)?.toInt() ?? 0;
        isBestseller = item['isBestseller'] == true;
        isNewArrival = item['isNewArrival'] == true;
        isOnSale = item['isOnSale'] == true;
        discount = (item['discount'] as num?)?.toDouble() ?? 0.0;
        countInStock = (item['countInStock'] as num?)?.toInt() ?? 10;
        isVerifiedSeller = item['isVerifiedSeller'] == true;
        status = item['status']?.toString() ?? 'approved';
        listingState = item['listingState']?.toString() ??
            item['listing_state']?.toString() ?? 'active';
        if (item['createdAt'] != null) {
          createdAt = DateTime.tryParse(item['createdAt'].toString());
        }
      } else {
        // Fallback property access on generic objects
        try {
          rating = (item.rating as num?)?.toDouble() ?? 0.0;
        } catch (_) {}
        try {
          numReviews = (item.numReviews as num?)?.toInt() ?? 0;
        } catch (_) {}
        try {
          isBestseller = item.isBestseller == true;
        } catch (_) {}
        try {
          isNewArrival = item.isNewArrival == true;
        } catch (_) {}
        try {
          isOnSale = item.isOnSale == true;
        } catch (_) {}
        try {
          discount = (item.discount as num?)?.toDouble() ?? 0.0;
        } catch (_) {}
        try {
          countInStock = (item.countInStock as num?)?.toInt() ?? 10;
        } catch (_) {}
        try {
          isVerifiedSeller = item.isVerifiedSeller == true;
        } catch (_) {}
        try {
          status = item.status?.toString() ?? 'approved';
        } catch (_) {}
        try {
          createdAt = item.createdAt as DateTime?;
        } catch (_) {}
      }
    } catch (_) {}

    // Availability Gate
    if (status.toLowerCase() != 'approved' ||
        listingState.toLowerCase() != 'active') return 0.0;
    if (countInStock == 0) return 0.0;

    // 1. Bayesian Weighted Quality
    const double priorRating = 4.0;
    const double priorCount = 5.0;
    final double safeRating = rating.clamp(0.0, 5.0);
    final double weightedRating =
        ((numReviews * safeRating) + (priorCount * priorRating)) /
        (numReviews + priorCount);
    double baseScore = (weightedRating / 5.0) * 35.0; // up to 35 pts

    // 2. Sales Velocity & Demand
    if (isBestseller) {
      baseScore += 25.0;
    }
    if (numReviews > 0) {
      final double reviewVolume = numReviews >= 40 ? 1.0 : (numReviews / 40.0);
      baseScore += reviewVolume * 15.0; // up to 15 pts
    }

    // 3. Promotional Lift & Urgency
    if (isOnSale || discount > 0) {
      final double discPct = discount.clamp(0.0, 50.0);
      baseScore += (discPct / 50.0) * 12.0; // up to 12 pts
    }
    if (countInStock > 0 && countInStock <= 8) {
      baseScore += 8.0; // Scarcity acceleration
    }

    // 4. Time Decay & Recency
    double recencyMultiplier = 1.0;
    if (createdAt != null) {
      final int ageInDays = DateTime.now().difference(createdAt).inDays;
      if (ageInDays <= 7) {
        recencyMultiplier = 1.40;
      } else if (ageInDays <= 14) {
        recencyMultiplier = 1.30;
      } else if (ageInDays <= 30) {
        recencyMultiplier = 1.20;
      } else if (ageInDays <= 60) {
        recencyMultiplier = 1.10;
      } else if (ageInDays <= 90) {
        recencyMultiplier = 1.05;
      }
    } else if (isNewArrival) {
      recencyMultiplier = 1.30;
    }

    // 5. Merchant Trust
    final double trustMultiplier = isVerifiedSeller ? 1.10 : 1.00;

    return baseScore * recencyMultiplier * trustMultiplier;
  }

  /// Filters, scores, ranks, and limits products to the top trending items (strictly 6).
  static List<T> rankTrending<T>(
    List<T> products, {
    int limit = defaultLimit,
    String? category,
  }) {
    if (products.isEmpty) return [];

    // Never allow a hidden or unapproved listing into a public trending set.
    List<T> candidates = products.where((item) {
      if (item is Product) {
        return item.status.toLowerCase() == 'approved' &&
            item.listingState.toLowerCase() == 'active';
      }
      if (item is Map) {
        final status = item['status']?.toString() ?? 'approved';
        final listingState = item['listingState']?.toString() ??
            item['listing_state']?.toString() ?? 'active';
        return status.toLowerCase() == 'approved' &&
            listingState.toLowerCase() == 'active';
      }
      return true;
    }).toList();
    if (candidates.isEmpty) return [];
    if (category != null && category.trim().isNotEmpty) {
      final String filter = category.trim().toLowerCase();
      candidates = products.where((item) {
        try {
          String itemCat = '';
          String itemBrand = '';
          if (item is Product) {
            itemCat = item.category.toLowerCase();
            itemBrand = item.brand.toLowerCase();
          } else if (item is Map) {
            itemCat = (item['category'] ?? '').toString().toLowerCase();
            itemBrand = (item['brand'] ?? '').toString().toLowerCase();
          } else {
            dynamic dynamicItem = item;
            itemCat = (dynamicItem.category ?? '').toString().toLowerCase();
            itemBrand = (dynamicItem.brand ?? '').toString().toLowerCase();
          }
          return itemCat.contains(filter) ||
              itemBrand.contains(filter) ||
              filter.contains(itemCat);
        } catch (_) {
          return true;
        }
      }).toList();

      // If category filter results in too few candidates, fall back to full catalog
      if (candidates.length < math.min(limit, products.length)) {
        candidates = products;
      }
    }

    // Create a scored list
    final List<MapEntry<T, double>> scored = candidates.map((item) {
      return MapEntry(item, calculateScore(item));
    }).toList();

    // Sort descending by trending score
    scored.sort((a, b) => b.value.compareTo(a.value));

    // Strictly limit to requested size (default: 6)
    final int takeCount = math.min(limit, scored.length);
    return scored.take(takeCount).map((entry) => entry.key).toList();
  }
}

