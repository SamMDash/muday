import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/order_provider.dart';

class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderState = ref.watch(orderProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Orders'),
      ),
      body: orderState.isLoading
          ? Center(child: CircularProgressIndicator())
          : orderState.error != null
              ? Center(child: Text('Error: ${orderState.error}'))
              : ListView.builder(
                  itemCount: orderState.orders.length,
                  itemBuilder: (context, index) {
                    final order = orderState.orders[index];
                    return ListTile(
                      title: Text('Order ID: ${order.id}'),
                      subtitle: Text('Status: ${order.status}\nDate: ${order.createdAt.toLocal()}'),
                      trailing: Text('Total: \n${order.totalPrice.toStringAsFixed(2)}'),
                    );
                  },
                ),
    );
  }
}