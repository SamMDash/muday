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
      const category = 'women';

      // When generating a primary category URL
      final url = UrlService.generatePrimaryCategoryUrl(category);

      // Then the URL should be formatted correctly
      expect(url, '/pages/women');
    });
    test('Should generate secondary category URL', () {
      // Given a secondary category and primary category
      const secondaryCategory = 'dresses';
      const primaryCategory = 'women';

      // When generating a secondary category URL
      final url = UrlService.generateSecondaryCategoryUrl(
        secondaryCategory,
        primaryCategory,
      );

      // Then the URL should be formatted correctly
      expect(url, '/collections/dresses?division=women');
    });

    test('Should sanitize URL parts', () {
      // Given input with spaces and special characters
      const secondaryCategory = 'Summer Dresses & Skirts';
      const primaryCategory = 'WOMEN';

      // When generating a URL
      final url = UrlService.generateSecondaryCategoryUrl(
        secondaryCategory,
        primaryCategory,
      );

      // Then the URL should be sanitized
      expect(url, '/collections/summer-dresses-skirts?division=women');
    });

    test('Should generate URL for primary catalog item', () {
      // Given a primary category catalog item
      final item = CatalogItem(
        id: '1',
        name: 'Women',
        brand: 'Women',
        categoryType: 'main',
      );

      // When generating a URL
      final url = UrlService.generateUrlForNavigationItem(item);

      // Then the URL should be of primary category type
      expect(url, '/pages/women');
    });

    test('Should generate URL for subcategory catalog item', () {
      // Given a subcategory catalog item
      final item = CatalogItem(
        id: '2',
        name: 'Dresses',
        parentId: '1',
        brand: 'Women',
        categoryType: 'subcategory',
      );
      // When generating a URL
      final url = UrlService.generateUrlForNavigationItem(item);

      // Then the URL should be of subcategory type
      expect(url, '/collections/dresses?division=women');
    });
    test('Should generate URL with multiple parameters', () {
      // Given a path and multiple parameters
      const path = 'collections/dresses';
      final params = {
        'division': 'women',
        'sort': 'newest',
        'filter': 'inStock',
      };

      // When generating a URL with parameters
      final url = UrlService.generateUrlWithParams(path, params);

      // Then the URL should contain all parameters - note that filter values are lowercased
      expect(
        url,
        '/collections/dresses?division=women&sort=newest&filter=instock',
      );
    });
    test('Should parse primary category URL', () {
      // Given a primary category URL
      const url = '/pages/women';
      // When parsing the URL
      final result = UrlService.parseNavigationUrl(url);

      // Then the result should contain correct category data
      expect(result['category'], 'women');
      expect(result['subcategory'], null);
      expect(result['params'], {});
    });

    test('Should parse subcategory URL with parameters', () {
      // Given a subcategory URL with parameters
      const url = '/collections/dresses?division=women&sort=newest';
      // When parsing the URL
      final result = UrlService.parseNavigationUrl(url);

      // Then the result should contain correct category and parameter data
      expect(result['category'], 'women');
      expect(result['subcategory'], 'dresses');
      expect(result['params']['division'], 'women');
      expect(result['params']['sort'], 'newest');
    });
  });
}
