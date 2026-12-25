import 'package:zemen/features/products/data/models/product.dart';

/// Builds a small, varied home-hero collection from the authenticated catalogue.
///
/// The same catalogue is used for preview and paid members. Membership only
/// controls protected shopping actions elsewhere in the app.
class FeaturedProductCurator {
  FeaturedProductCurator._();

  static List<Product> select(
    List<Product> products, {
    DateTime? date,
    int limit = 5,
  }) {
    if (limit <= 0 || products.isEmpty) return const [];

    final day = date ?? DateTime.now();
    final dayKey = day.year * 10000 + day.month * 100 + day.day;
    final seenIds = <String>{};
    final selected = <Product>[];
    final usedCategories = <String>{};
    final usedBrands = <String>{};

    final eligible = products.where((product) {
      final status = product.status.trim().toLowerCase();
      return product.id.isNotEmpty &&
          product.countInStock > 0 &&
          (status.isEmpty || status == 'approved' || status == 'active');
    }).toList();

    // A stable day-specific tie-breaker changes the edit daily without causing
    // carousel jumps during rebuilds or depending on random runtime state.
    double score(Product product) {
      final rotation = _stableDailyTieBreak(product.id, dayKey);
      final rating = product.rating.clamp(0.0, 5.0);
      final reviewSignal = product.numReviews.clamp(0, 40) / 40.0;
      final freshness = product.isNewArrival ? 18.0 : 0.0;
      final demand = product.isBestseller ? 24.0 : 0.0;
      final promotion = (product.isOnSale || (product.discount ?? 0) > 0)
          ? 10.0 + ((product.discount ?? 0).clamp(0.0, 50.0) / 10.0)
          : 0.0;
      final socialProof = (rating / 5.0 * 25.0) + reviewSignal * 15.0;
      final ageDays = product.createdAt == null
          ? null
          : day.difference(product.createdAt!).inDays;
      final recency = ageDays != null && ageDays <= 30 ? 8.0 : 0.0;
      return freshness + demand + promotion + socialProof + recency + rotation;
    }

    Product? choose(bool Function(Product) predicate) {
      final candidates = eligible.where((p) =>
          !seenIds.contains(p.id) && predicate(p)).toList()
        ..sort((a, b) {
          final aDiversity = _diversityPenalty(a, usedCategories, usedBrands);
          final bDiversity = _diversityPenalty(b, usedCategories, usedBrands);
          final diversity = aDiversity.compareTo(bDiversity);
          if (diversity != 0) return diversity;
          return score(b).compareTo(score(a));
        });
      return candidates.isEmpty ? null : candidates.first;
    }

    void add(Product? product) {
      if (product == null || selected.length >= limit) return;
      if (!seenIds.add(product.id)) return;
      selected.add(product);
      final category = product.category.trim().toLowerCase();
      final brand = product.brand.trim().toLowerCase();
      if (category.isNotEmpty) usedCategories.add(category);
      if (brand.isNotEmpty) usedBrands.add(brand);
    }

    // Give the hero a balanced mix instead of allowing sale products to
    // monopolize every position.
    add(choose((p) => p.isNewArrival));
    add(choose((p) => p.isBestseller || (p.rating >= 4.3 && p.numReviews >= 5)));
    add(choose((p) => p.isOnSale || (p.discount ?? 0) > 0));
    add(choose((p) => p.rating >= 4.0 && p.numReviews >= 2));
    add(choose((_) => true));

    // Fill remaining spaces from the best eligible products, still applying
    // category/brand diversity and the deterministic daily tie-breaker.
    while (selected.length < limit) {
      final next = choose((_) => true);
      if (next == null) break;
      add(next);
    }

    return List<Product>.unmodifiable(selected);
  }

  static int _diversityPenalty(
    Product product,
    Set<String> categories,
    Set<String> brands,
  ) {
    final category = product.category.trim().toLowerCase();
    final brand = product.brand.trim().toLowerCase();
    return (category.isNotEmpty && categories.contains(category) ? 2 : 0) +
        (brand.isNotEmpty && brands.contains(brand) ? 1 : 0);
  }

  static double _stableDailyTieBreak(String id, int dayKey) {
    var hash = dayKey;
    for (final unit in id.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return (hash % 1000) / 100000.0;
  }
}
