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


    test('preserves listing visibility independently from moderation status', () {
      final approved = Product.fromJson({
        '_id': 'prod-active',
        'name': 'Visibility test',
        'description': 'A product used to test listing visibility.',
        'price': 100,
        'status': 'approved',
        'listing_state': 'active',
      });
      final paused = Product.fromJson({
        '_id': 'prod-paused',
        'name': 'Paused product',
        'description': 'A product used to test paused visibility.',
        'price': 100,
        'status': 'approved',
        'listing_state': 'paused',
      });
      final pending = paused.copyWith(status: 'pending');

      expect(approved.status, 'approved');
      expect(approved.listingState, 'active');
      expect(paused.status, 'approved');
      expect(paused.listingState, 'paused');
      expect(pending.status, 'pending');
      expect(pending.listingState, 'paused');
      expect(paused.copyWith(listingState: 'active').listingState, 'active');
    });

    test('captures product motion media fields without breaking image-only products', () {
      final product = Product.fromJson({
        '_id': 'prod-video',
        'name': 'Motion product',
        'description': 'A product with video',
        'price': 150.0,
        'currency': 'ETB',
        'category': 'DRESSES',
        'brand': 'Zemen',
        'manufacturer': '',
        'pricingStrategy': 'fixed',
        'section': 'MAXI DRESSES',
        'material': '',
        'style': '',
        'occasion': [],
        'specifications': [],
        'careInstructions': [],
        'features': [],
        'images': ['https://example.com/image.jpg'],
        'videoUrl': 'https://example.com/video.mp4',
        'video_urls': ['https://example.com/video.mp4'],
        'gifUrl': 'https://example.com/loop.gif',
        'countInStock': 7,
        'rating': 4.8,
        'numReviews': 20,
        'tags': ['dress'],
        'discount': 10.0,
        'reviews': [],
        'status': 'approved',
        'isNewArrival': true,
        'isOnSale': true,
      });

      expect(product.primaryVideoUrl, 'https://example.com/video.mp4');
      expect(product.primaryMotionMediaUrl, 'https://example.com/video.mp4');
      expect(product.imageUrl, 'https://example.com/image.jpg');
    });
  });
}
