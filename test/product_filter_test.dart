import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/utils/product_filter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductFilter.category browsing', () {
    Product buildProduct({
      required String category,
      required String section,
      List<String> tags = const [],
    }) {
      return Product.fromJson({
        '_id': 'prod-1',
        'name': 'Test product',
        'description': 'A test product',
        'price': 100.0,
        'currency': 'ETB',
        'category': category,
        'brand': 'Zemen',
        'manufacturer': '',
        'pricingStrategy': 'fixed',
        'section': section,
        'material': '',
        'style': '',
        'occasion': [],
        'specifications': [],
        'careInstructions': [],
        'features': [],
        'images': [],
        'countInStock': 10,
        'rating': 4.5,
        'numReviews': 3,
        'tags': tags,
        'discount': 0.0,
        'reviews': [],
        'status': 'approved',
        'isNewArrival': false,
        'isOnSale': false,
      });
    }

    test('matches a Habesha Kemis product through normalized primary and secondary browsing context', () {
      final product = buildProduct(
        category: 'HABESHA KEMIS',
        section: 'TRADITIONAL DRESS',
        tags: ['cultural-accessories'],
      );

      final matches = ProductFilter.matchesCategoryContext(
        product,
        brand: 'traditional-wear',
        category: 'Habesha Kemis',
        subcategory: 'Traditional Dresses',
      );

      expect(matches, isTrue);
    });

    test('matches a Jewelry product through normalized accessory browsing context', () {
      final product = buildProduct(
        category: 'JEWELLERY',
        section: 'NECKLACES',
        tags: ['accessories'],
      );

      final matches = ProductFilter.matchesCategoryContext(
        product,
        brand: 'accessories',
        category: 'Jewelry',
        subcategory: 'Necklaces',
      );

      expect(matches, isTrue);
    });
  });
}
