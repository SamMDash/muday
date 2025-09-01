import 'dart:math';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProductRecommendations');

/// Professional AI-like Product Recommendation Engine
/// Provides intelligent product suggestions based on multiple algorithms
class ProductRecommendationService {
  final ProductService _productService;

  ProductRecommendationService({
    ProductService? productService,
  }) : _productService = productService ?? ProductService();

  /// Get comprehensive product recommendations for a user
  Future<Map<String, List<Product>>> getRecommendationsForUser(
    String userId, {
    int maxRecommendations = 20,
    List<String>? excludeProductIds,
  }) async {
    try {
      final allProducts = await _getAllProducts();
      final userProfile = await _buildUserProfile(userId);
      
      return {
        'trending': await getTrendingProducts(maxRecommendations ~/ 4, excludeProductIds),
        'personalized': await getPersonalizedRecommendations(
          userId, 
          maxRecommendations ~/ 4, 
          excludeProductIds,
        ),
        'similarUsers': await getSimilarUsersRecommendations(
          userId, 
          maxRecommendations ~/ 4, 
          excludeProductIds,
        ),
        'seasonal': await getSeasonalRecommendations(maxRecommendations ~/ 4, excludeProductIds),
      };
    } catch (e) {
      logger.e('Error getting user recommendations: $e');
      return {};
    }
  }

  /// Get product recommendations based on a specific product (for product detail page)
  Future<List<Product>> getProductBasedRecommendations(
    String productId, {
    int maxRecommendations = 8,
    List<String>? excludeProductIds,
  }) async {
    try {
      final allProducts = await _getAllProducts();
      final targetProduct = allProducts.firstWhere((p) => p.id == productId);
      
      final recommendations = <Product>[];
      final excludeIds = {...(excludeProductIds ?? []), productId};
      
      // 1. Same category products with similar attributes
      final categoryRecommendations = _getSimilarCategoryProducts(
        targetProduct, 
        allProducts,
        excludeIds,
        maxRecommendations ~/ 2,
      );
      recommendations.addAll(categoryRecommendations);
      
      // 2. Frequently bought together (simulated)
      final bundleRecommendations = _getFrequentlyBoughtTogether(
        targetProduct,
        allProducts,
        excludeIds,
        maxRecommendations ~/ 4,
      );
      recommendations.addAll(bundleRecommendations);
      
      // 3. Higher-end alternatives
      final upgradeRecommendations = _getUpgradeRecommendations(
        targetProduct,
        allProducts,
        excludeIds,
        maxRecommendations ~/ 4,
      );
      recommendations.addAll(upgradeRecommendations);
      
      return _deduplicateAndScore(recommendations, targetProduct, maxRecommendations);
    } catch (e) {
      logger.e('Error getting product-based recommendations: $e');
      return [];
    }
  }

  /// Get trending products based on multiple signals
  Future<List<Product>> getTrendingProducts(
    int maxRecommendations, [
    List<String>? excludeProductIds,
  ]) async {
    try {
      final allProducts = await _getAllProducts();
      final excludeIds = excludeProductIds?.toSet() ?? <String>{};
      
      // Calculate trending score based on multiple factors
      final scoredProducts = allProducts
          .where((p) => !excludeIds.contains(p.id))
          .map((product) => {
                'product': product,
                'score': _calculateTrendingScore(product),
              })
          .toList();
      
      // Sort by trending score
      scoredProducts.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
      
      return scoredProducts
          .take(maxRecommendations)
          .map((item) => item['product'] as Product)
          .toList();
    } catch (e) {
      logger.e('Error getting trending products: $e');
      return [];
    }
  }

  /// Get personalized recommendations based on user behavior
  Future<List<Product>> getPersonalizedRecommendations(
    String userId,
    int maxRecommendations, [
    List<String>? excludeProductIds,
  ]) async {
    try {
      final allProducts = await _getAllProducts();
      final userProfile = await _buildUserProfile(userId);
      final excludeIds = excludeProductIds?.toSet() ?? <String>{};
      
      // Score products based on user preferences
      final scoredProducts = allProducts
          .where((p) => !excludeIds.contains(p.id))
          .map((product) => {
                'product': product,
                'score': _calculatePersonalizedScore(product, userProfile),
              })
          .toList();
      
      scoredProducts.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
      
      return scoredProducts
          .take(maxRecommendations)
          .map((item) => item['product'] as Product)
          .toList();
    } catch (e) {
      logger.e('Error getting personalized recommendations: $e');
      return [];
    }
  }

  /// Get recommendations based on similar users' preferences
  Future<List<Product>> getSimilarUsersRecommendations(
    String userId,
    int maxRecommendations, [
    List<String>? excludeProductIds,
  ]) async {
    try {
      // In a real implementation, this would analyze user behavior patterns
      // For now, we'll return highly-rated products from diverse categories
      final allProducts = await _getAllProducts();
      final excludeIds = excludeProductIds?.toSet() ?? <String>{};
      
      final recommendations = allProducts
          .where((p) => 
              !excludeIds.contains(p.id) &&
              p.rating >= 4.0 &&
              p.numReviews >= 10)
          .toList();
      
      recommendations.shuffle();
      return recommendations.take(maxRecommendations).toList();
    } catch (e) {
      logger.e('Error getting similar users recommendations: $e');
      return [];
    }
  }

  /// Get seasonal recommendations based on current time and trends
  Future<List<Product>> getSeasonalRecommendations(
    int maxRecommendations, [
    List<String>? excludeProductIds,
  ]) async {
    try {
      final allProducts = await _getAllProducts();
      final excludeIds = excludeProductIds?.toSet() ?? <String>{};
      final seasonalKeywords = _getCurrentSeasonKeywords();
      
      final seasonalProducts = allProducts
          .where((p) => 
              !excludeIds.contains(p.id) &&
              _matchesSeasonalKeywords(p, seasonalKeywords))
          .toList();
      
      // Sort by relevance and rating
      seasonalProducts.sort((a, b) {
        final scoreA = _calculateSeasonalRelevance(a, seasonalKeywords) * a.rating;
        final scoreB = _calculateSeasonalRelevance(b, seasonalKeywords) * b.rating;
        return scoreB.compareTo(scoreA);
      });
      
      return seasonalProducts.take(maxRecommendations).toList();
    } catch (e) {
      logger.e('Error getting seasonal recommendations: $e');
      return [];
    }
  }

  /// Get complementary products that go well together
  Future<List<Product>> getComplementaryProducts(
    String productId, {
    int maxRecommendations = 6,
    List<String>? excludeProductIds,
  }) async {
    try {
      final allProducts = await _getAllProducts();
      final targetProduct = allProducts.firstWhere((p) => p.id == productId);
      final excludeIds = {...(excludeProductIds ?? []), productId};
      
      final complementary = <Product>[];
      
      // Find products that complement the target product
      for (final product in allProducts) {
        if (excludeIds.contains(product.id)) continue;
        
        if (_areComplementaryProducts(targetProduct, product)) {
          complementary.add(product);
        }
      }
      
      // Sort by complementary score
      complementary.sort((a, b) {
        final scoreA = _calculateComplementaryScore(targetProduct, a);
        final scoreB = _calculateComplementaryScore(targetProduct, b);
        return scoreB.compareTo(scoreA);
      });
      
      return complementary.take(maxRecommendations).toList();
    } catch (e) {
      logger.e('Error getting complementary products: $e');
      return [];
    }
  }

  /// Get products for "Complete the Look" scenarios
  Future<List<Product>> getCompleteTheLookRecommendations(
    String productId, {
    int maxRecommendations = 4,
    List<String>? excludeProductIds,
  }) async {
    try {
      final allProducts = await _getAllProducts();
      final targetProduct = allProducts.firstWhere((p) => p.id == productId);
      final excludeIds = {...(excludeProductIds ?? []), productId};
      
      // Find products that complete the outfit/style
      final lookProducts = allProducts
          .where((p) => 
              !excludeIds.contains(p.id) &&
              _completesTheLook(targetProduct, p))
          .toList();
      
      lookProducts.sort((a, b) => b.rating.compareTo(a.rating));
      return lookProducts.take(maxRecommendations).toList();
    } catch (e) {
      logger.e('Error getting complete the look recommendations: $e');
      return [];
    }
  }

  /// Private helper methods

  Future<List<Product>> _getAllProducts() async {
    try {
      return await _productService.getProducts(page: 1, limit: 1000);
    } catch (e) {
      logger.e('Error getting all products: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> _buildUserProfile(String userId) async {
    // In a real implementation, this would analyze user's:
    // - Purchase history
    // - Browsing behavior
    // - Wishlist items
    // - Reviews and ratings given
    // - Search queries
    
    // For now, return a mock profile
    return {
      'preferredCategories': ['Clothing', 'Beauty', 'Electronics'],
      'priceRangeMin': 10.0,
      'priceRangeMax': 200.0,
      'brandAffinities': ['Nike', 'Adidas', 'Apple'],
      'stylePreferences': ['casual', 'modern', 'minimalist'],
      'seasonalPreferences': _getCurrentSeasonKeywords(),
    };
  }

  double _calculateTrendingScore(Product product) {
    // Trending score based on multiple signals
    double score = 0.0;
    
    // Rating contribution (0-40 points)
    score += product.rating * 8.0;
    
    // Reviews count contribution (0-30 points)
    score += min(30.0, product.numReviews * 0.5);
    
    // Stock level indicates demand (0-20 points)
    if (product.countInStock < 10) {
      score += 20.0; // Low stock = high demand
    } else if (product.countInStock < 50) {
      score += 15.0;
    } else {
      score += 10.0;
    }
    
    // New products boost (0-10 points)
    if (product.isNew == true) {
      score += 10.0;
    }
    
    return score;
  }

  double _calculatePersonalizedScore(Product product, Map<String, dynamic> userProfile) {
    double score = 0.0;
    
    // Category preference
    final preferredCategories = userProfile['preferredCategories'] as List<String>;
    if (preferredCategories.contains(product.category)) {
      score += 30.0;
    }
    
    // Price range preference
    final minPrice = userProfile['priceRangeMin'] as double;
    final maxPrice = userProfile['priceRangeMax'] as double;
    if (product.price >= minPrice && product.price <= maxPrice) {
      score += 25.0;
    } else if (product.price < minPrice) {
      score += 15.0; // Cheaper than preferred
    }
    
    // Brand affinity
    final brandAffinities = userProfile['brandAffinities'] as List<String>;
    if (brandAffinities.contains(product.brand)) {
      score += 20.0;
    }
    
    // Rating contribution
    score += product.rating * 5.0;
    
    return score;
  }

  List<Product> _getSimilarCategoryProducts(
    Product targetProduct,
    List<Product> allProducts,
    Set<String> excludeIds,
    int maxResults,
  ) {
    final similar = allProducts
        .where((p) => 
            !excludeIds.contains(p.id) &&
            p.category == targetProduct.category &&
            _calculateSimilarityScore(targetProduct, p) > 0.3)
        .toList();
    
    similar.sort((a, b) {
      final scoreA = _calculateSimilarityScore(targetProduct, a);
      final scoreB = _calculateSimilarityScore(targetProduct, b);
      return scoreB.compareTo(scoreA);
    });
    
    return similar.take(maxResults).toList();
  }

  double _calculateSimilarityScore(Product product1, Product product2) {
    double score = 0.0;
    
    // Same category
    if (product1.category == product2.category) score += 0.3;
    
    // Similar price range (within 50%)
    final priceDiff = (product1.price - product2.price).abs();
    final avgPrice = (product1.price + product2.price) / 2;
    if (avgPrice > 0 && priceDiff / avgPrice < 0.5) score += 0.2;
    
    // Same brand
    if (product1.brand == product2.brand) score += 0.2;
    
    // Similar colors
    final commonColors = product1.colors.toSet().intersection(product2.colors.toSet());
    score += (commonColors.length / max(1, product1.colors.length)) * 0.1;
    
    // Similar tags
    final commonTags = product1.tags.toSet().intersection(product2.tags.toSet());
    score += (commonTags.length / max(1, product1.tags.length)) * 0.1;
    
    // Similar style
    if (product1.style == product2.style) score += 0.1;
    
    return score;
  }

  List<Product> _getFrequentlyBoughtTogether(
    Product targetProduct,
    List<Product> allProducts,
    Set<String> excludeIds,
    int maxResults,
  ) {
    // In a real implementation, this would use purchase data
    // For now, find products with complementary categories
    final complementaryCategories = _getComplementaryCategories(targetProduct.category);
    
    final together = allProducts
        .where((p) => 
            !excludeIds.contains(p.id) &&
            complementaryCategories.contains(p.category) &&
            p.rating >= 4.0)
        .toList();
    
    together.shuffle();
    return together.take(maxResults).toList();
  }

  List<Product> _getUpgradeRecommendations(
    Product targetProduct,
    List<Product> allProducts,
    Set<String> excludeIds,
    int maxResults,
  ) {
    final upgrades = allProducts
        .where((p) => 
            !excludeIds.contains(p.id) &&
            p.category == targetProduct.category &&
            p.price > targetProduct.price &&
            p.price <= targetProduct.price * 1.5 && // Within 50% price increase
            p.rating >= targetProduct.rating)
        .toList();
    
    upgrades.sort((a, b) => b.rating.compareTo(a.rating));
    return upgrades.take(maxResults).toList();
  }

  List<Product> _deduplicateAndScore(
    List<Product> recommendations,
    Product targetProduct,
    int maxRecommendations,
  ) {
    final seen = <String>{};
    final unique = <Product>[];
    
    for (final product in recommendations) {
      if (!seen.contains(product.id)) {
        seen.add(product.id);
        unique.add(product);
      }
    }
    
    // Re-score based on similarity to target
    unique.sort((a, b) {
      final scoreA = _calculateSimilarityScore(targetProduct, a) * a.rating;
      final scoreB = _calculateSimilarityScore(targetProduct, b) * b.rating;
      return scoreB.compareTo(scoreA);
    });
    
    return unique.take(maxRecommendations).toList();
  }

  List<String> _getCurrentSeasonKeywords() {
    final now = DateTime.now();
    final month = now.month;
    
    if (month >= 12 || month <= 2) {
      return ['winter', 'holiday', 'warm', 'cozy', 'jacket', 'boots', 'scarf'];
    } else if (month >= 3 && month <= 5) {
      return ['spring', 'fresh', 'light', 'colorful', 'jacket', 'sneakers'];
    } else if (month >= 6 && month <= 8) {
      return ['summer', 'beach', 'swimwear', 'sandals', 'shorts', 'sunglasses'];
    } else {
      return ['fall', 'autumn', 'boots', 'sweater', 'layers', 'warm colors'];
    }
  }

  bool _matchesSeasonalKeywords(Product product, List<String> keywords) {
    final productText = '${product.name} ${product.description} ${product.tags.join(' ')}'.toLowerCase();
    return keywords.any((keyword) => productText.contains(keyword.toLowerCase()));
  }

  double _calculateSeasonalRelevance(Product product, List<String> seasonalKeywords) {
    final productText = '${product.name} ${product.description} ${product.tags.join(' ')}'.toLowerCase();
    int matches = 0;
    
    for (final keyword in seasonalKeywords) {
      if (productText.contains(keyword.toLowerCase())) {
        matches++;
      }
    }
    
    return matches / seasonalKeywords.length;
  }

  bool _areComplementaryProducts(Product product1, Product product2) {
    final complementaryPairs = {
      'Tops': ['Bottoms', 'Jeans', 'Skirts'],
      'Bottoms': ['Tops', 'Shirts', 'Blouses'],
      'Jeans': ['Tops', 'Shirts', 'Jackets'],
      'Dresses': ['Shoes', 'Jackets', 'Accessories'],
      'Shoes': ['Clothing'],
      'Accessories': ['Clothing'],
      'Electronics': ['Accessories', 'Cases'],
    };
    
    final category1Complements = complementaryPairs[product1.category] ?? [];
    return category1Complements.contains(product2.category);
  }

  double _calculateComplementaryScore(Product product1, Product product2) {
    double score = 0.0;
    
    if (_areComplementaryProducts(product1, product2)) {
      score += 0.5;
    }
    
    // Similar price range suggests they're meant to be bought together
    final priceDiff = (product1.price - product2.price).abs();
    final avgPrice = (product1.price + product2.price) / 2;
    if (avgPrice > 0 && priceDiff / avgPrice < 0.3) {
      score += 0.3;
    }
    
    // Product quality (rating)
    score += product2.rating * 0.04; // 0-0.2 points
    
    return score;
  }

  bool _completesTheLook(Product product1, Product product2) {
    // Similar to complementary but more specific to fashion/style
    final lookComplements = {
      'Tops': ['Bottoms', 'Shoes', 'Accessories'],
      'Dresses': ['Shoes', 'Accessories', 'Jackets'],
      'Jeans': ['Tops', 'Shoes', 'Belts'],
      'Suits': ['Shirts', 'Ties', 'Shoes'],
    };
    
    final category1Complements = lookComplements[product1.category] ?? [];
    return category1Complements.contains(product2.category);
  }

  List<String> _getComplementaryCategories(String category) {
    const complementaryMap = {
      'Clothing': ['Shoes', 'Accessories'],
      'Electronics': ['Cases', 'Chargers', 'Accessories'],
      'Beauty': ['Tools', 'Accessories'],
      'Home': ['Decor', 'Organization'],
      'Sports': ['Accessories', 'Equipment'],
    };
    
    return complementaryMap[category] ?? [];
  }
}