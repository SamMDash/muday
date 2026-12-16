import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/services/order_service.dart';
import 'package:zemen/core/error/api_exception.dart';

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
  List<OrderModel> _localOrders = [];

  OrderNotifier(this._orderService) : super(OrderState());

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
        state = state.copyWith(currentOrder: order, isLoading: false);
      });

      result = order;
    } catch (e) {
      // Handle error
      Future.microtask(() {
        state = state.copyWith(
          isLoading: false,
          error:
              e is ApiException ? e.message : 'Failed to fetch order details',
        );
      });
    }

    return result;
  }

  // Create a new order through the server-validated inventory transaction.
  Future<OrderModel?> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required String paymentMethod,
    String? shippingAddressId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final order = await _orderService.createOrder(
        orderItems: orderItems,
        paymentMethod: paymentMethod,
        shippingAddressId: shippingAddressId,
      );

      state = state.copyWith(
        orders: [order, ...state.orders],
        currentOrder: order,
        isLoading: false,
      );

      return order;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to create order',
      );
      return null;
    }
  }

}
