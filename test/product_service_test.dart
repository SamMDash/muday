import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'helpers/mock_supabase.dart';

class ThrowingSupabaseClient extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => FakeGoTrueClient('test-user');

  @override
  SupabaseQueryBuilder from(String table) {
    throw Exception('Supabase connection failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductService Tests', () {
    late ProductService productService;
    late FakeSupabaseClient mockClient;

    setUp(() {
      mockClient = FakeSupabaseClient({
        'product_categories': [
          {'category': 'HABESHA DRESS', 'is_active': true, 'display_order': 1},
          {'category': 'CHIFFON', 'is_active': true, 'display_order': 2},
        ],
        'products': [
          {'category': 'CHIFFON', 'brand': 'Brand1'},
          {'category': 'CHIFFON', 'brand': 'Brand2'},
        ]
      }, authenticatedUserId: 'test-user');
      productService = ProductService(client: mockClient);
    });

    test(
      'getProductOptions should retrieve correct options when Supabase returns data',
      () async {
        final result = await productService.getProductOptions();

        expect(result, isA<Map<String, dynamic>>());
        expect(result['categories'], containsAll(['HABESHA DRESS', 'CHIFFON']));
        expect(result['brands'], containsAll(['Brand1', 'Brand2']));
        expect(result['sizes'], isNotEmpty);
        expect(result['colors'], isNotEmpty);
      },
    );

    test('catalogue access is rejected without an authenticated session', () async {
      final guestService = ProductService(
        client: FakeSupabaseClient({}, authenticatedUserId: null),
      );

      expect(await guestService.getCachedProducts(), isEmpty);
      await expectLater(
        guestService.getApprovedProducts(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.getProducts(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.fetchProducts(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.fetchProductById('product-1'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.fetchProductsByCategory('CHIFFON'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.fetchTrendingProducts(),
        throwsA(isA<StateError>()),
      );
      expect(await guestService.fetchOnSaleProducts(), isEmpty);
      await expectLater(
        guestService.getProductOptions(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.getMainCategories(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.getSubCategories(brand: 'HABESHA DRESS'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.getSearchSuggestions('dress'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        guestService.getBrandCategoryMap(),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'getProductOptions should return fallback values when Supabase query fails',
      () async {
        // Use a throwing client to simulate a database failure
        final errorService = ProductService(client: ThrowingSupabaseClient());

        try {
          final result = await errorService.getProductOptions();

          // Should fallback to default options structure and values instead of crashing
          expect(result, isA<Map<String, dynamic>>());
          expect(result['categories'], contains('HABESHA DRESS'));
          expect(result['brands'], isNotEmpty);
        } catch (e) {
          fail('ProductService should gracefully return default options when query fails');
        }
      },
    );

    tearDown(() {
      productService.dispose();
    });
  });
}
