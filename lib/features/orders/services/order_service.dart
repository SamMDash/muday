import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:flutter/foundation.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

class OrderService {
  static String get _ordersEndpoint => ApiConfig.ordersUrl;
  final Logger _logger = Logger();
  
  // Keep track of order status update streams
  final Map<String, StreamController<OrderModel>> _orderStreamControllers = {};
  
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
        throw ApiException('Not authenticated');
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
        _handleErrorResponse(response);
        throw ApiException('Failed to create order');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error creating order: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Get order by ID
  Future<OrderModel> getOrderById(String orderId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getOrderById: No authentication token found');
        throw ApiException('Not authenticated');
      }
      
      final response = await http.get(
        Uri.parse('$_ordersEndpoint/$orderId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        final orderData = jsonDecode(response.body);
        return OrderModel.fromJson(orderData);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch order details');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching order details: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Update order to paid
  Future<OrderModel> updateOrderToPaid(String orderId, Map<String, dynamic> paymentResult) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('updateOrderToPaid: No authentication token found');
        throw ApiException('Not authenticated');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/pay'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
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
        _handleErrorResponse(response);
        throw ApiException('Failed to update payment status');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error updating payment status: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Get current user's orders
  Future<List<OrderModel>> getMyOrders() async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getMyOrders: No authentication token found');
        throw ApiException('Not authenticated');
      }
      
      final response = await http.get(
        Uri.parse('$_ordersEndpoint/my/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
        if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final List<dynamic> ordersData = responseData['orders'] ?? responseData;
        return ordersData.map((orderJson) => OrderModel.fromJson(orderJson)).toList();
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch orders');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching user orders: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  // Get order history
  Future<List<dynamic>> getOrderHistory() async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('getOrderHistory: No authentication token found');
        throw ApiException('Not authenticated');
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
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch order history');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching order history: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Stream for tracking order status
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
        throw ApiException('Not authenticated');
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
        _handleErrorResponse(response);
        throw ApiException('Failed to update order status');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error updating order status: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Mark order as delivered (for admin or testing purposes)
  Future<OrderModel> markOrderAsDelivered(String orderId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('markOrderAsDelivered: No authentication token found');
        throw ApiException('Not authenticated');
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
        _handleErrorResponse(response);
        throw ApiException('Failed to mark order as delivered');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error marking order as delivered: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Handle error responses from API
  void _handleErrorResponse(http.Response response) {
    if (kDebugMode) {
      print('API Error: Status ${response.statusCode}, Body: ${response.body}');
    }
    
    _logger.e('API Error: Status ${response.statusCode}, Body: ${response.body}');
    
    try {
      final errorData = jsonDecode(response.body);
      final errorMessage = errorData['message'] ?? 'Unknown error occurred';
      throw ApiException(errorMessage);
    } catch (e) {
      if (e is ApiException) rethrow;
      
      // If can't parse error message, use status code
      final statusMessage = _getStatusCodeMessage(response.statusCode);
      throw ApiException(statusMessage);
    }
  }
  
  // Get message for HTTP status code
  String _getStatusCodeMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request';
      case 401:
        return 'Unauthorized, please login again';
      case 403:
        return 'Access denied';
      case 404:
        return 'Resource not found';
      case 500:
        return 'Server error, please try again later';
      default:
        return 'Error: HTTP $statusCode';
    }
  }
  
  // Cancel an order
  Future<OrderModel> cancelOrder(String orderId, String reason) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('cancelOrder: No authentication token found');
        throw ApiException('Not authenticated');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/cancel'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode({'reason': reason}),
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        final cancelledOrder = OrderModel.fromJson(orderJson);
        
        // Update order status in the stream
        _updateOrderStatus(cancelledOrder);
        
        return cancelledOrder;
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to cancel order');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error cancelling order: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Request return for an order
  Future<OrderModel> requestReturn(String orderId, String reason) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        _logger.w('requestReturn: No authentication token found');
        throw ApiException('Not authenticated');
      }
      
      final response = await http.put(
        Uri.parse('$_ordersEndpoint/$orderId/return'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: jsonEncode({'reason': reason}),
      );
      
      if (response.statusCode == 200) {
        final orderJson = jsonDecode(response.body);
        final returnOrder = OrderModel.fromJson(orderJson);
        
        // Update order status in the stream
        _updateOrderStatus(returnOrder);
        
        return returnOrder;
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to request return');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error requesting return: $e');
      throw ApiException('Network error: ${e.toString()}');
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