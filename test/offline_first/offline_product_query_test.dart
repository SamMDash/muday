import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';

Product _product({
  required String id,
  required String name,
  required double price,
  String category = 'Dresses',
  String brand = 'Muday',
  String status = 'approved',
  int stock = 5,
  double rating = 4,
  List<String> tags = const [],
  DateTime? createdAt,
}) {
  return Product(
    id: id,
    name: name,
    description: 'Ethiopian handmade fashion',
    price: price,
    category: category,
    brand: brand,
    images: const [],
    countInStock: stock,
    rating: rating,
    numReviews: 0,
    reviews: const [],
    status: status,
    tags: tags,
    createdAt: createdAt,
  );
}

void main() {
  group('Offline product catalogue query', () {
    final products = [
      _product(
        id: 'dress-1',
        name: 'Habesha Kemis',
        price: 2500,
        tags: const ['traditional', 'cotton'],
        createdAt: DateTime(2026, 12, 20),
      ),
      _product(
        id: 'dress-2',
        name: 'Modern Evening Dress',
        price: 1800,
        stock: 0,
        createdAt: DateTime(2026, 12, 21),
      ),
      _product(
        id: 'shoe-1',
        name: 'Leather Shoes',
        price: 900,
        category: 'Shoes',
        brand: 'Local Maker',
        tags: const ['leather'],
        createdAt: DateTime(2026, 12, 22),
      ),
      _product(
        id: 'draft-1',
        name: 'Unapproved Kemis',
        price: 1200,
        status: 'pending',
        tags: const ['traditional'],
        createdAt: DateTime(2026, 12, 23),
      ),
    ];

    test('applies approval, category and stock filters offline', () {
      final result = ProductService.filterAndPageCachedProducts(
        products,
        filter: ProductFilter(
          status: 'approved',
          categoryIds: const ['Dresses'],
          inStockOnly: true,
        ),
        page: 1,
        limit: 20,
      );

      expect(result.map((product) => product.id), ['dress-1']);
    });

    test('searches cached name, description, brand and tags', () {
      final result = ProductService.filterAndPageCachedProducts(
        products,
        filter: ProductFilter(
          status: 'approved',
          searchQuery: 'traditional',
        ),
        page: 1,
        limit: 20,
      );

      expect(result.map((product) => product.id), ['dress-1']);
    });

    test('applies price and minimum-rating filters', () {
      final result = ProductService.filterAndPageCachedProducts(
        products,
        filter: ProductFilter(
          status: 'approved',
          priceRange: const RangeValues(1000, 2600),
          minRating: 4,
        ),
        page: 1,
        limit: 20,
      );

      expect(result.map((product) => product.id), ['dress-2', 'dress-1']);
    });

    test('sorts and paginates cached products deterministically', () {
      final result = ProductService.filterAndPageCachedProducts(
        products,
        filter: ProductFilter(status: 'approved', sortBy: 'price_asc'),
        page: 2,
        limit: 1,
      );

      expect(result, hasLength(1));
      expect(result.single.id, 'dress-2');
    });

    test('preserves brand filters when adding the approved-status guard', () {
      final filter = ProductFilter(
        brandIds: const ['Muday'],
      ).copyWith(status: 'approved');

      expect(filter.brandIds, ['Muday']);
      expect(filter.status, 'approved');
    });

    test('returns an empty page rather than throwing past the cache end', () {
      final result = ProductService.filterAndPageCachedProducts(
        products,
        filter: ProductFilter(status: 'approved'),
        page: 99,
        limit: 20,
      );

      expect(result, isEmpty);
    });
  });
}
