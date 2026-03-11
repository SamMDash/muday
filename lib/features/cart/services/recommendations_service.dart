import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// Service for generating smart product recommendations
class RecommendationsService {
  final ApiService _apiService;

  RecommendationsService(this._apiService);

  /// Generate recommendations based on cart contents
  Future<List<Product>> getRecommendationsForCart(
    List<CartItem> cartItems,
  ) async {
    try {
      if (cartItems.isEmpty) {
        // Return popular/trending items when cart is empty
        return await _getPopularItems();
      }

      final categories = cartItems.map((item) => item.category).toSet();
      final brands = cartItems.map((item) => item.brand).toSet();
      final priceRange = _calculatePriceRange(cartItems);
      final cartProductIds = cartItems.map((item) => item.productId).toSet();

      // Generate recommendations based on cart analysis
      final recommendations = <Product>[];

      // 1. Complementary items (40% of recommendations)
      recommendations.addAll(await _getComplementaryItems(categories, brands));

      // 2. Similar price range items (30% of recommendations)
      recommendations.addAll(await _getSimilarPriceItems(priceRange));

      // 3. Trending/popular items (30% of recommendations)
      recommendations.addAll(await _getTrendingItems());

      // Remove duplicates, items already in cart, and limit to 6 items
      final uniqueRecommendations = <Product>[];
      final seenIds = <String>{};

      for (final item in recommendations) {
        if (!seenIds.contains(item.id) &&
            !cartProductIds.contains(item.id) &&
            uniqueRecommendations.length < 6) {
          uniqueRecommendations.add(item);
          seenIds.add(item.id);
        }
      }

      return uniqueRecommendations;
    } catch (e) {
      // Return empty list on error
      return [];
    }
  }

  /// Get frequently bought together items
  Future<List<Product>> getAddOns(List<CartItem> cartItems) async {
    try {
      if (cartItems.isEmpty) {
        return await _getPopularItems().then(
          (products) => products.take(4).toList(),
        );
      }

      final cartProductIds = cartItems.map((item) => item.productId).toSet();

      final hasClothing = _hasCategory(cartItems, [
        'habesha-kemis',
        'chiffon',
        'leather',
      ]);
      final hasTops = _hasCategory(cartItems, ['tops', 'shirts']);
      final hasBottoms = _hasCategory(cartItems, [
        'bottoms',
        'pants',
        'shorts',
      ]);

      final addOns = <Product>[];

      // Suggest popular accessories for clothing items
      if (hasClothing) {
        addOns.addAll(await _getItemsByCategory('Accessories'));
        addOns.addAll(await _getItemsByCategory('Shoes'));
        addOns.addAll(await _getItemsByCategory('Jewelry'));
      }

      // Suggest complementary items based on what's in cart
      if (hasTops && !hasBottoms) {
        addOns.addAll(await _getItemsByCategory('Bottoms'));
        addOns.addAll(await _getItemsByCategory('Bags'));
      } else if (hasBottoms && !hasTops) {
        addOns.addAll(await _getItemsByCategory('Tops'));
        addOns.addAll(await _getItemsByCategory('Belts'));
      }

      // Filter out items already in cart and remove duplicates
      final uniqueAddOns = <Product>[];
      final seenIds = <String>{};

      for (final item in addOns) {
        if (!seenIds.contains(item.id) &&
            !cartProductIds.contains(item.id) &&
            uniqueAddOns.length < 6) {
          uniqueAddOns.add(item);
          seenIds.add(item.id);
        }
      }

      return uniqueAddOns.isEmpty
          ? await _getPopularItems().then(
            (products) =>
                products
                    .where((p) => !cartProductIds.contains(p.id))
                    .take(6)
                    .toList(),
          )
          : uniqueAddOns;
    } catch (e) {
      return [];
    }
  }

  /// Helper method to check if cart has items from specific categories
  bool _hasCategory(List<CartItem> cartItems, List<String> categories) {
    return cartItems.any((item) {
      final itemCategory = item.category.toLowerCase();
      return categories.any((cat) => itemCategory.contains(cat));
    });
  }

  /// Helper method to get items by category
  Future<List<Product>> _getItemsByCategory(String category) async {
    try {
      return await _apiService.getProducts(
        category: category,
        limit: 4,
        useCache: true,
      );
    } catch (e) {
      return [];
    }
  }

  /// Get popular/trending items for empty cart
  Future<List<Product>> _getPopularItems() async {
    try {
      // Get products sorted by rating (assuming API supports this)
      return await _apiService.getProducts(
        sortBy: 'rating',
        limit: 8,
        useCache: true,
      );
    } catch (e) {
      return [];
    }
  }

  /// Get complementary items based on cart categories
  Future<List<Product>> _getComplementaryItems(
    Set<String> categories,
    Set<String> brands,
  ) async {
    try {
      final complementary = <Product>[];

      for (final category in categories) {
        final lowerCategory = category.toLowerCase();

        // Ethiopian fashion complementary recommendations
        if (lowerCategory.contains('habesha') ||
            lowerCategory.contains('kemise')) {
          // For Habesha kemises, recommend accessories and shoes
          complementary.addAll(await _getItemsByCategory('Accessories'));
          complementary.addAll(await _getItemsByCategory('Shoes'));
          complementary.addAll(await _getItemsByCategory('Jewelry'));
        } else if (lowerCategory.contains('chiffon')) {
          // For chiffon dresses, recommend jewelry and accessories
          complementary.addAll(await _getItemsByCategory('Jewelry'));
          complementary.addAll(await _getItemsByCategory('Accessories'));
          complementary.addAll(await _getItemsByCategory('Bags'));
        } else if (lowerCategory.contains('leather')) {
          // For leather items, recommend belts and accessories
          complementary.addAll(await _getItemsByCategory('Belts'));
          complementary.addAll(await _getItemsByCategory('Accessories'));
        } else if (lowerCategory.contains('jewelry') ||
            lowerCategory.contains('jewellery')) {
          // For jewelry, recommend matching accessories
          complementary.addAll(await _getItemsByCategory('Accessories'));
          complementary.addAll(await _getItemsByCategory('Bags'));
        } else {
          // Generic complementary items for other categories
          complementary.addAll(await _getItemsByCategory('Accessories'));
        }
      }

      return complementary;
    } catch (e) {
      return [];
    }
  }

  /// Get items in similar price range
  Future<List<Product>> _getSimilarPriceItems(double averagePrice) async {
    try {
      // For now, just get a variety of products since price filtering might not be implemented
      // In a real implementation, you'd filter by price range
      return await _apiService.getProducts(limit: 6, useCache: true);
    } catch (e) {
      return [];
    }
  }

  /// Get trending/popular items
  Future<List<Product>> _getTrendingItems() async {
    try {
      // Get recently added or popular products
      return await _apiService.getProducts(
        sortBy: 'createdAt',
        limit: 6,
        useCache: true,
      );
    } catch (e) {
      return [];
    }
  }

  /// Calculate average price from cart items
  double _calculatePriceRange(List<CartItem> cartItems) {
    if (cartItems.isEmpty) return 0.0;

    final total = cartItems.fold<double>(0, (sum, item) => sum + item.price);
    return total / cartItems.length;
  }
}

/// Provider for recommendations service
final recommendationsServiceProvider = Provider<RecommendationsService>((ref) {
  return RecommendationsService(ref.read(apiServiceProvider));
});
