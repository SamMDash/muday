import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/services/order_service.dart';
import 'package:zemen/core/error/api_exception.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService();
});

final orderProvider = StateNotifierProvider<OrderNotifier, OrderState>((ref) {
  final orderService = ref.watch(orderServiceProvider);
  return OrderNotifier(orderService);
});

class OrderState {
  final List<OrderModel> orders;
  final OrderModel? currentOrder;
  final bool isLoading;
  final String? error;

  const OrderState({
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
    bool clearCurrentOrder = false,
    bool clearError = false,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      currentOrder: clearCurrentOrder ? null : (currentOrder ?? this.currentOrder),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class OrderNotifier extends StateNotifier<OrderState> {
  final OrderService _orderService;
  int _ordersRequestVersion = 0;
  int _detailRequestVersion = 0;
  bool _isCreatingOrder = false;

  OrderNotifier(this._orderService) : super(const OrderState());

  void clearOrders() {
    _ordersRequestVersion++;
    _detailRequestVersion++;
    state = const OrderState();
  }

  Future<void> fetchOrders() async {
    final requestVersion = ++_ordersRequestVersion;
    state = state.copyWith(
      isLoading: true,
      error: null,
      orders: [],
      clearError: true,
    );

    try {
      final orders = await _orderService.getMyOrders();
      if (!mounted || requestVersion != _ordersRequestVersion) return;
      state = state.copyWith(orders: orders, isLoading: false, clearError: true);
    } catch (e) {
      if (!mounted || requestVersion != _ordersRequestVersion) return;
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to fetch orders',
      );
    }
  }

  Future<OrderModel?> getOrderDetails(String orderId) async {
    final requestVersion = ++_detailRequestVersion;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final order = await _orderService.getOrderById(orderId);
      if (!mounted || requestVersion != _detailRequestVersion) return order;
      state = state.copyWith(
        currentOrder: order,
        isLoading: false,
        clearError: true,
      );
      return order;
    } catch (e) {
      if (!mounted || requestVersion != _detailRequestVersion) return null;
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to fetch order details',
      );
      return null;
    }
  }

  Future<OrderModel?> createOrder({
    required List<Map<String, dynamic>> orderItems,
    required String paymentMethod,
    String? shippingAddressId,
  }) async {
    if (_isCreatingOrder) return null;
    _isCreatingOrder = true;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final order = await _orderService.createOrder(
        orderItems: orderItems,
        paymentMethod: paymentMethod,
        shippingAddressId: shippingAddressId,
      );

      if (!mounted) return order;
      state = state.copyWith(
        orders: [order, ...state.orders],
        currentOrder: order,
        isLoading: false,
        clearError: true,
      );
      return order;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : 'Failed to create order',
      );
      return null;
    } finally {
      _isCreatingOrder = false;
    }
  }
}
