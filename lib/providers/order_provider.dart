import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../constants/config.dart';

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

class Order {
  final String id;
  final double total;
  final String status;
  final DateTime date;

  Order({
    required this.id,
    required this.total,
    required this.status,
    required this.date,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['_id'],
      total: json['total'].toDouble(),
      status: json['status'],
      date: DateTime.parse(json['createdAt']),
    );
  }
}

class OrderNotifier extends StateNotifier<OrderState> {
  OrderNotifier() : super(OrderState());

  Future<void> fetchOrders() async {
    state = OrderState(isLoading: true);

    try {
      final response = await http.get(Uri.parse('${ApiConfig.ordersUrl}'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        final orders = data.map((json) => Order.fromJson(json)).toList();
        state = OrderState(orders: orders);
      } else {
        state = OrderState(error: 'Failed to load orders');
      }
    } catch (e) {
      state = OrderState(error: e.toString());
    }
  }

  Future<void> placeOrder(double total) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.ordersUrl}'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'total': total}),
      );

      if (response.statusCode == 201) {
        fetchOrders();
      } else {
        throw Exception('Failed to place order');
      }
    } catch (e) {
      state = OrderState(error: e.toString());
    }
  }
}