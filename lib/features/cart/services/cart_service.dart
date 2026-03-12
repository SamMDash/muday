import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';

final logger = Logger();

class CartService {
  /// Fetches the current user's cart from the backend
  static String get _apiUrl => ApiConfig.cartUrl;

  static Future<List<dynamic>> getCart() async {
    try {
      final response = await http.get(Uri.parse(_apiUrl));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error fetching cart: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching cart: $e');
      throw Exception('Error fetching cart');
    }
  }

  static Future<Map<String, dynamic>> addToCart(
    int productId,
    int quantity,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'productId': productId, 'quantity': quantity}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error adding to cart: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error adding to cart: $e');
      throw Exception('Error adding to cart');
    }
  }

  static Future<Map<String, dynamic>> removeFromCart(int productId) async {
    try {
      final response = await http.delete(Uri.parse('$_apiUrl/$productId'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error removing from cart: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error removing from cart: $e');
      throw Exception('Error removing from cart');
    }
  }
}
