import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../constants/config.dart';
import '../models/order.dart';
import '../utils/token_storage.dart';
import 'package:logger/logger.dart';

final logger = Logger();

final orderProvider = StateNotifierProvider<OrderNotifier, OrderState>((ref) {
  return OrderNotifier();
});

class OrderState {
  final bool isLoading;
  final List<Order> orders;
  final String? error;

  OrderState({
    this.isLoading = false,
    this.orders = const [],
    this.error,
  });
}

class OrderNotifier extends StateNotifier<OrderState> {
  OrderNotifier() : super(OrderState());

  Future<void> fetchOrders() async {
    state = OrderState(isLoading: true);

    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = OrderState(error: 'Authentication required');
        return;
      }
      
      logger.i('fetchOrders: Fetching order data...');
      final response = await http.get(
        Uri.parse('${ApiConfig.ordersUrl}/my/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      logger.d('fetchOrders response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        final orders = data.map((json) => Order.fromJson(json)).toList();
        state = OrderState(orders: orders);
        logger.i('Orders loaded: ${orders.length} orders');
      } else {
        logger.e('Failed to load orders: ${response.statusCode} - ${response.body}');
        state = OrderState(error: 'Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching orders: $e');
      state = OrderState(error: e.toString());
    }
  }

  Future<Order?> getOrderById(String orderId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        throw Exception('Authentication required');
      }
      
      logger.i('getOrderById: Fetching order $orderId');
      final response = await http.get(
        Uri.parse('${ApiConfig.ordersUrl}/$orderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      logger.d('getOrderById response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Order.fromJson(data);
      } else {
        throw Exception('Failed to load order: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error fetching order details: $e');
      rethrow; // Use rethrow instead of throw e to preserve stack trace
    }
  }

  Future<String?> placeOrder({
    required List<OrderItem> items,
    required ShippingAddress shippingAddress,
    required String paymentMethod,
    required double taxPrice,
    required double shippingPrice,
    required double totalPrice,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = OrderState(error: 'Authentication required');
        return null;
      }
      
      final requestBody = {
        'orderItems': items.map((item) => {
          'product': item.productId,
          'name': item.name,
          'qty': item.quantity,
          'price': item.price,
          'image': item.imageUrl,
        }).toList(),
        'shippingAddress': {
          'address': shippingAddress.address,
          'city': shippingAddress.city,
          'postalCode': shippingAddress.postalCode,
          'country': shippingAddress.country,
        },
        'paymentMethod': paymentMethod,
        'taxPrice': taxPrice,
        'shippingPrice': shippingPrice,
        'totalPrice': totalPrice,
      };
      
      logger.i('placeOrder: Creating new order');
      final response = await http.post(
        Uri.parse(ApiConfig.ordersUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      logger.d('placeOrder response: ${response.statusCode} - ${response.body}');
      
      if (response.statusCode == 201) {
        fetchOrders();  // Refresh the orders after adding
        
        // Extract and return the order ID from the response
        final data = json.decode(response.body);
        return data['_id']; // Assuming the server returns the ID as '_id'
      } else {
        throw Exception('Failed to place order: ${response.body}');
      }
    } catch (e) {
      logger.e('Place order error: $e');
      state = OrderState(error: e.toString());
      return null;
    }
  }
}