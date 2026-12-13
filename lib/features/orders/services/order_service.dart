import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('OrderService');

class OrderService {
  final SupabaseClient _client;

  OrderService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  // Keep track of order status update streams
  final Map<String, StreamController<OrderModel>> _orderStreamControllers = {};

  // Create a new order
  Future<OrderModel> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required String paymentMethod,
    required double taxPrice,
    required double totalPrice,
    String currency = 'ETB',
    Map<String, dynamic>? paymentResult,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final orderData = {
        'user_id': user.id,
        'order_items': orderItems,
        'payment_method': paymentMethod,
        'tax_price': taxPrice,
        'total_price': totalPrice,
        'currency': currency.toUpperCase(),
        // Creating an order never means that money has been collected.
        // Only a verified provider webhook/RPC may mark an order as paid.
        'status': 'pending',
        'is_paid': false,
        if (paymentResult != null) 'payment_result': paymentResult,
      };

      final response = await _client.from('orders').insert(orderData).select().single();
      final order = OrderModel.fromJson(response);

      // Start tracking the order
      _startOrderTracking(order.id);

      return order;
    } catch (e) {
      logger.e('Error creating order in Supabase: $e');
      throw ApiException('Failed to create order');
    }
  }

  // Get order by ID
  Future<OrderModel> getOrderById(String orderId) async {
    try {
      final response = await _client.from('orders').select().eq('id', orderId).single();
      return OrderModel.fromJson(response);
    } catch (e) {
      logger.e('Error fetching order from Supabase: $e');
      throw ApiException('Failed to fetch order details');
    }
  }

  // Update order to paid
  Future<OrderModel> updateOrderToPaid(
    String orderId,
    Map<String, dynamic> paymentResult,
  ) async {
    try {
      final response = await _client.from('orders').update({
        'is_paid': true,
        'paid_at': DateTime.now().toIso8601String(),
        'payment_result': paymentResult,
        'status': 'processing',
      }).eq('id', orderId).select().single();

      final updatedOrder = OrderModel.fromJson(response);
      _updateOrderStatus(updatedOrder);

      return updatedOrder;
    } catch (e) {
      logger.e('Error updating payment status in Supabase: $e');
      throw ApiException('Failed to update payment status');
    }
  }

  // Get current user's orders
  Future<List<OrderModel>> getMyOrders() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client
          .from('orders')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(200);

      final List<dynamic> data = response;
      return data.map((orderJson) => OrderModel.fromJson(orderJson)).toList();
    } catch (e) {
      logger.e('Error fetching user orders from Supabase: $e');
      throw ApiException('Failed to fetch orders');
    }
  }

  // Real-time order tracking
  Stream<OrderModel> trackOrder(String orderId) {
    if (_orderStreamControllers.containsKey(orderId)) {
      return _orderStreamControllers[orderId]!.stream;
    }

    final controller = StreamController<OrderModel>.broadcast();
    _orderStreamControllers[orderId] = controller;

    // Initial fetch
    getOrderById(orderId).then((order) {
      if (!controller.isClosed) {
        controller.add(order);
      }
    }).catchError((e) {
      if (!controller.isClosed) {
        controller.addError(e);
      }
    });

    // Subscribe to changes
    final subscription = _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', orderId)
        .listen((data) {
          if (data.isNotEmpty && !controller.isClosed) {
            controller.add(OrderModel.fromJson(data.first));
          }
        });

    controller.onCancel = () {
      subscription.cancel();
      _orderStreamControllers.remove(orderId);
      controller.close();
    };

    return controller.stream;
  }

  void _startOrderTracking(String orderId) {
    trackOrder(orderId);
  }

  void _updateOrderStatus(OrderModel order) {
    if (_orderStreamControllers.containsKey(order.id)) {
      _orderStreamControllers[order.id]!.add(order);
    }
  }

  /// Get fulfillment packages for an order (buyer or seller)
  Future<List<OrderFulfillmentModel>> getOrderFulfillments(String orderId) async {
    try {
      final response = await _client
          .from('order_fulfillments')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: true);

      final List<dynamic> data = response;
      return data
          .whereType<Map<String, dynamic>>()
          .map((json) => OrderFulfillmentModel.fromJson(json))
          .toList();
    } catch (e) {
      logger.e('Error fetching order fulfillments: $e');
      return [];
    }
  }
}
