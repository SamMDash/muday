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
          rating: 4.0 + (i % 5) * 0.2,
          numReviews: i * 5,
          countInStock: 20,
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
        rating: 4.0,
        numReviews: 2,
        countInStock: 10,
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
        rating: 4.9,
        numReviews: 85,
        isBestseller: true,
        countInStock: 5,
        originalPrice: 60.0,
        discount: 25.0,
      );

      final scoreNormal = TrendingAlgorithm.calculateScore(normalProduct);
      final scoreTrending = TrendingAlgorithm.calculateScore(trendingProduct);

      expect(scoreTrending, greaterThan(scoreNormal));

      final ranked = TrendingAlgorithm.rankTrending([normalProduct, trendingProduct]);
      expect(ranked.first.id, equals('trending'));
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
        rating: 5.0,
        numReviews: 100,
        countInStock: 0,
        originalPrice: 10.0,
      );

      expect(TrendingAlgorithm.calculateScore(outOfStockProduct), equals(0.0));
    });
  });
}

