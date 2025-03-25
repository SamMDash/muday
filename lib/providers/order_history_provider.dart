import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Order {
  final int id;
  final String date;
  final double total;
  final List<Map<String, dynamic>> items;

  Order({
    required this.id,
    required this.date,
    required this.total,
    required this.items,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'total': total,
      'items': items,
    };
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'],
      date: json['date'],
      total: json['total'],
      items: List<Map<String, dynamic>>.from(json['items']),
    );
  }
}

class OrderHistoryProvider extends ChangeNotifier {
  List<Order> _orders = [];

  List<Order> get orders => _orders;

  OrderHistoryProvider() {
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final orderHistory = prefs.getString('orderHistory');
    if (orderHistory != null) {
      final List<dynamic> decodedOrders = jsonDecode(orderHistory);
      _orders = decodedOrders.map((order) => Order.fromJson(order)).toList();
      notifyListeners();
    }
  }

  Future<void> addOrder(Order order) async {
    _orders.add(order);
    await _saveOrders();
    notifyListeners();
  }

  Future<void> clearOrderHistory() async {
    _orders.clear();
    await _saveOrders();
    notifyListeners();
  }

  Future<void> removeOrder(int orderId) async {
    _orders.removeWhere((order) => order.id == orderId);
    await _saveOrders();
    notifyListeners();
  }

  Future<void> _saveOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final orderHistory = jsonEncode(_orders.map((order) => order.toJson()).toList());
    await prefs.setString('orderHistory', orderHistory);
  }
}

final orderHistoryProvider = ChangeNotifierProvider<OrderHistoryProvider>((ref) => OrderHistoryProvider());