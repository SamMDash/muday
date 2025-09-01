import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_tracking_screen.dart';
import 'package:zemen/features/orders/presentation/screens/order_cancellation_screen.dart';
import 'package:zemen/features/orders/presentation/screens/order_return_screen.dart';
import 'package:zemen/features/orders/services/invoice_service.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:intl/intl.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import 'dart:math' as math;

class OrderDetailsScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-details';
  final String orderId;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
  });

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _isLoading = true;
  OrderModel? _order;
  String? _errorMessage;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _fetchOrderDetails();
  }

  Future<void> _fetchOrderDetails() async {
    if (_isRefreshing) {
      // Prevent multiple simultaneous refreshes
      return;
    }

    setState(() {
      _isLoading = !_isRefreshing; // Don't show full loading spinner during refresh
      _isRefreshing = true;
      _errorMessage = null;
    });

    try {
      final order = await ref.read(orderProvider.notifier).getOrderDetails(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.toString();
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _shareOrderDetails() async {
    if (_order == null) return;
    
    final orderDate = DateFormat.yMMMd().format(_order!.createdAt);
    final orderTotal = _order!.totalPrice.toStringAsFixed(2);
    final orderStatus = _order!.status.toUpperCase();
    
    final shareText = 'Order #${widget.orderId.substring(0, math.min(8, widget.orderId.length))}'
        '\nDate: $orderDate'
        '\nStatus: $orderStatus'
        '\nTotal: \$$orderTotal'
        '\n\nThank you for shopping with Zemen!';
        
    await Share.share(shareText, subject: 'Order Details');
  }

  @override
  Widget build(BuildContext context) {
    // Create a more meaningful title that includes the order ID/number
    final String displayId = widget.orderId.substring(0, math.min(8, widget.orderId.length)).toUpperCase();
    final String title = 'Order #$displayId';
        
    return Scaffold(
      appBar: CustomAppBar(
        title: title,
        actions: [
          if (_order != null)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Share Order',
              onPressed: _shareOrderDetails,
            ),
          if (_order != null && !_order!.isDelivered)
            IconButton(
              icon: _isRefreshing 
                ? const SizedBox(
                    width: 20, 
                    height: 20, 
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  )
                : const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: _isRefreshing ? null : _fetchOrderDetails,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorView()
              : _order != null
                  ? _buildOrderDetails()
                  : _buildOrderNotFoundView(),
      bottomNavigationBar: _order != null ? _buildBottomBar() : null,
    );
  }

  Widget _buildErrorView() {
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Error: $_errorMessage',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _fetchOrderDetails,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetails() {
    return RefreshIndicator(
      onRefresh: _fetchOrderDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildOrderHeader(),
            const SizedBox(height: 16),
            _buildOrderStatus(),
            const SizedBox(height: 24),
            _buildOrderItems(),
            const SizedBox(height: 24),
            _buildShippingInfo(),
            const SizedBox(height: 24),
            _buildPaymentInfo(),
            const SizedBox(height: 24),
            _buildOrderSummary(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderHeader() {
    final formattedDate = DateFormat.yMMMd().format(_order!.createdAt);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order ID',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        widget.orderId,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(_order!.status).withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _getStatusColor(_order!.status)),
                  ),
                  child: Text(
                    _order!.status.toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(_order!.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Date Placed',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(formattedDate),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Items',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${_order!.orderItems.length}'),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${_order!.totalPrice.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderStatus() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildTimeline(),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline() {
    return Column(
      children: [
        _buildTimelineTile(
          title: 'Order Placed',
          subtitle: DateFormat.yMMMd().add_jm().format(_order!.createdAt),
          isFirst: true,
          isComplete: true,
          icon: Icons.shopping_bag_outlined,
        ),
        _buildTimelineTile(
          title: 'Payment Confirmed',
          subtitle: _order!.isPaid
              ? DateFormat.yMMMd().add_jm().format(_order!.paidAt!)
              : 'Pending',
          isComplete: _order!.isPaid,
          icon: Icons.payment,
        ),
        _buildTimelineTile(
          title: 'Processing',
          subtitle: _order!.isPaid ? 'Your order is being processed' : 'Waiting for payment',
          isComplete: _order!.isPaid,
          icon: Icons.inventory_2_outlined,
        ),
        _buildTimelineTile(
          title: 'Shipped',
          subtitle: _order!.trackingNumber != null
              ? 'Tracking: ${_order!.trackingNumber}'
              : _order!.isPaid ? 'Preparing for shipment' : 'Waiting for processing',
          isComplete: _order!.trackingNumber != null,
          icon: Icons.local_shipping_outlined,
        ),
        _buildTimelineTile(
          title: 'Delivered',
          subtitle: _order!.isDelivered
              ? DateFormat.yMMMd().add_jm().format(_order!.deliveredAt!)
              : 'Estimated delivery in 3-5 days',
          isLast: true,
          isComplete: _order!.isDelivered,
          icon: Icons.check_circle_outline,
        ),
      ],
    );
  }

  Widget _buildTimelineTile({
    required String title,
    required String subtitle,
    required IconData icon,
    bool isFirst = false,
    bool isLast = false,
    bool isComplete = false,
  }) {
    final textColor = isComplete ? Colors.black : Colors.grey;

    return TimelineTile(
      alignment: TimelineAlign.start,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 30,
        height: 30,
        indicator: Container(
          decoration: BoxDecoration(
            color: isComplete ? Colors.green : Colors.grey.shade200,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: isComplete ? Colors.white : Colors.grey,
            size: 16,
          ),
        ),
      ),
      beforeLineStyle: LineStyle(
        color: isComplete ? Colors.green : Colors.grey.shade300,
      ),
      afterLineStyle: LineStyle(
        color: isComplete && !isLast ? Colors.green : Colors.grey.shade300,
      ),
      endChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: textColor.withAlpha(204), // 0.8 opacity equivalent
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItems() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Items',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _order!.orderItems.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final item = _order!.orderItems[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.image.isNotEmpty
                          ? Image.network(
                              item.image,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey[200],
                                child: const Icon(Icons.image_not_supported),
                              ),
                            )
                          : Container(
                              width: 60,
                              height: 60,
                              color: Colors.grey[200],
                              child: const Icon(Icons.image_not_supported),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Qty: ${item.qty}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '\$${item.price.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total: \$${(item.price * item.qty).toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShippingInfo() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Shipping Information',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_order!.trackingNumber != null)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderTrackingScreen(
                            orderId: widget.orderId,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.location_on, size: 18),
                    label: const Text('Track'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 0),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              title: 'Address',
              value: _order!.shippingAddress.fullAddress,
            ),
            if (_order!.trackingNumber != null) ...[
              const SizedBox(height: 12),
              _buildInfoRow(
                title: 'Tracking Number',
                value: _order!.trackingNumber!,
                isSelectable: true,
              ),
            ],
            if (_order!.deliveredAt != null) ...[
              const SizedBox(height: 12),
              _buildInfoRow(
                title: 'Delivered On',
                value: DateFormat.yMMMd().add_jm().format(_order!.deliveredAt!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentInfo() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Information',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              title: 'Payment Method',
              value: _order!.paymentMethod,
              icon: _getPaymentIcon(_order!.paymentMethod),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              title: 'Payment Status',
              value: _order!.isPaid ? 'Paid' : 'Pending',
              valueColor: _order!.isPaid ? Colors.green : Colors.orange,
              icon: _order!.isPaid ? Icons.check_circle : Icons.pending,
            ),
            if (_order!.isPaid && _order!.paidAt != null) ...[
              const SizedBox(height: 12),
              _buildInfoRow(
                title: 'Paid On',
                value: DateFormat.yMMMd().add_jm().format(_order!.paidAt!),
              ),
            ],
            if (_order!.paymentResult != null) ...[
              const SizedBox(height: 12),
              _buildInfoRow(
                title: 'Transaction ID',
                value: _order!.paymentResult!.id,
                isSelectable: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Summary',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('Items Total', '\$${_calculateItemsTotal().toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            _buildSummaryRow('Tax', '\$${_order!.taxPrice.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Shipping', 
              _order!.shippingPrice > 0
                ? '\$${_order!.shippingPrice.toStringAsFixed(2)}'
                : 'Free',
              valueColor: _order!.shippingPrice > 0 ? null : Colors.green,
            ),
            const Divider(height: 24),
            _buildSummaryRow(
              'Total',
              '\$${_order!.totalPrice.toStringAsFixed(2)}',
              isBold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required String title,
    required String value,
    Color? valueColor,
    bool isSelectable = false,
    IconData? icon,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            title,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: valueColor),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: isSelectable
                    ? SelectableText(
                        value,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: valueColor,
                        ),
                      )
                    : Text(
                        value,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: valueColor,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String title, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: isBold ? Colors.black : Colors.grey[600],
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 16 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: isBold ? 16 : 14,
            color: isBold ? Theme.of(context).primaryColor : valueColor,
          ),
        ),
      ],
    );
  }

  IconData _getPaymentIcon(String method) {
    final methodLower = method.toLowerCase();
    if (methodLower.contains('card') || methodLower.contains('credit')) {
      return Icons.credit_card;
    } else if (methodLower.contains('paypal')) {
      return Icons.paypal;
    } else if (methodLower.contains('apple')) {
      return Icons.apple;
    } else if (methodLower.contains('google')) {
      return Icons.g_mobiledata;
    } else if (methodLower.contains('cash')) {
      return Icons.money;
    }
    return Icons.payment;
  }

  double _calculateItemsTotal() {
    return _order!.orderItems.fold(
      0,
      (sum, item) => sum + (item.price * item.qty),
    );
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

  Widget _buildBottomBar() {
    // Don't show action buttons for delivered orders
    if (_order!.isDelivered) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13), // 0.05 opacity equivalent
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Action buttons row
          Row(
            children: [
              if (_order!.trackingNumber != null)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderTrackingScreen(
                            orderId: widget.orderId,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.location_on),
                    label: const Text('Track Package'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              if (!_order!.isPaid)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // Use Navigator to go to payment screen
                      final result = await Navigator.of(context).pushNamed(
                        '/payment',
                        arguments: {
                          'amount': _order!.totalPrice,
                          'orderId': widget.orderId,
                        },
                      );
                      
                      if (result == true && mounted) {
                        // Payment was successful, refresh order details
                        _fetchOrderDetails();
                      }
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('Pay Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              if (_order!.isPaid && _order!.trackingNumber == null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _fetchOrderDetails,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Check Status'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
            ],
          ),
          
          // Additional actions row
          if (_hasAdditionalActions())
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  // Download Invoice
                  if (_order!.isPaid)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _downloadInvoice,
                        icon: const Icon(Icons.download),
                        label: const Text('Invoice'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                  
                  if (_order!.isPaid && (_order!.canBeCancelled || _order!.canBeReturned))
                    const SizedBox(width: 8),
                  
                  // Cancel Order
                  if (_order!.canBeCancelled)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _cancelOrder,
                        icon: const Icon(Icons.cancel),
                        label: const Text('Cancel'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                  
                  // Return Order
                  if (_order!.canBeReturned)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _returnOrder,
                        icon: const Icon(Icons.keyboard_return),
                        label: const Text('Return'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange,
                          side: const BorderSide(color: Colors.orange),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderNotFoundView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.search_off,
            color: Colors.grey,
            size: 60,
          ),
          const SizedBox(height: 16),
          const Text(
            'Order not found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'We couldn\'t find this order in our system.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _fetchOrderDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
  
  // Check if there are additional actions to show
  bool _hasAdditionalActions() {
    return _order!.isPaid || _order!.canBeCancelled || _order!.canBeReturned;
  }
  
  // Download invoice
  Future<void> _downloadInvoice() async {
    try {
      final invoiceService = InvoiceService();
      final file = await invoiceService.generateInvoice(_order!);
      
      // Open the generated PDF
      await OpenFile.open(file.path);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice saved to ${file.path}'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () {
                Share.shareXFiles([XFile(file.path)]);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate invoice: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  // Cancel order
  Future<void> _cancelOrder() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderCancellationScreen(order: _order!),
      ),
    );
    
    if (result == true) {
      _fetchOrderDetails(); // Refresh order details
    }
  }
  
  // Return order
  Future<void> _returnOrder() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderReturnScreen(order: _order!),
      ),
    );
    
    if (result == true) {
      _fetchOrderDetails(); // Refresh order details
    }
  }
}