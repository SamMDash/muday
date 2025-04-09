import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:zemen/utils/token_storage.dart';
import 'package:zemen/constants/config.dart';
import 'package:logger/logger.dart';

class Order {
  final int id;
  final String date;
  final double total;
  final List<Map<String, dynamic>> items;

  Order({
    required this.id,
    required this.date,
    required this.total,
    required this.items,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'total': total,
      'items': items,
    };
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      date: json['date'],
      total: json['total'],
      items: List<Map<String, dynamic>>.from(json['items']),
    );
  }
}

class OrderHistoryState {
  final List<Order> orders;
  final bool isLoading;
  final String? error;

  OrderHistoryState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
  });

  OrderHistoryState copyWith({
    List<Order>? orders,
    bool? isLoading,
    String? error,
  }) {
    return OrderHistoryState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

final orderHistoryProvider = StateNotifierProvider<OrderHistoryNotifier, OrderHistoryState>((ref) {
  return OrderHistoryNotifier();
});

class OrderHistoryNotifier extends StateNotifier<OrderHistoryState> {
  final Logger _logger = Logger();
  
  OrderHistoryNotifier() : super(OrderHistoryState()) {
    fetchOrderHistory();
  }

  Future<void> fetchOrderHistory() async {
    state = OrderHistoryState(isLoading: true);
    
    try {
      // First try to fetch from the API with authentication
      await fetchFromApi();
    } catch (e) {
      _logger.e('Error fetching order history from API: $e');
      
      // If API fetch fails, load from SharedPreferences as fallback
      await _loadFromLocalStorage();
    }
  }
  
  Future<void> fetchFromApi() async {
    final token = await TokenStorage.getToken();
    
    if (token == null) {
      _logger.w('fetchOrderHistory: No authentication token found');
      state = OrderHistoryState(error: 'Authentication required');
      return;
    }
    
    final response = await http.get(
      Uri.parse('${ApiConfig.ordersUrl}/my/orders'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token'
      },
    );
    
    if (response.statusCode == 200) {
      final List<dynamic> ordersData = json.decode(response.body);
      
      // Convert API response to Order objects
      final orders = ordersData.map((orderData) {
        // Convert server data format to our Order model
        return Order(
          id: int.parse(orderData['_id'].toString().substring(0, 8), radix: 16),
          date: orderData['createdAt'] ?? DateTime.now().toIso8601String(),
          total: (orderData['totalPrice'] as num?)?.toDouble() ?? 0.0,
          items: (orderData['orderItems'] as List<dynamic>).map((item) => 
            item as Map<String, dynamic>
          ).toList(),
        );
      }).toList();
      
      state = OrderHistoryState(orders: orders, isLoading: false);
      
      // Save to local storage for offline access
      _saveToLocalStorage(orders);
    } else {
      _logger.e('Failed to fetch order history: ${response.statusCode}');
      throw Exception('Failed to fetch order history: ${response.statusCode}');
    }
  }

  Future<void> _loadFromLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderHistory = prefs.getString('orderHistory');
      
      if (orderHistory != null) {
        final List<dynamic> decodedOrders = jsonDecode(orderHistory);
        final orders = decodedOrders.map((order) => Order.fromJson(order)).toList();
        state = OrderHistoryState(orders: orders, isLoading: false);
      } else {
        state = OrderHistoryState(orders: [], isLoading: false);
      }
    } catch (e) {
      _logger.e('Error loading orders from SharedPreferences: $e');
      state = OrderHistoryState(
        isLoading: false,
        error: 'Failed to load order history',
      );
    }
  }

  Future<void> _saveToLocalStorage(List<Order> orders) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderHistory = jsonEncode(orders.map((order) => order.toJson()).toList());
      await prefs.setString('orderHistory', orderHistory);
    } catch (e) {
      _logger.e('Error saving orders to SharedPreferences: $e');
    }
  }

  Future<void> addOrder(Order order) async {
    final updatedOrders = [...state.orders, order];
    state = state.copyWith(orders: updatedOrders);
    await _saveToLocalStorage(updatedOrders);
  }

  Future<void> clearOrderHistory() async {
    state = state.copyWith(orders: []);
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('orderHistory');
    } catch (e) {
      _logger.e('Error clearing order history: $e');
    }
  }

  Future<void> removeOrder(int orderId) async {
    final updatedOrders = [...state.orders];
    updatedOrders.removeWhere((order) => order.id == orderId);
    state = state.copyWith(orders: updatedOrders);
    await _saveToLocalStorage(updatedOrders);
  }
}