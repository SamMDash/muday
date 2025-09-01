import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/services/order_service.dart';
import 'package:zemen/features/orders/services/order_notification_service.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// Define a provider for the OrderService
final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService();
});

// Define the order provider using StateNotifier
final orderProvider = StateNotifierProvider<OrderNotifier, OrderState>((ref) {
  final orderService = ref.watch(orderServiceProvider);
  return OrderNotifier(orderService);
});

class OrderState {
  final List<OrderModel> orders;
  final OrderModel? currentOrder;
  final bool isLoading;
  final String? error;

  OrderState({
    this.orders = const [],
    this.currentOrder,
    this.isLoading = false,
    this.error,
  });

  OrderState copyWith({
    List<OrderModel>? orders,
    OrderModel? currentOrder,
    bool? isLoading,
    String? error,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      currentOrder: currentOrder ?? this.currentOrder,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class OrderNotifier extends StateNotifier<OrderState> {
  final OrderService _orderService;
  final OrderNotificationService _notificationService = OrderNotificationService();
  List<OrderModel> _localOrders = [];

  OrderNotifier(this._orderService) : super(OrderState()) {
    _loadLocalOrders();
    _initializeNotifications();
  }

  // Initialize notification service
  Future<void> _initializeNotifications() async {
    await _notificationService.initialize();
  }
  
  // Subscribe to order notifications for a user
  Future<void> subscribeToOrderNotifications(String userId) async {
    await _notificationService.subscribeToOrderUpdates(userId);
  }
  
  // Unsubscribe from order notifications
  Future<void> unsubscribeFromOrderNotifications(String userId) async {
    await _notificationService.unsubscribeFromOrderUpdates(userId);
  }

  // Clear orders when user changes
  void clearOrders() {
    state = OrderState();
    _localOrders = [];
  }

  // Fetch all orders
  Future<void> fetchOrders() async {
    // Always reset state first to ensure we're getting fresh data for the current user
    state = state.copyWith(isLoading: true, error: null, orders: []);
    
    try {
      final orders = await _orderService.getMyOrders();
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to fetch orders',
      );
    }
  }

  // Get order details
  Future<OrderModel?> getOrderDetails(String orderId) async {
    // Using Future.microtask to ensure state is modified after the widget tree is built
    OrderModel? result;
    
    try {
      // Set loading state outside of microtask
      Future.microtask(() {
        state = state.copyWith(isLoading: true, error: null);
      });
      
      // Fetch the order data
      final order = await _orderService.getOrderById(orderId);
      
      // Update state after fetching
      Future.microtask(() {
        state = state.copyWith(
          currentOrder: order,
          isLoading: false,
        );
      });
      
      result = order;
    } catch (e) {
      // Handle error
      Future.microtask(() {
        state = state.copyWith(
          isLoading: false,
          error: e is ApiException ? e.message : 'Failed to fetch order details',
        );
      });
    }
    
    return result;
  }

  // Create a new order
  Future<OrderModel?> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
    required double taxPrice,
    required double shippingPrice,
    required double totalPrice,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final order = await _orderService.createOrder(
        orderItems: orderItems,
        shippingAddress: shippingAddress,
        paymentMethod: paymentMethod,
        taxPrice: taxPrice,
        shippingPrice: shippingPrice,
        totalPrice: totalPrice,
      );
      
      // Add to orders list
      state = state.copyWith(
        orders: [order, ...state.orders],
        currentOrder: order,
        isLoading: false,
      );
      
      // Save to local history
      await addToLocalOrderHistory(order);
      
      // Send order placed notification
      await _notificationService.notifyOrderPlaced(order);
      
      return order;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to create order',
      );
      return null;
    }
  }

  // Create order (alias to placeOrder for backward compatibility)
  Future<OrderModel?> placeOrder({
    required List<Map<String, dynamic>> orderItems,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
    required double taxPrice,
    required double shippingPrice,
    required double totalPrice,
  }) {
    // Simply call the existing createOrder method
    return createOrder(
      orderItems: orderItems,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      taxPrice: taxPrice,
      shippingPrice: shippingPrice,
      totalPrice: totalPrice,
    );
  }

  // Update order to paid status
  Future<bool> updateOrderToPaid(String orderId, Map<String, dynamic> paymentResult) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final updatedOrder = await _orderService.updateOrderToPaid(orderId, paymentResult);
      
      // Update current order if it's the same one
      if (state.currentOrder != null && state.currentOrder!.id == orderId) {
        state = state.copyWith(currentOrder: updatedOrder);
      }
      
      // Update order in the list
      final updatedOrders = state.orders.map((order) {
        if (order.id == orderId) {
          return updatedOrder;
        }
        return order;
      }).toList();
      
      state = state.copyWith(orders: updatedOrders, isLoading: false);
      
      // Update in local history
      await updateLocalOrder(updatedOrder);
      
      // Send order confirmed notification
      await _notificationService.notifyOrderConfirmed(updatedOrder);
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to update payment status',
      );
      return false;
    }
  }

  // Load local orders from SharedPreferences
  Future<void> _loadLocalOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderHistory = prefs.getString('orderHistory');
      if (orderHistory != null) {
        final List<dynamic> decodedOrders = jsonDecode(orderHistory);
        _localOrders = decodedOrders.map((orderJson) {
          return OrderModel.fromJson(orderJson);
        }).toList();
      }
    } catch (e) {
      // Handle error silently
    }
  }
  
  // Add an order to local history
  Future<void> addToLocalOrderHistory(OrderModel order) async {
    // Only add if not already present
    if (!_localOrders.any((localOrder) => localOrder.id == order.id)) {
      _localOrders.add(order);
      await _saveLocalOrders();
    }
  }
  
  // Update an order in local history
  Future<void> updateLocalOrder(OrderModel updatedOrder) async {
    int index = _localOrders.indexWhere((order) => order.id == updatedOrder.id);
    if (index >= 0) {
      _localOrders[index] = updatedOrder;
      await _saveLocalOrders();
    } else {
      // If not found, add it
      await addToLocalOrderHistory(updatedOrder);
    }
  }

  // Save local orders to SharedPreferences
  Future<void> _saveLocalOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderHistory = jsonEncode(_localOrders.map((order) => order.toJson()).toList());
      await prefs.setString('orderHistory', orderHistory);
    } catch (e) {
      // Handle error silently
    }
  }
  
  // Cancel an order
  Future<bool> cancelOrder(String orderId, String reason) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final cancelledOrder = await _orderService.cancelOrder(orderId, reason);
      
      // Update current order if it's the same one
      if (state.currentOrder != null && state.currentOrder!.id == orderId) {
        state = state.copyWith(currentOrder: cancelledOrder);
      }
      
      // Update order in the orders list
      final updatedOrders = state.orders.map((order) {
        return order.id == orderId ? cancelledOrder : order;
      }).toList();
      
      state = state.copyWith(
        orders: updatedOrders,
        isLoading: false,
      );
      
      // Update local storage
      await updateLocalOrder(cancelledOrder);
      
      // Send cancellation notification
      await _notificationService.notifyOrderCancelled(cancelledOrder);
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to cancel order',
      );
      return false;
    }
  }
  
  // Request return for an order
  Future<bool> requestReturn(String orderId, String reason) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final returnOrder = await _orderService.requestReturn(orderId, reason);
      
      // Update current order if it's the same one
      if (state.currentOrder != null && state.currentOrder!.id == orderId) {
        state = state.copyWith(currentOrder: returnOrder);
      }
      
      // Update order in the orders list
      final updatedOrders = state.orders.map((order) {
        return order.id == orderId ? returnOrder : order;
      }).toList();
      
      state = state.copyWith(
        orders: updatedOrders,
        isLoading: false,
      );
      
      // Update local storage
      await updateLocalOrder(returnOrder);
      
      // Send return request notification
      await _notificationService.notifyReturnRequested(returnOrder);
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to request return',
      );
      return false;
    }
  }
}