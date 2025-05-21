import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/app/config/config.dart';
import 'package:logger/logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class Order {
  final int id;
  final String date;
  final double total;
  final List<Map<String, dynamic>> items;
  final String originalId; // Stores the original MongoDB ID
  final String? status;   // Added status field

  Order({
    required this.id,
    required this.date,
    required this.total,
    required this.items,
    required this.originalId,
    this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'total': total,
      'items': items,
      'originalId': originalId,
      'status': status,
    };
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      date: json['date'],
      total: json['total'],
      items: List<Map<String, dynamic>>.from(json['items']),
      originalId: json['originalId'],
      status: json['status'],
    );
  }
}

class OrderHistoryState {
  final List<Order> orders;
  final bool isLoading;
  final String? error;
  final DateTime? lastFetched;
  final bool isOffline;

  OrderHistoryState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
    this.lastFetched,
    this.isOffline = false,
  });

  OrderHistoryState copyWith({
    List<Order>? orders,
    bool? isLoading,
    String? error,
    DateTime? lastFetched,
    bool? isOffline,
  }) {
    return OrderHistoryState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      lastFetched: lastFetched ?? this.lastFetched,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final orderHistoryProvider = StateNotifierProvider<OrderHistoryNotifier, OrderHistoryState>((ref) {
  return OrderHistoryNotifier();
});

class OrderHistoryNotifier extends StateNotifier<OrderHistoryState> {
  final Logger _logger = Logger();
  final Connectivity _connectivity = Connectivity();
  
  OrderHistoryNotifier() : super(OrderHistoryState()) {
    // Check connectivity when initialized
    _checkConnectivity();
    
    // Subscribe to connectivity changes
    _connectivity.onConnectivityChanged.listen((result) {
      final isOffline = result == ConnectivityResult.none;
      state = state.copyWith(isOffline: isOffline);
      
      // If we're back online and haven't fetched in a while, refresh
      if (!isOffline && _shouldRefresh()) {
        fetchOrderHistory();
      }
    });
  }
  
  Future<void> _checkConnectivity() async {
    try {
      final result = await _connectivity.checkConnectivity();
      final isOffline = result == ConnectivityResult.none;
      state = state.copyWith(isOffline: isOffline);
    } catch (e) {
      _logger.e('Error checking connectivity: $e');
    }
  }
  
  bool _shouldRefresh() {
    if (state.lastFetched == null) return true;
    
    // Refresh if it's been over 15 minutes since last fetch
    final now = DateTime.now();
    final difference = now.difference(state.lastFetched!);
    return difference.inMinutes > 15;
  }

  Future<void> fetchOrderHistory() async {
    if (state.isLoading) return;
    
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // First try to fetch from the API with authentication
      if (!state.isOffline) {
        await fetchFromApi();
      } else {
        _logger.i('Device is offline, loading from local storage.');
        await _loadFromLocalStorage();
      }
    } catch (e) {
      _logger.e('Error fetching order history from API: $e');
      
      // If API fetch fails, load from SharedPreferences as fallback
      try {
        await _loadFromLocalStorage();
      } catch (e) {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to load orders: $e',
        );
      }
    }
  }
  
  Future<void> fetchFromApi() async {
    final token = await TokenStorage.getToken();
    
    if (token == null) {
      _logger.w('fetchOrderHistory: No authentication token found');
      state = state.copyWith(isLoading: false, error: 'Authentication required');
      return;
    }
    
    final response = await http.get(
      Uri.parse('${ApiConfig.ordersUrl}/my/orders'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token'
      },
    ).timeout(
      const Duration(seconds: ApiConfig.timeoutSeconds),
      onTimeout: () {
        throw Exception('Connection timeout. Please try again.');
      },
    );
    
    if (response.statusCode == 200) {
      final List<dynamic> ordersData = json.decode(response.body);
      
      // Convert API response to Order objects
      final orders = ordersData.map((orderData) {
        // Store the original MongoDB ID as a string for navigation to order details
        final originalId = orderData['_id'].toString();
        
        // Convert server data format to our Order model
        return Order(
          id: int.parse(orderData['_id'].toString().substring(0, 8), radix: 16),
          date: orderData['createdAt'] ?? DateTime.now().toIso8601String(),
          total: (orderData['totalPrice'] as num?)?.toDouble() ?? 0.0,
          items: (orderData['orderItems'] as List<dynamic>).map((item) => 
            item as Map<String, dynamic>
          ).toList(),
          originalId: originalId,
          status: orderData['status']?.toString(),
        );
      }).toList();
      
      state = state.copyWith(
        orders: orders, 
        isLoading: false,
        lastFetched: DateTime.now(),
        error: null,
      );
      
      // Save to local storage for offline access
      _saveToLocalStorage(orders);
    } else if (response.statusCode == 401) {
      _logger.e('Authentication error: ${response.statusCode}');
      state = state.copyWith(
        isLoading: false,
        error: 'Your session has expired. Please log in again.',
      );
      
      // Attempt to handle token refresh or logout the user
      await TokenStorage.deleteTokens();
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
        state = state.copyWith(
          orders: orders, 
          isLoading: false,
          error: state.isOffline ? 'You are offline. Showing saved orders.' : null,
        );
      } else {
        state = state.copyWith(
          orders: [], 
          isLoading: false,
          error: state.isOffline ? 'You are offline. No saved orders found.' : null,
        );
      }
    } catch (e) {
      _logger.e('Error loading orders from SharedPreferences: $e');
      state = state.copyWith(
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
      _logger.i('Order history saved to local storage: ${orders.length} orders');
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
  
  // Get a specific order by its ID
  Order? getOrderById(int orderId) {
    try {
      return state.orders.firstWhere((order) => order.id == orderId);
    } catch (e) {
      return null;
    }
  }
  
  // Get a specific order by its original MongoDB ID
  Order? getOrderByOriginalId(String originalId) {
    try {
      return state.orders.firstWhere((order) => order.originalId == originalId);
    } catch (e) {
      return null;
    }
  }
}