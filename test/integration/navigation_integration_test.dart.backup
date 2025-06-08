import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'package:zemen/shared/services/navigation_service.dart';
import 'package:zemen/shared/providers/navigation_provider.dart';
import 'package:zemen/shared/providers/navigation_riverpod_providers.dart';

void main() {
  group('Navigation Integration Tests', () {
    test('NavigationService can fetch navigation data', () async {
      try {
        final navigationResponse = await NavigationService.getCompleteNavigation();
        
        expect(navigationResponse.success, isTrue);
        expect(navigationResponse.data.brands, isNotEmpty);
        expect(navigationResponse.count, greaterThan(0));
        
        // Check that we have the expected brands
        final brands = navigationResponse.data.getBrandsList();
        expect(brands.length, equals(5)); // women, men, kids, beauty, curve
        
        final brandNames = brands.map((b) => b.category).toList();
        expect(brandNames, contains('women'));
        expect(brandNames, contains('men'));
        expect(brandNames, contains('kids'));
        expect(brandNames, contains('beauty'));
        expect(brandNames, contains('curve'));
        
        print('✅ Navigation API integration test passed');
        print('✅ Found ${brands.length} brands: ${brandNames.join(', ')}');
      } catch (e) {
        print('❌ Navigation API test failed: $e');
        rethrow;
      }
    });

    test('NavigationProvider can initialize and manage state', () async {
      final provider = NavigationProvider();
      
      expect(provider.isLoading, isFalse);
      expect(provider.brands, isEmpty);
      expect(provider.selectedBrand, isNull);
      
      await provider.initialize();
      
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.brands, isNotEmpty);
      
      // Test brand selection
      if (provider.brands.isNotEmpty) {
        provider.selectBrand('women');
        expect(provider.selectedBrand?.category, equals('women'));
        
        final categories = provider.getSelectedBrandCategories();
        expect(categories, isNotEmpty);
        
        print('✅ NavigationProvider state management test passed');
        print('✅ Selected brand has ${categories.length} categories');
      }
    });    test('Riverpod providers work correctly', () async {
      final container = ProviderContainer();
      
      // Test navigation provider
      final navProvider = container.read(navigationProvider);
      expect(navProvider, isNotNull);
      
      // Test navigation brands (async)
      try {
        final brands = await container.read(navigationBrandsProvider.future);
        expect(brands, isNotEmpty);
        
        print('✅ Riverpod integration test passed');
        print('✅ Brands available through Riverpod: ${brands.length}');
      } catch (e) {
        print('❌ Riverpod integration test failed: $e');
        rethrow;
      } finally {
        container.dispose();
      }
    });

    test('Direct API call to verify backend connectivity', () async {
      try {
        final response = await http.get(
          Uri.parse('http://localhost:5000/api/navigation'),
          headers: {'Content-Type': 'application/json'},
        );
        
        expect(response.statusCode, equals(200));
        
        final jsonData = json.decode(response.body);
        expect(jsonData['success'], isTrue);
        expect(jsonData['data']['brands'], isNotEmpty);
        expect(jsonData['count'], greaterThan(0));
        
        print('✅ Direct API connectivity test passed');
        print('✅ Backend response: ${jsonData['count']} brands available');
      } catch (e) {
        print('❌ Direct API test failed: $e');
        print('💡 Make sure backend server is running on http://localhost:5000');
        rethrow;
      }
    });
  });
}
