import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:zemen/models/product.dart';

class ApiService {
  static const String _baseUrl = 'https://backend-production-a887.up.railway.app/api/products/';

  static Future<List<Product>> getProducts({int page = 1, int limit = 10, String keyword = ''}) async {
    final response = await http.get(Uri.parse('$_baseUrl?page=$page&limit=$limit&keyword=$keyword'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      log('API Response: ${response.body}'); // Log the raw API response
      final products = (data['products'] as List).map((product) => Product.fromJson(product)).toList();
      log('Parsed Products: $products'); // Log the parsed products
      return products;
    } else {
      log('Failed to load products: ${response.statusCode} - ${response.body}'); // Log the error response
      throw Exception('Failed to load products');
    }
  }
}