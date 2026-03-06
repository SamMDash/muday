import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/features/orders/presentation/providers/order_history_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

class OrderHistoryScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-history';

  const OrderHistoryScreen({super.key});

  @override
  ConsumerState<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends ConsumerState<OrderHistoryScreen> {
  bool _isInitialLoad = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orderHistoryProvider.notifier).fetchOrderHistory().then((_) {
        if (mounted) {
          setState(() {
            _isInitialLoad = false;
          });
        }
      });
    });
  }

  void _navigateToOrderDetails(Order order) {
    // Use the original MongoDB ObjectId for navigation
    final String orderIdString = order.originalId;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailsScreen(orderId: orderIdString),
      ),
    );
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
    final isLoading = orderHistoryState.isLoading || _isInitialLoad;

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
            onPressed:
                isLoading
                    ? null
                    : () {
                      ref
                          .read(orderHistoryProvider.notifier)
                          .fetchOrderHistory();
                    },
            tooltip: 'Refresh orders',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          return await ref
              .read(orderHistoryProvider.notifier)
              .fetchOrderHistory();
        },
        child:
            isLoading
                ? _buildLoadingShimmer()
                : _buildOrdersList(orderHistoryState),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5, // Show 5 shimmer placeholders
      itemBuilder:
          (ctx, i) => Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              height: 200,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
    );
  }

  Widget _buildOrdersList(OrderHistoryState orderHistoryState) {
    if (orderHistoryState.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                orderHistoryState.error ?? 'An error occurred',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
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
            ElevatedButton.icon(
              onPressed: () {
                // Use TabsScreen navigation instead of named routes
                TabsScreen.navigateToTab(context, 0);
              },
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('Start Shopping'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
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

    // Determine the order status
    final statusName = _getOrderStatusName(order);
    final statusColor = _getStatusColor(statusName);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _navigateToOrderDetails(order),
        borderRadius: BorderRadius.circular(12),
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
                    'Order #${order.id.toString().substring(0, 6).toUpperCase()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  _buildStatusBadge(statusName, statusColor),
                ],
              ),
              const Divider(height: 24),

              // Order info
              Row(
                children: [
                  _buildInfoColumn(
                    'Date',
                    formattedDate,
                    icon: Icons.calendar_today,
                  ),
                  const SizedBox(width: 24),
                  _buildInfoColumn(
                    'Items',
                    '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                    icon: Icons.shopping_basket,
                  ),
                  const SizedBox(width: 24),
                  _buildInfoColumn(
                    'Total',
                    PriceDisplay(
                      order.total,
                      sourceCurrency: 'USD',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    isHighlighted: true,
                    icon: Icons.receipt,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // First item preview if available
              if (order.items.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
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
                            normalizeImageUrlForDisplay(
                              order.items[0]['image'] ??
                                  'https://images.pexels.com/photos/906150/pexels-photo-906150.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                            ),
                            fit: BoxFit.cover,
                            errorBuilder:
                                (_, _, _) => const Icon(Icons.image, size: 24),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (order.items.length > 1)
                              Text(
                                '+ ${order.items.length - 1} more ${order.items.length == 2 ? 'item' : 'items'}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // View details button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _navigateToOrderDetails(order),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('View Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        ).primaryColor.withAlpha((0.5 * 255).toInt()),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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

  Widget _buildInfoColumn(
    String title,
    dynamic value, {
    bool isHighlighted = false,
    IconData? icon,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
              ],
              Text(
                title,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (value is Widget)
            value
          else
            Text(
              value as String,
              style: TextStyle(
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                color: isHighlighted ? Theme.of(context).primaryColor : null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

  String _getOrderStatusName(Order order) {
    // Here you would determine the status based on order properties
    // For now, we'll return a placeholder
    if (order.items.isEmpty) return 'Empty';

    // Try to extract status from data
    if (order.items[0].containsKey('status')) {
      return order.items[0]['status'] ?? 'Processing';
    }

    // Default value
    return 'Processing';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'shipped':
        return Colors.blue;
      case 'processing':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
