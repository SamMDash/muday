import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/order_provider.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
  });

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    
    // Use WidgetsBinding to ensure the provider is not modified during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchOrderDetails();
    });
  }

  Future<void> _fetchOrderDetails() async {
    final orderNotifier = ref.read(orderProvider.notifier);
    await orderNotifier.getOrderDetails(widget.orderId);
  }
  
  @override
  Widget build(BuildContext context) {
    final orderState = ref.watch(orderProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
      ),
      body: orderState.isLoading
        ? const Center(child: CircularProgressIndicator())
        : orderState.error != null
          ? Center(child: Text('Error: ${orderState.error}'))
          : orderState.currentOrder != null
            ? _buildOrderDetails(orderState.currentOrder!)
            : const Center(child: Text('No order details available')),
    );
  }
  
  Widget _buildOrderDetails(dynamic order) {
    // Implement your order details UI here
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order #${order.id}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          // Add more order details here
        ],
      ),
    );
  }
}