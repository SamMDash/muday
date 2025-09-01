import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:zemen/features/products/services/product_service.dart';

// Generate mocks for testing
@GenerateMocks([http.Client])
import 'product_service_test.mocks.dart';

void main() {
  // Initialize Flutter binding for tests
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductService Tests', () {
    late ProductService productService;
    late MockClient mockClient;

    setUp(() {
      mockClient = MockClient();
      productService = ProductService(
        baseUrl: 'https://test-api.com',
        client: mockClient,
      );
    });

    test(
      'getProductOptions should fallback to individual endpoints on 500 error',
      () async {
        // Mock the main endpoint to return 500 error
        when(
          mockClient.get(
            Uri.parse('https://test-api.com/products/options'),
            headers: anyNamed('headers'),
          ),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        // Mock individual endpoints to return default data
        when(
          mockClient.get(
            Uri.parse('https://test-api.com/products/categories'),
            headers: anyNamed('headers'),
          ),
        ).thenAnswer(
          (_) async => http.Response('["Category1", "Category2"]', 200),
        );

        when(
          mockClient.get(
            Uri.parse('https://test-api.com/products/brands'),
            headers: anyNamed('headers'),
          ),
        ).thenAnswer((_) async => http.Response('["Brand1", "Brand2"]', 200));

        // Mock all other individual endpoints to return empty arrays
        final endpoints = [
          'sizes',
          'colors',
          'materials',
          'main-categories',
          'sub-categories',
          'sections',
          'styles',
          'occasions',
          'tags',
        ];

        for (final endpoint in endpoints) {
          when(
            mockClient.get(
              Uri.parse('https://test-api.com/products/$endpoint'),
              headers: anyNamed('headers'),
            ),
          ).thenAnswer((_) async => http.Response('[]', 200));
        }

        // Mock hierarchical categories endpoint
        when(
          mockClient.get(
            Uri.parse('https://test-api.com/products/hierarchical-categories'),
            headers: anyNamed('headers'),
          ),
        ).thenAnswer((_) async => http.Response('{}', 200));

        try {
          final result = await productService.getProductOptions();

          // Should not throw an exception and should return fallback data
          expect(result, isA<Map<String, dynamic>>());
          expect(result['categories'], isNotEmpty);
          expect(result['brands'], isNotEmpty);
        } catch (e) {
          // If endpoints also fail, it should return default options
          // and not crash the app
          fail('ProductService should not throw exception when endpoints fail');
        }
      },
    );

    test(
      'getProductOptions should return default options when all endpoints fail',
      () async {
        // Mock all endpoints to fail
        when(
          mockClient.get(any, headers: anyNamed('headers')),
        ).thenThrow(Exception('Network error'));

        try {
          final result = await productService.getProductOptions();

          // Should return default options structure
          expect(result, isA<Map<String, dynamic>>());
          expect(result.containsKey('categories'), isTrue);
          expect(result.containsKey('brands'), isTrue);
          expect(result.containsKey('sizes'), isTrue);
          expect(result.containsKey('colors'), isTrue);

          // Default fallback should contain some predefined values
          expect(result['categories'], isA<List>());
          expect(result['brands'], isA<List>());
        } catch (e) {
          fail(
            'ProductService should not throw exception even when all endpoints fail',
          );
        }
      },
    );

    tearDown(() {
      productService.dispose();
    });
  });
}
