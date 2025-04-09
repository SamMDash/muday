import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:zemen/models/order_model.dart';
import 'package:zemen/utils/api_exception.dart';
import 'package:zemen/constants/config.dart'; // Updated import to use ApiConfig
import 'package:flutter/foundation.dart';
import 'package:zemen/utils/token_storage.dart'; // Added TokenStorage for direct token access

class OrderService {
  final String _baseUrl = ApiConfig.baseUrl; // Changed to use ApiConfig instead of ApiConstants
  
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
      // Use TokenStorage directly instead of AuthService instance
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        throw ApiException('Not authenticated');
      }
      
      final response = await http.post(
        Uri.parse('$_baseUrl/api/v1/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'orderItems': orderItems,
          'shippingAddress': shippingAddress,
          'paymentMethod': paymentMethod,
          'taxPrice': taxPrice,
          'shippingPrice': shippingPrice,
          'totalPrice': totalPrice,
        }),
      );
      
      if (response.statusCode == 201) {
        final orderData = jsonDecode(response.body);
        return OrderModel.fromJson(orderData);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to create order');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      if (kDebugMode) print('Order creation error: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Get order by ID
  Future<OrderModel> getOrderById(String orderId) async {
    try {
      // Use TokenStorage directly instead of AuthService instance
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        throw ApiException('Not authenticated');
      }
      
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v1/orders/$orderId'),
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
      if (kDebugMode) print('Get order error: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Update order to paid
  Future<OrderModel> updateOrderToPaid(String orderId, Map<String, dynamic> paymentResult) async {
    try {
      // Use TokenStorage directly instead of AuthService instance
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        throw ApiException('Not authenticated');
      }
      
      final response = await http.put(
        Uri.parse('$_baseUrl/api/v1/orders/$orderId/pay'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(paymentResult),
      );
      
      if (response.statusCode == 200) {
        final orderData = jsonDecode(response.body);
        return OrderModel.fromJson(orderData);
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to update payment status');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      if (kDebugMode) print('Update payment error: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Get current user's orders
  Future<List<OrderModel>> getMyOrders() async {
    try {
      // Use TokenStorage directly instead of AuthService instance
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        throw ApiException('Not authenticated');
      }
      
      final response = await http.get(
        Uri.parse('$_baseUrl/api/v1/orders/my/orders'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> ordersData = jsonDecode(response.body);
        return ordersData.map((orderJson) => OrderModel.fromJson(orderJson)).toList();
      } else {
        _handleErrorResponse(response);
        throw ApiException('Failed to fetch orders');
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      if (kDebugMode) print('Get orders error: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }
  
  // Stream for tracking order status
  Stream<OrderModel> trackOrder(String orderId) {
    // Create a StreamController for the order status
    final controller = StreamController<OrderModel>();
    
    // Poll for updates every few seconds
    const duration = Duration(seconds: 10);
    Timer.periodic(duration, (timer) async {
      try {
        final order = await getOrderById(orderId);
        
        if (!controller.isClosed) {
          controller.add(order);
        }
        
        // If order is delivered, stop polling
        if (order.isDelivered) {
          timer.cancel();
          await controller.close();
        }
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
      }
    });
    
    // Initial fetch
    getOrderById(orderId).then(
      (order) {
        if (!controller.isClosed) {
          controller.add(order);
          
          // If already delivered, close the stream
          if (order.isDelivered) {
            controller.close();
          }
        }
      },
      onError: (error) {
        if (!controller.isClosed) {
          controller.addError(error);
        }
      }
    );
    
    // Close the stream when no longer listening
    controller.onCancel = () {
      controller.close();
    };
    
    return controller.stream;
  }
  
  // Handle error responses from API
  void _handleErrorResponse(http.Response response) {
    if (kDebugMode) {
      print('API Error: Status ${response.statusCode}, Body: ${response.body}');
    }
    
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
}