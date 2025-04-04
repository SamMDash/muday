import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

class OrderService {
  static const String _apiUrl = 'https://api.example.com/orders';
  final logger = Logger();

  static Future<List<dynamic>> getOrderHistory() async {
    try {
      final response = await http.get(Uri.parse('$_apiUrl/history'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch order history: ${response.statusCode}');
      }
    } catch (e) {
      // Replace print with logger
      Logger().e('Error fetching order history: $e');
      throw Exception('Failed to fetch order history.');
    }
  }
}