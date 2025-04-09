import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/models/order_model.dart';
import 'package:zemen/utils/token_storage.dart';
import 'package:zemen/constants/config.dart';

class OrderService {
  static const String _ordersEndpoint = '${ApiConfig.baseUrl}/orders';
  final Logger _logger = Logger();
  
  // Keep track of order status update streams
  final Map<String, StreamController<OrderModel>> _orderStreamControllers = {};

  // Get order history
  Future<List<dynamic>> getOrderHistory() async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getOrderHistory: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.get(
        Uri.parse('$_ordersEndpoint/history'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        _logger.e('Failed to fetch order history: ${response.statusCode}');
        throw Exception('Failed to fetch order history: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching order history: $e');
      throw Exception('Failed to fetch order history.');
    }
  }
  
  // Create a new order
  Future<OrderModel> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
    required double taxPrice,
    required double shippingPrice,
    required double totalPrice,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('createOrder: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final orderData = {
        'orderItems': orderItems,
        'shippingAddress': shippingAddress,
        'paymentMethod': paymentMethod,
        'taxPrice': taxPrice,
        'shippingPrice': shippingPrice,
        'totalPrice': totalPrice,
      };
      
      final response = await http.post(
        Uri.parse(_ordersEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode(orderData),
      );
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final orderJson = jsonDecode(response.body);
        final order = OrderModel.fromJson(orderJson);
        
        // Start tracking the order
        _startOrderTracking(order.id);
        
        return order;
      } else {
        _logger.e('Failed to create order: ${response.statusCode}');
        throw Exception('Failed to create order: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error creating order: $e');
      throw Exception('Failed to create order.');
    }
  }
  
  // Get order details by ID
  Future<OrderModel> getOrderById(String id) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getOrderById: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.get(
        Uri.parse('$_ordersEndpoint/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        return OrderModel.fromJson(orderJson);
      } else {
        _logger.e('Failed to fetch order details: ${response.statusCode}');
        throw Exception('Failed to fetch order details: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching order details: $e');
      throw Exception('Failed to fetch order details.');
    }
  }
  
  // Update order to paid
  Future<OrderModel> updateOrderToPaid(String orderId, Map<String, dynamic> paymentResult) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('updateOrderToPaid: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/pay'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode(paymentResult),
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        final updatedOrder = OrderModel.fromJson(orderJson);
        
        // Update order status in the stream
        _updateOrderStatus(updatedOrder);
        
        return updatedOrder;
      } else {
        _logger.e('Failed to update payment status: ${response.statusCode}');
        throw Exception('Failed to update payment status: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error updating payment status: $e');
      throw Exception('Failed to update payment status.');
    }
  }
  
  // Get user's orders
  Future<List<OrderModel>> getMyOrders() async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getMyOrders: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.get(
        Uri.parse('$_ordersEndpoint/my/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> ordersJson = jsonDecode(response.body);
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        _logger.e('Failed to fetch user orders: ${response.statusCode}');
        throw Exception('Failed to fetch user orders: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error fetching user orders: $e');
      throw Exception('Failed to fetch user orders.');
    }
  }
  
  // Track order status updates
  Stream<OrderModel> trackOrder(String orderId) {
    // Create a stream controller if one doesn't exist
    if (!_orderStreamControllers.containsKey(orderId)) {
      _startOrderTracking(orderId);
    }
    
    return _orderStreamControllers[orderId]!.stream;
  }
  
  // Start tracking an order
  void _startOrderTracking(String orderId) {
    // Create a stream controller
    final controller = StreamController<OrderModel>.broadcast();
    _orderStreamControllers[orderId] = controller;
    
    // Fetch initial order state
    getOrderById(orderId).then((order) {
      if (!controller.isClosed) {
        controller.add(order);
      }
    }).catchError((error) {
      if (!controller.isClosed) {
        controller.addError(error);
      }
    });
    
    // Set up periodic polling for order updates
    Timer.periodic(const Duration(minutes: 2), (timer) async {
      if (controller.isClosed) {
        timer.cancel();
        return;
      }
      
      try {
        final updatedOrder = await getOrderById(orderId);
        if (!controller.isClosed) {
          controller.add(updatedOrder);
        }
        
        // If order is delivered, we can stop polling
        if (updatedOrder.isDelivered) {
          timer.cancel();
        }
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
      }
    });
  }
  
  // Update the status of an order in its stream
  void _updateOrderStatus(OrderModel order) {
    final controller = _orderStreamControllers[order.id];
    if (controller != null && !controller.isClosed) {
      controller.add(order);
    }
  }
  
  // Cancel tracking for an order
  void cancelOrderTracking(String orderId) {
    final controller = _orderStreamControllers[orderId];
    if (controller != null && !controller.isClosed) {
      controller.close();
      _orderStreamControllers.remove(orderId);
    }
  }
  
  // Update order status (for admin or testing purposes)
  Future<OrderModel> updateOrderStatus(String orderId, String status) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('updateOrderStatus: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode({'status': status}),
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        final updatedOrder = OrderModel.fromJson(orderJson);
        
        // Update order status in the stream
        _updateOrderStatus(updatedOrder);
        
        return updatedOrder;
      } else {
        _logger.e('Failed to update order status: ${response.statusCode}');
        throw Exception('Failed to update order status: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error updating order status: $e');
      throw Exception('Failed to update order status.');
    }
  }
  
  // Mark order as delivered (for admin or testing purposes)
  Future<OrderModel> markOrderAsDelivered(String orderId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('markOrderAsDelivered: No authentication token found');
        throw Exception('Authentication required');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/deliver'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        final updatedOrder = OrderModel.fromJson(orderJson);
        
        // Update order status in the stream
        _updateOrderStatus(updatedOrder);
        
        return updatedOrder;
      } else {
        _logger.e('Failed to mark order as delivered: ${response.statusCode}');
        throw Exception('Failed to mark order as delivered: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Error marking order as delivered: $e');
      throw Exception('Failed to mark order as delivered.');
    }
  }
  
  // Dispose all stream controllers when service is disposed
  void dispose() {
    for (var controller in _orderStreamControllers.values) {
      if (!controller.isClosed) {
        controller.close();
      }
    }
    _orderStreamControllers.clear();
  }
}