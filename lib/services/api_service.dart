import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:zemen/models/product.dart';

class ApiService {
  static const String _baseUrl = 'http://localhost:5000/api/products/';

  static Future<List<Product>> getProducts({int page = 1, int limit = 10, String keyword = ''}) async {
    final response = await http.get(Uri.parse('$_baseUrl?page=$page&limit=$limit&keyword=$keyword'));

    log('API URL: ${'$_baseUrl?page=$page&limit=$limit&keyword=$keyword'}');
    log('Status code: ${response.statusCode}');

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      log('Raw API Response: ${response.body}');
      
      // Handle both formats of API response (with or without a 'products' wrapper)
      List<dynamic> productsList;
      if (jsonResponse is List) {
        // Direct array of products
        log('Response is a direct List of ${jsonResponse.length} products');
        productsList = jsonResponse;
      } else if (jsonResponse is Map && jsonResponse.containsKey('products')) {
        // Object with products array
        log('Response is a Map with a products key');
        productsList = jsonResponse['products'] as List;
      } else {
        log('ERROR: Unexpected response format: ${jsonResponse.runtimeType}');
        throw Exception('Unexpected API response format');
      }
      
      // Debug the first product
      if (productsList.isNotEmpty) {
        final firstProduct = productsList[0];
        log('First product sample: $firstProduct');
        if (firstProduct['countInStock'] != null) {
          log('countInStock type: ${firstProduct['countInStock'].runtimeType}');
        }
        if (firstProduct['numReviews'] != null) {
          log('numReviews type: ${firstProduct['numReviews'].runtimeType}');
        }
        if (firstProduct['rating'] != null) {
          log('rating type: ${firstProduct['rating'].runtimeType}');
        }
      }
      
      try {
        final products = productsList.map((product) => Product.fromJson(product)).toList();
        log('Successfully parsed ${products.length} products');
        return products;
      } catch (e) {
        log('Error parsing products: $e');
        throw Exception('Failed to parse products: $e');
      }
    } else {
      log('Failed to load products: ${response.statusCode} - ${response.body}');
      throw Exception('Failed to load products: ${response.statusCode}');
    }
  }
}