import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/orders/utils/order_history_cache_key.dart';
import 'package:zemen/features/orders/services/order_service.dart';

class Order {
  final String id;
  final String date;
  final double total;
  final String currency;
  final List<Map<String, dynamic>> items;
  final String? status; // Added status field

  Order({
    required this.id,
    required this.date,
    required this.total,
    this.currency = 'ETB',
    required this.items,
    this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'total': total,
      'currency': currency,
      'items': items,
      'status': status,
    };
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      date: json['date'],
      total: (json['total'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'ETB').toString().toUpperCase(),
      items: List<Map<String, dynamic>>.from(json['items']),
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

final orderHistoryProvider =
    StateNotifierProvider<OrderHistoryNotifier, OrderHistoryState>((ref) {
      return OrderHistoryNotifier();
    });

class OrderHistoryNotifier extends StateNotifier<OrderHistoryState> {
  final Connectivity _connectivity = Connectivity();
  String? _cacheUserId;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  int _requestGeneration = 0;

  String? get _currentUserId => Supabase.instance.client.auth.currentUser?.id;
  String? get _currentCacheKey {
    final userId = _currentUserId;
    return userId == null ? null : OrderHistoryCacheKey.forUser(userId);
  }

  OrderHistoryNotifier() : super(OrderHistoryState()) {
    // Check connectivity when initialized
    _checkConnectivity();

    // Subscribe to connectivity changes
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((results) {
      final isOffline =
          results.contains(ConnectivityResult.none) || results.isEmpty;
      if (!mounted) return;
      state = state.copyWith(isOffline: isOffline);

      // If we're back online and haven't fetched in a while, refresh
      if (!isOffline && _shouldRefresh()) {
        fetchOrderHistory();
      }
    });
  }

  @override
  void dispose() {
    _requestGeneration++;
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      final isOffline =
          results.contains(ConnectivityResult.none) || results.isEmpty;
      state = state.copyWith(isOffline: isOffline);
    } catch (e) {
      // Silently handle connectivity check errors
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
    final userId = _currentUserId;
    if (userId == null) {
      _requestGeneration++;
      _cacheUserId = null;
      state = OrderHistoryState(
        isOffline: state.isOffline,
        error: 'Sign in to view your orders.',
      );
      return;
    }
    if (_cacheUserId != userId) {
      _requestGeneration++;
      _cacheUserId = userId;
      state = OrderHistoryState(isOffline: state.isOffline);
    }
    if (state.isLoading) return;
    final requestGeneration = ++_requestGeneration;

    state = state.copyWith(isLoading: true, error: null);

    try {
      if (!state.isOffline) {
        await fetchFromApi(userId: userId, requestGeneration: requestGeneration);
      } else {
        await _loadFromLocalStorage(
          userId: userId,
          requestGeneration: requestGeneration,
        );
      }
    } catch (e) {
      if (!_isCurrentRequest(userId, requestGeneration)) return;
      await _loadFromLocalStorage(
        userId: userId,
        requestGeneration: requestGeneration,
      );
    }
  }

  bool _isCurrentRequest(String userId, int requestGeneration) {
    return mounted &&
        requestGeneration == _requestGeneration &&
        userId == _currentUserId;
  }

  Future<void> fetchFromApi({
    required String userId,
    required int requestGeneration,
  }) async {
    final supabaseOrders = await OrderService().getMyOrders();
    if (!_isCurrentRequest(userId, requestGeneration)) return;
    final orders =
        supabaseOrders
            .map(
              (order) => Order(
                id: order.id,
                date: order.createdAt.toIso8601String(),
                total: order.totalPrice,
                currency: order.currency,
                items: order.orderItems.map((item) => item.toJson()).toList(),
                status: order.status,
              ),
            )
            .toList();

    state = state.copyWith(
      orders: orders,
      isLoading: false,
      lastFetched: DateTime.now(),
      error: null,
    );
    await _saveToLocalStorage(orders, userId: userId);
  }

  Future<void> _loadFromLocalStorage({
    required String userId,
    required int requestGeneration,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = OrderHistoryCacheKey.forUser(userId);
      final orderHistory = prefs.getString(cacheKey);

      if (!_isCurrentRequest(userId, requestGeneration)) return;
      if (orderHistory != null) {
        final List<dynamic> decodedOrders = jsonDecode(orderHistory);
        final orders =
            decodedOrders.map((order) => Order.fromJson(order)).toList();
        state = state.copyWith(
          orders: orders,
          isLoading: false,
          error:
              state.isOffline ? 'You are offline. Showing saved orders.' : null,
        );
      } else {
        state = state.copyWith(
          orders: [],
          isLoading: false,
          error:
              state.isOffline
                  ? 'You are offline. No saved orders found.'
                  : null,
        );
      }
    } catch (e) {
      if (!_isCurrentRequest(userId, requestGeneration)) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load order history',
      );
    }
  }

  Future<void> _saveToLocalStorage(
    List<Order> orders, {
    required String userId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderHistory = jsonEncode(
        orders.map((order) => order.toJson()).toList(),
      );
      if (userId != _currentUserId) return;
      final cacheKey = OrderHistoryCacheKey.forUser(userId);
      await prefs.setString(cacheKey, orderHistory);
    } catch (e) {
      // Silently handle storage errors
    }
  }

  Future<void> addOrder(Order order) async {
    final updatedOrders = [...state.orders, order];
    state = state.copyWith(orders: updatedOrders);
    final userId = _currentUserId;
    if (userId != null) {
      await _saveToLocalStorage(updatedOrders, userId: userId);
    }
  }

  Future<void> clearOrderHistory() async {
    state = state.copyWith(orders: []);

    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = _currentCacheKey;
      if (cacheKey != null) await prefs.remove(cacheKey);
    } catch (e) {
      // Silently handle clear errors
    }
  }

  Future<void> removeOrder(String orderId) async {
    final updatedOrders = [...state.orders];
    updatedOrders.removeWhere((order) => order.id == orderId);
    state = state.copyWith(orders: updatedOrders);
    final userId = _currentUserId;
    if (userId != null) {
      await _saveToLocalStorage(updatedOrders, userId: userId);
    }
  }

  // Get a specific order by its Supabase UUID.
  Order? getOrderById(String orderId) {
    try {
      return state.orders.firstWhere((order) => order.id == orderId);
    } catch (e) {
      return null;
    }
  }
}
