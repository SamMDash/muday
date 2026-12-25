import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/features/orders/utils/order_history_cache_key.dart';
import 'package:zemen/features/orders/services/order_service.dart';

class Order {
  final String id;
  final String date;
  final double total;
  final String currency;
  final List<Map<String, dynamic>> items;
  final String? status;

  Order({
    required this.id,
    required this.date,
    required this.total,
    this.currency = 'ETB',
    required this.items,
    this.status,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'total': total,
        'currency': currency,
        'items': items,
        'status': status,
      };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id']?.toString() ?? '',
        date: json['date']?.toString() ?? '',
        total: (json['total'] as num?)?.toDouble() ?? 0,
        currency: (json['currency'] ?? 'ETB').toString().toUpperCase(),
        items: (json['items'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList(),
        status: json['status']?.toString(),
      );
}

class OrderHistoryState {
  final List<Order> orders;
  final bool isLoading;
  final String? error;
  final DateTime? lastFetched;

  /// Retained for compatibility with existing consumers. Network state is
  /// deliberately not surfaced as an offline-mode UI.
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
  }) =>
      OrderHistoryState(
        orders: orders ?? this.orders,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        lastFetched: lastFetched ?? this.lastFetched,
        isOffline: isOffline ?? this.isOffline,
      );
}

final orderHistoryProvider =
    StateNotifierProvider<OrderHistoryNotifier, OrderHistoryState>((ref) {
  return OrderHistoryNotifier();
});

class OrderHistoryNotifier extends StateNotifier<OrderHistoryState> {
  static final LocalEntityStore _store = LocalEntityStore();
  static const String _entityType = 'order';
  final SupabaseClient _client = Supabase.instance.client;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<LocalEntity>>? _localOrdersSubscription;
  String? _cacheUserId;
  int _requestGeneration = 0;

  String? get _currentUserId =>
      _client.auth.currentSession == null ? null : _client.auth.currentUser?.id;

  OrderHistoryNotifier() : super(OrderHistoryState()) {
    _cacheUserId = _currentUserId;
    _authSubscription = _client.auth.onAuthStateChange.listen((event) {
      final nextUserId = event.session?.user.id;
      if (nextUserId == _cacheUserId) return;
      _requestGeneration++;
      _cacheUserId = nextUserId;
      state = OrderHistoryState();
      _localOrdersSubscription?.cancel();
      _localOrdersSubscription = null;
      if (nextUserId != null) {
        _startLocalOrderWatch(nextUserId);
        unawaited(fetchOrderHistory());
      }
    });
    if (_cacheUserId != null) {
      _startLocalOrderWatch(_cacheUserId!);
      unawaited(fetchOrderHistory());
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    _authSubscription?.cancel();
    _localOrdersSubscription?.cancel();
    super.dispose();
  }

  void _startLocalOrderWatch(String userId) {
    _localOrdersSubscription?.cancel();
    _localOrdersSubscription = _store.watch(_entityType).listen((rows) {
      if (!mounted ||
          _currentUserId != userId ||
          _cacheUserId != userId) {
        return;
      }
      final orders = rows
          .map((row) => Order.fromJson(row.payload))
          .toList(growable: false);
      state = state.copyWith(orders: orders, error: null);
    });
  }

  bool _isCurrentRequest(String userId, int generation) =>
      mounted &&
      generation == _requestGeneration &&
      _currentUserId == userId;

  Future<void> fetchOrderHistory() async {
    final userId = _currentUserId;
    if (userId == null) {
      _requestGeneration++;
      _cacheUserId = null;
      state = OrderHistoryState(error: 'Sign in to view your orders.');
      return;
    }
    if (_cacheUserId != userId) {
      _requestGeneration++;
      _cacheUserId = userId;
      state = OrderHistoryState();
    }
    final generation = ++_requestGeneration;
    state = state.copyWith(isLoading: true, error: null);

    // Hydrate from SQLite first. The remote request is reconciliation only.
    await _loadFromLocalStorage(userId: userId, generation: generation);
    if (!_isCurrentRequest(userId, generation)) return;

    try {
      final remoteOrders = await OrderService().getMyOrders();
      if (!_isCurrentRequest(userId, generation)) return;
      final orders = remoteOrders
          .map((order) => Order(
                id: order.id,
                date: order.createdAt.toIso8601String(),
                total: order.totalPrice,
                currency: order.currency,
                items: order.orderItems.map((item) => item.toJson()).toList(),
                status: order.status,
              ))
          .toList();
      await _saveToLocalStorage(orders, userId: userId);
      if (!_isCurrentRequest(userId, generation)) return;
      state = state.copyWith(
        orders: orders,
        isLoading: false,
        lastFetched: DateTime.now(),
        error: null,
      );
    } catch (_) {
      if (!_isCurrentRequest(userId, generation)) return;
      state = state.copyWith(
        isLoading: false,
        error: state.orders.isEmpty ? 'Orders are unavailable right now.' : null,
      );
    }
  }

  Future<void> _loadFromLocalStorage({
    required String userId,
    required int generation,
  }) async {
    try {
      var rows = await _store.getAll(_entityType, expectedUserId: userId);
      if (!_isCurrentRequest(userId, generation)) return;

      // Import the old account-scoped order history once, then remove the
      // duplicate SharedPreferences copy after SQLite has committed it.
      if (rows.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final key = OrderHistoryCacheKey.forUser(userId);
        final legacy = prefs.getString(key);
        if (legacy != null && _isCurrentRequest(userId, generation)) {
          final decoded = jsonDecode(legacy) as List<dynamic>;
          final orders = decoded
              .map((value) => Order.fromJson(
                    Map<String, dynamic>.from(value as Map),
                  ))
              .toList();
          await _saveToLocalStorage(orders, userId: userId);
          if (_isCurrentRequest(userId, generation)) {
            await prefs.remove(key);
          }
          rows = await _store.getAll(_entityType, expectedUserId: userId);
        }
      }

      if (!_isCurrentRequest(userId, generation)) return;
      final orders = rows
          .map((row) => Order.fromJson(row.payload))
          .toList(growable: false);
      state = state.copyWith(
        orders: orders,
        isLoading: true,
        error: null,
      );
    } catch (_) {
      if (!_isCurrentRequest(userId, generation)) return;
      state = state.copyWith(orders: const [], error: null);
    }
  }

  Future<void> _saveToLocalStorage(
    List<Order> orders, {
    required String userId,
  }) async {
    if (_currentUserId != userId) return;
    final records = <String, Map<String, dynamic>>{};
    for (final order in orders) {
      if (order.id.isNotEmpty) records[order.id] = order.toJson();
    }
    await _store.replaceSnapshot(entityType: _entityType, records: records, expectedUserId: userId);
  }

  Future<void> addOrder(Order order) async {
    final userId = _currentUserId;
    if (userId == null) return;
    final updated = [...state.orders, order];
    state = state.copyWith(orders: updated);
    await _saveToLocalStorage(updated, userId: userId);
  }

  Future<void> clearOrderHistory() async {
    final userId = _currentUserId;
    state = state.copyWith(orders: []);
    if (userId == null) return;
    await _store.replaceSnapshot(
      entityType: _entityType,
      records: const {},
      expectedUserId: userId,
    );
  }

  Future<void> removeOrder(String orderId) async {
    final userId = _currentUserId;
    if (userId == null) return;
    final updated = state.orders.where((order) => order.id != orderId).toList();
    state = state.copyWith(orders: updated);
    await _saveToLocalStorage(updated, userId: userId);
  }

  Order? getOrderById(String orderId) {
    for (final order in state.orders) {
      if (order.id == orderId) return order;
    }
    return null;
  }
}
