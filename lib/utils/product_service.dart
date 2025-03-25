import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product.dart';

class ProductService {
  static const String _apiUrl = 'https://backend-production-a887.up.railway.app/api/products';

  static Future<Map<String, dynamic>> getProducts({int page = 1, int limit = 10, String keyword = ''}) async {
    try {
      final response = await http.get(
        Uri.parse(_apiUrl).replace(queryParameters: {
          'page': page.toString(),
          'limit': limit.toString(),
          'keyword': keyword,
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error fetching products: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching products: $e');
      throw Exception('Error fetching products');
    }
  }

  static Future<Product> getProductById(String id) async {
    try {
      final response = await http.get(Uri.parse('$_apiUrl/$id'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Product.fromJson(data);
      } else {
        throw Exception('Failed to fetch product: ${response.statusCode}');
      }
    } catch (e) {
      print('Failed to fetch product: $e');
      throw Exception('Failed to fetch product');
    }
  }

  static Future<List<dynamic>> searchProducts(String query, {int page = 1, int limit = 10}) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiUrl/search').replace(queryParameters: {
          'query': query,
          'page': page.toString(),
          'limit': limit.toString(),
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['products'];
      } else {
        throw Exception('Failed to search products: ${response.statusCode}');
      }
    } catch (e) {
      print('Failed to search products: $e');
      throw Exception('Failed to search products');
    }
  }

  static Future<List<dynamic>> getSearchSuggestions(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiUrl/search-suggestions').replace(queryParameters: {
          'query': query,
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['suggestions'];
      } else {
        throw Exception('Failed to fetch search suggestions: ${response.statusCode}');
      }
    } catch (e) {
      print('Failed to fetch search suggestions: $e');
      throw Exception('Failed to fetch search suggestions');
    }
  }
}