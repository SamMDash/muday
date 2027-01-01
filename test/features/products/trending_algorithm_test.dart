import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/trending_algorithm.dart';

void main() {
  group('TrendingAlgorithm Tests', () {
    test('Strictly limits output to 6 products', () {
      final products = List.generate(
        15,
        (i) => Product(
          id: 'prod-$i',
          name: 'Product $i',
          description: 'Description $i',
          price: 50.0 + i,
          currency: 'USD',
          category: 'Clothing',
          brand: 'Brand $i',
          images: const [],
          rating: 4.0 + (i % 5) * 0.2,
          numReviews: i * 5,
          reviews: const [],
          countInStock: 20,
          status: 'approved',
          originalPrice: 60.0,
        ),
      );

      final ranked = TrendingAlgorithm.rankTrending(products, limit: 6);
      expect(ranked.length, equals(6));
    });

    test('Ranks items with higher momentum, reviews, and bestsellers higher', () {
      final normalProduct = Product(
        id: 'norm',
        name: 'Normal Product',
        description: 'Standard product',
        price: 30.0,
        currency: 'USD',
        category: 'Accessories',
        brand: 'Muday',
        images: const [],
        rating: 4.0,
        numReviews: 2,
        reviews: const [],
        countInStock: 10,
        status: 'approved',
        originalPrice: 30.0,
      );

      final trendingProduct = Product(
        id: 'trending',
        name: 'Trending Hot Product',
        description: 'Bestseller product',
        price: 45.0,
        currency: 'USD',
        category: 'Accessories',
        brand: 'Muday',
        images: const [],
        rating: 4.9,
        numReviews: 85,
        reviews: const [],
        isBestseller: true,
        countInStock: 5,
        status: 'approved',
        originalPrice: 60.0,
        discount: 25.0,
      );

      final scoreNormal = TrendingAlgorithm.calculateScore(normalProduct);
      final scoreTrending = TrendingAlgorithm.calculateScore(trendingProduct);

      expect(scoreTrending, greaterThan(scoreNormal));

      final ranked = TrendingAlgorithm.rankTrending([normalProduct, trendingProduct]);
      expect(ranked.first.id, equals('trending'));
    });

    test('Excludes paused listings from trending results', () {
      final active = Product(
        id: 'active',
        name: 'Active product',
        description: 'Visible',
        price: 20,
        category: 'Clothing',
        brand: 'Muday',
        images: const [],
        rating: 4,
        numReviews: 10,
        reviews: const [],
        countInStock: 5,
        status: 'approved',
      );
      final paused = Product(
        id: 'paused',
        name: 'Paused product',
        description: 'Hidden',
        price: 20,
        category: 'Clothing',
        brand: 'Muday',
        images: const [],
        rating: 5,
        numReviews: 100,
        reviews: const [],
        countInStock: 5,
        status: 'approved',
        listingState: 'paused',
      );
      final pending = Product(
        id: 'pending',
        name: 'Pending product',
        description: 'Awaiting moderation',
        price: 20,
        category: 'Clothing',
        brand: 'Muday',
        images: const [],
        rating: 5,
        numReviews: 100,
        reviews: const [],
        countInStock: 5,
        status: 'pending',
      );

      final ranked = TrendingAlgorithm.rankTrending([active, paused, pending]);
      expect(ranked.map((product) => product.id), ['active']);
      expect(TrendingAlgorithm.calculateScore(paused), 0);
      expect(TrendingAlgorithm.calculateScore(pending), 0);
    });

    test('Handles out-of-stock items properly', () {
      final outOfStockProduct = Product(
        id: 'oos',
        name: 'OOS Product',
        description: 'Out of stock',
        price: 10.0,
        currency: 'USD',
        category: 'Home',
        brand: 'Muday',
        images: const [],
        rating: 5.0,
        numReviews: 100,
        reviews: const [],
        countInStock: 0,
        status: 'approved',
        originalPrice: 10.0,
      );

      expect(TrendingAlgorithm.calculateScore(outOfStockProduct), equals(0.0));
    });
  });
}
