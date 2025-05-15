import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:zemen/providers/order_history_provider.dart';
import 'package:zemen/screens/orders/order_details_screen.dart'; // Updated import path
import 'package:zemen/widgets/auth_gate.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart';

class OrderHistoryScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-history';

  const OrderHistoryScreen({super.key});

  @override
  ConsumerState<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends ConsumerState<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
    });
  }

  void _navigateToOrderDetails(int orderId) {
    // Convert timestamp-based ID to a valid MongoDB ObjectId format
    // MongoDB ObjectIds are 24 character hex strings
    final String orderIdStr = orderId.toString();
    final String validObjectId = _convertToValidObjectId(orderIdStr);
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailsScreen(orderId: validObjectId),
      ),
    );
  }
  
  // Convert numeric IDs to a valid ObjectId format
  String _convertToValidObjectId(String numericId) {
    // If ID is already 24 characters, just return it
    if (numericId.length == 24) {
      return numericId;
    }
    
    // Convert to hex to match MongoDB ObjectId format
    // MongoDB ObjectIds are 24 character hex strings
    final String hexId = int.parse(numericId).toRadixString(16).padLeft(24, '0');
    return hexId;
  }

  @override
  Widget build(BuildContext context) {
    return AuthGate(
      message: 'Please login or create an account to view your order history',
      child: _buildOrderHistoryScreen(),
    );
  }

  Widget _buildOrderHistoryScreen() {
    final orderHistoryState = ref.watch(orderHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
            },
            tooltip: 'Refresh orders',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          return await ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
        },
        child: orderHistoryState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildOrdersList(orderHistoryState),
      ),
    );
  }

  Widget _buildOrdersList(OrderHistoryState orderHistoryState) {
    if (orderHistoryState.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 60,
            ),
            const SizedBox(height: 16),
            Text(
              orderHistoryState.error ?? 'An error occurred',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final orders = orderHistoryState.orders;

    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 70,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No orders yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your order history will appear here',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                // Use TabsScreen navigation instead of named routes
                TabsScreen.navigateToTab(context, 0);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Start Shopping',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (ctx, i) => _buildOrderItem(orders[i]),
    );
  }

  Widget _buildOrderItem(Order order) {
    // Format date
    DateTime orderDate = DateTime.parse(order.date);
    String formattedDate = DateFormat('MMM d, yyyy').format(orderDate);
    
    // Get item count
    final itemCount = order.items.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: InkWell(
        onTap: () => _navigateToOrderDetails(order.id),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${order.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  _buildStatusBadge('Processing'),
                ],
              ),
              const Divider(height: 24),
              
              // Order info
              Row(
                children: [
                  _buildInfoColumn(
                    'Date',
                    formattedDate,
                  ),
                  const SizedBox(width: 32),
                  _buildInfoColumn(
                    'Items',
                    '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                  ),
                  const SizedBox(width: 32),
                  _buildInfoColumn(
                    'Total',
                    '\$${order.total.toStringAsFixed(2)}',
                    isHighlighted: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // First item preview if available
              if (order.items.isNotEmpty)
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(
                          order.items[0]['image'] ?? 'https://via.placeholder.com/50',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image, size: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.items[0]['name'] ?? 'Product',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (order.items.length > 1)
                            Text(
                              '+ ${order.items.length - 1} more ${order.items.length == 2 ? 'item' : 'items'}',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              
              const SizedBox(height: 16),
              
              // View details button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _navigateToOrderDetails(order.id),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('View Details'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String title, String value, {bool isHighlighted = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            color: isHighlighted ? Theme.of(context).primaryColor : null,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'delivered':
        color = Colors.green;
        break;
      case 'shipped':
        color = Colors.blue;
        break;
      case 'processing':
        color = Colors.orange;
        break;
      case 'cancelled':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}