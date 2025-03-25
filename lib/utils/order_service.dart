import 'dart:convert';
import 'package:http/http.dart' as http;

class OrderService {
  static const String _apiUrl = 'https://api.example.com/orders';

  static Future<List<dynamic>> getOrderHistory() async {
    try {
      final response = await http.get(Uri.parse('$_apiUrl/history'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch order history: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching order history: $e');
      throw Exception('Failed to fetch order history.');
    }
  }
}