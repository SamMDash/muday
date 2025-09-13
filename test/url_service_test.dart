import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';

import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/shared/services/url_service.dart';

@GenerateMocks([])
void main() {
  // Initialize Flutter binding for tests
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UrlService Tests', () {
    test('Should generate primary category URL', () {
      // Given a category name
      const category = 'habesha-kemis';

      // When generating a primary category URL
      final url = UrlService.generatePrimaryCategoryUrl(category);

      // Then the URL should be formatted correctly
      expect(url, '/pages/habesha-kemis');
    });
    test('Should generate secondary category URL', () {
      // Given a secondary category and primary category
      const secondaryCategory = 'dresses';
      const primaryCategory = 'habesha-kemis';

      // When generating a secondary category URL
      final url = UrlService.generateSecondaryCategoryUrl(
        secondaryCategory,
        primaryCategory,
      );

      // Then the URL should be formatted correctly
      expect(url, '/collections/dresses?division=habesha-kemis');
    });

    test('Should sanitize URL parts', () {
      // Given input with spaces and special characters
      const secondaryCategory = 'Summer Dresses & Skirts';
      const primaryCategory = 'HABESHA KEMIS';

      // When generating a URL
      final url = UrlService.generateSecondaryCategoryUrl(
        secondaryCategory,
        primaryCategory,
      );

      // Then the URL should be sanitized
      expect(url, '/collections/summer-dresses-skirts?division=habesha-kemis');
    });

    test('Should generate URL for primary catalog item', () {
      // Given a primary category catalog item
      final item = CatalogItem(
        id: '1',
        name: 'Habesha Kemis',
        brand: 'Habesha Kemis',
        categoryType: 'main',
      );

      // When generating a URL
      final url = UrlService.generateUrlForNavigationItem(item);

      // Then the URL should be of primary category type
      expect(url, '/pages/habesha-kemis');
    });

    test('Should generate URL for subcategory catalog item', () {
      // Given a subcategory catalog item
      final item = CatalogItem(
        id: '2',
        name: 'Dresses',
        parentId: '1',
        brand: 'Habesha Kemis',
        categoryType: 'subcategory',
      );
      // When generating a URL
      final url = UrlService.generateUrlForNavigationItem(item);

      // Then the URL should be of subcategory type
      expect(url, '/collections/dresses?division=habesha-kemis');
    });
    test('Should generate URL with multiple parameters', () {
      // Given a path and multiple parameters
      const path = 'collections/dresses';
      final params = {
        'division': 'habesha-kemis',
        'sort': 'newest',
        'filter': 'inStock',
      };

      // When generating a URL with parameters
      final url = UrlService.generateUrlWithParams(path, params);

      // Then the URL should contain all parameters - note that filter values are lowercased
      expect(
        url,
        '/collections/dresses?division=habesha-kemis&sort=newest&filter=instock',
      );
    });
    test('Should parse primary category URL', () {
      // Given a primary category URL
      const url = '/pages/habesha-kemis';
      // When parsing the URL
      final result = UrlService.parseNavigationUrl(url);

      // Then the result should contain correct category data
      expect(result['primaryCategory'], 'habesha-kemis');
      expect(result['secondaryCategory'], null);
      expect(result['params'], {});
    });

    test('Should parse subcategory URL with parameters', () {
      // Given a subcategory URL with parameters
      const url = '/collections/dresses?division=habesha-kemis&sort=newest';
      // When parsing the URL
      final result = UrlService.parseNavigationUrl(url);

      // Then the result should contain correct category and parameter data
      expect(result['primaryCategory'], 'habesha-kemis');
      expect(result['tertiaryCategory'], 'dresses');
      expect(result['params']['division'], 'habesha-kemis');
      expect(result['params']['sort'], 'newest');
    });
  });
}
