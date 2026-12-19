import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_tracking_screen.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:intl/intl.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'dart:math' as math;
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class OrderDetailsScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-details';
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _isLoading = true;
  OrderModel? _order;
  List<OrderFulfillmentModel> _fulfillments = [];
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
      _isLoading =
          !_isRefreshing; // Don't show full loading spinner during refresh
      _isRefreshing = true;
      _errorMessage = null;
    });

    try {
      final order = await ref
          .read(orderProvider.notifier)
          .getOrderDetails(widget.orderId);
      if (order == null) {
        final message = ref.read(orderProvider).error ??
            'This order could not be found or is not available to your account.';
        throw Exception(message);
      }
      final fulfillments = await ref
          .read(orderServiceProvider)
          .getOrderFulfillments(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _fulfillments = fulfillments;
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

  Future<void> _requestPackageReturn(OrderFulfillmentModel fulfillment) async {
    if (fulfillment.items.isEmpty) return;
    String? productId = fulfillment.items.first.productId;
    int quantity = 1;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Request a return'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: productId,
                decoration: const InputDecoration(labelText: 'Product'),
                items: fulfillment.items.where((item) => item.productId != null).map((item) =>
                  DropdownMenuItem(value: item.productId, child: Text(item.name, overflow: TextOverflow.ellipsis))
                ).toList(),
                onChanged: (value) => setDialogState(() { productId = value; quantity = 1; }),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: quantity,
                decoration: const InputDecoration(labelText: 'Quantity'),
                items: List.generate(
                  fulfillment.items.where((item) => item.productId == productId).fold<int>(0, (sum, item) => sum + item.qty),
                  (index) => DropdownMenuItem(value: index + 1, child: Text('${index + 1}')),
                ),
                onChanged: (value) => setDialogState(() => quantity = value ?? 1),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonController,
                maxLength: 2000,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Reason for return', hintText: 'Describe the issue'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Submit request')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      reasonController.dispose();
      return;
    }
    try {
      await ref.read(orderServiceProvider).requestReturn(
        fulfillmentId: fulfillment.id,
        productId: productId ?? '',
        quantity: quantity,
        reason: reasonController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Return request submitted to the seller.')));
      await _fetchOrderDetails();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppDesignSystem.error));
    } finally {
      reasonController.dispose();
    }
  }

  Future<void> _shareOrderDetails() async {
    if (_order == null) return;

    final orderDate = DateFormat.yMMMd().format(_order!.createdAt);
    final orderTotal = _order!.totalPrice.toStringAsFixed(2);
    final orderStatus = _order!.status.toUpperCase();

    final shareText =
        'Order #${widget.orderId.substring(0, math.min(8, widget.orderId.length))}'
        '\nDate: $orderDate'
        '\nStatus: $orderStatus'
        '\nTotal: ${_order!.currency} $orderTotal'
        '\n\nThank you for shopping with MUDAY!';

    await ShareHelper.shareText(
      context: context,
      text: shareText,
      subject: 'Order #${widget.orderId.substring(0, math.min(8, widget.orderId.length))}',
      title: 'Share Order Details',
      copiedMessage: 'Order details copied to clipboard!',
      failureMessage: 'Unable to share order details right now. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Create a more meaningful title that includes the order ID/number
    final String displayId =
        widget.orderId
            .substring(0, math.min(8, widget.orderId.length))
            .toUpperCase();
    final String title = 'Order #$displayId';

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: AppDesignSystem.background),
          ),

          Column(
            children: [
              _buildAppBar(title),
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold))
                    : _errorMessage != null
                    ? _buildErrorView()
                    : _order != null
                    ? _buildOrderDetails()
                    : _buildOrderNotFoundView(),
              ),
            ],
          ),
          if (_order != null && !WebLayout.isDesktopWeb(context))
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomBar(),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar(String title) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.82),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              title,
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (_order != null)
                IconButton(
                  icon: Icon(Icons.share_rounded, color: AppDesignSystem.heading),
                  tooltip: 'Share Order',
                  onPressed: _shareOrderDetails,
                ),
              if (_order != null && !_order!.isDelivered)
                IconButton(
                  icon: _isRefreshing
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(AppDesignSystem.warmGold),
                          ),
                        )
                      : Icon(Icons.refresh_rounded, color: AppDesignSystem.heading),
                  tooltip: 'Refresh',
                  onPressed: _isRefreshing ? null : _fetchOrderDetails,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: AppDesignSystem.error, size: 60),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Error: $_errorMessage',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.error),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _fetchOrderDetails,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.warmGold,
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetails() {
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return RefreshIndicator(
        onRefresh: _fetchOrderDetails,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              WebLayout.constrain(
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildOrderHeader(),
                          const SizedBox(height: 24),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  children: [
                                    _buildOrderStatus(),
                                    const SizedBox(height: 24),
                                    _buildOrderItems(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  children: [
                                    _buildOrderSummary(),
                                    const SizedBox(height: 24),
                                    _buildPaymentInfo(),
                                    if (!_order!.isDelivered) ...[
                                      const SizedBox(height: 24),
                                      _buildDesktopActionButtons(),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const WebFooter(),
            ],
          ),
        ),
      );
    }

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
            _buildPaymentInfo(),
            const SizedBox(height: 24),
            _buildOrderSummary(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopActionButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_order!.trackingNumber != null || _order!.isPaid || _fulfillments.isNotEmpty)
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OrderTrackingScreen(orderId: widget.orderId),
                    ),
                  );
                },
                icon: const Icon(Icons.location_on_rounded, color: Colors.black87),
                label: const Text('Track Order', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmGold,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          if (!_order!.isPaid)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _order!.paymentMethod.toLowerCase() == 'direct'
                    ? 'Arrange payment directly with the seller. MUDAY does not collect product payments.'
                    : 'Payment has not yet been confirmed for this order.',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderHeader() {
    final formattedDate = DateFormat.yMMMd().format(_order!.createdAt);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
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
                        Text(
                          'Order ID',
                          style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          widget.orderId,
                          style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(_order!.status),
                ],
              ),
              Divider(height: 32, color: AppDesignSystem.warmGold, thickness: 0.2),
              Row(
                children: [
                  _buildHeaderInfoItem('Date Placed', formattedDate),
                  _buildHeaderInfoItem('Items', '${_order!.orderItems.length}'),
                  _buildHeaderInfoItem(
                    'Total',
                    PriceDisplay(
                      _order!.totalPrice,
                      sourceCurrency: _order!.currency,
                      style: AppDesignSystem.labelLarge.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppDesignSystem.heading,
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

  Widget _buildHeaderInfoItem(String label, dynamic value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 4),
          if (value is Widget) value else Text(
            value.toString(),
            style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildOrderStatus() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order Fulfillment',
                    style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
                  ),
                  if (_order!.isPaid || _fulfillments.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => OrderTrackingScreen(orderId: widget.orderId),
                          ),
                        );
                      },
                      icon: Icon(Icons.location_on, size: 16, color: AppDesignSystem.warmGold),
                      label: Text(
                        'Track order',
                        style: TextStyle(fontWeight: FontWeight.w800, color: AppDesignSystem.heading, fontSize: 13),
                      ),
                    ),
                ],
              ),
              if (_fulfillments.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  'PACKAGES IN THIS ORDER (${_fulfillments.length})',
                  style: AppDesignSystem.labelSmall.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: AppDesignSystem.heading.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < _fulfillments.length; i++)
                  _buildPackageStatusCard(_fulfillments[i], i + 1),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 16),
              _buildTimeline(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPackageStatusCard(OrderFulfillmentModel fulfillment, int packageNum) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined, size: 16, color: AppDesignSystem.heading),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Package $packageNum (${fulfillment.items.length} items)',
                        style: AppDesignSystem.bodySmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      if (fulfillment.shippingCarrier != null && fulfillment.trackingNumber != null)
                        Text(
                          '${fulfillment.shippingCarrier}: ${fulfillment.trackingNumber}',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.warmGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              _buildStatusBadge(fulfillment.status),
            ],
          ),
          if (fulfillment.directSettlementConfirmedAt != null) ...[
            const SizedBox(height: 6),
            Text(
              'Seller confirmed receipt · ${fulfillment.directSettlementMethod ?? 'Direct'} · ${fulfillment.currency} ${(fulfillment.directSettlementAmount ?? fulfillment.subtotal).toStringAsFixed(2)}',
              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.success, fontWeight: FontWeight.w700),
            ),
          ],
          if (fulfillment.status == 'delivered') ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _requestPackageReturn(fulfillment),
                icon: const Icon(Icons.assignment_return_outlined, size: 17),
                label: const Text('Request return'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    final hasMultiple = _fulfillments.length > 1;
    final anyShipped = _fulfillments.any((f) => f.status == 'shipped' || f.status == 'delivered') ||
        _order!.trackingNumber != null;

    final firstFulfillment = _fulfillments.isNotEmpty ? _fulfillments.first : null;
    final trackingDisplay = _order!.trackingNumber ?? firstFulfillment?.trackingNumber;
    final carrierDisplay = firstFulfillment?.shippingCarrier;

    String shippedSubtitle;
    if (hasMultiple) {
      final shippedCount = _fulfillments.where((f) => f.status == 'shipped' || f.status == 'delivered').length;
      shippedSubtitle = anyShipped
          ? '$shippedCount of ${_fulfillments.length} packages dispatched'
          : (_order!.isPaid ? 'Awaiting package status updates' : 'Awaiting seller confirmation');
    } else {
      shippedSubtitle = trackingDisplay != null
          ? '${carrierDisplay != null ? '$carrierDisplay: ' : ''}Tracking: $trackingDisplay'
          : (_order!.isPaid ? 'Awaiting dispatch details' : 'Waiting for processing');
    }

    String deliveredSubtitle;
    if (_order!.isDelivered && _order!.deliveredAt != null) {
      deliveredSubtitle = DateFormat.yMMMd().add_jm().format(_order!.deliveredAt!);
    } else if (hasMultiple) {
      final deliveredCount = _fulfillments.where((f) => f.status == 'delivered').length;
      deliveredSubtitle = deliveredCount > 0
          ? '$deliveredCount of ${_fulfillments.length} packages delivered'
          : 'Awaiting delivery confirmation';
    } else {
      deliveredSubtitle = 'Awaiting delivery confirmation';
    }

    final isProcessing = _fulfillments.any((f) =>
            f.status == 'processing' || f.status == 'shipped' || f.status == 'delivered') ||
        _order!.status == 'processing' ||
        _order!.status == 'shipped' ||
        _order!.status == 'delivered';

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
          subtitle:
              _order!.isPaid
                  ? (_order!.paidAt != null ? DateFormat.yMMMd().add_jm().format(_order!.paidAt!) : 'Payment recorded')
                  : 'Awaiting confirmation',
          isComplete: _order!.isPaid,
          icon: Icons.payment,
        ),
        _buildTimelineTile(
          title: 'Processing',
          subtitle: isProcessing
              ? 'Preparation is recorded in the order status'
              : (_order!.isPaid ? 'Awaiting seller preparation' : 'Awaiting seller confirmation'),
          isComplete: isProcessing,
          icon: Icons.inventory_2_outlined,
        ),
        _buildTimelineTile(
          title: 'Shipped',
          subtitle: shippedSubtitle,
          isComplete: anyShipped,
          icon: Icons.local_shipping_outlined,
        ),
        _buildTimelineTile(
          title: 'Delivered',
          subtitle: deliveredSubtitle,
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
    final textColor = isComplete ? AppDesignSystem.heading : AppDesignSystem.heading.withValues(alpha: 0.4);
    final indicatorColor = isComplete ? AppDesignSystem.warmGold : AppDesignSystem.surfaceVariant.withValues(alpha: 0.55);

    return TimelineTile(
      alignment: TimelineAlign.start,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 32,
        height: 32,
        indicator: Container(
          decoration: BoxDecoration(
            color: indicatorColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: isComplete ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.2),
              width: 2,
            ),
            boxShadow: isComplete ? [
              BoxShadow(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                blurRadius: 8,
              )
            ] : null,
          ),
          child: Icon(
            icon,
            color: isComplete ? Colors.black87 : AppDesignSystem.heading.withValues(alpha: 0.3),
            size: 14,
          ),
        ),
      ),
      beforeLineStyle: LineStyle(
        color: isComplete ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.1),
        thickness: 2,
      ),
      afterLineStyle: LineStyle(
        color: isComplete && !isLast ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.1),
        thickness: 2,
      ),
      endChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: isComplete ? FontWeight.w900 : FontWeight.w600,
                color: textColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppDesignSystem.labelSmall.copyWith(
                color: textColor.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItems() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Items Summary',
                style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
              ),
              const SizedBox(height: 20),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _order!.orderItems.length,
                separatorBuilder: (context, index) => Divider(height: 32, color: AppDesignSystem.warmGold, thickness: 0.1),
                itemBuilder: (context, index) {
                  final item = _order!.orderItems[index];
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: item.image.isNotEmpty
                              ? Image.network(
                                  normalizeImageUrlForDisplay(item.image),
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => _buildItemPlaceholder(),
                                )
                              : _buildItemPlaceholder(),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Quantity: ${item.qty}',
                              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          PriceDisplay(
                            item.price,
                            sourceCurrency: _order!.currency,
                            style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_order!.currency} ${item.price * item.qty}',
                            style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w600),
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
      ),
    );
  }

  Widget _buildItemPlaceholder() {
    return Container(
      width: 64,
      height: 64,
      color: AppDesignSystem.surface.withValues(alpha: 0.45),
      child: Icon(Icons.image_not_supported_rounded, color: AppDesignSystem.warmGold),
    );
  }

  Widget _buildPaymentInfo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Financials',
                style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
              ),
              const SizedBox(height: 16),
              _buildInfoRow(
                title: 'Method',
                value: _order!.paymentMethod.toLowerCase() == 'direct'
                    ? 'Arrange with seller'
                    : _order!.paymentMethod,
                icon: _getPaymentIcon(_order!.paymentMethod),
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                title: 'Status',
                value: _order!.isPaid
                    ? 'Settled'
                    : (_order!.paymentMethod.toLowerCase() == 'direct'
                        ? 'To be arranged directly between buyer and seller'
                        : 'Pending'),
                valueColor: _order!.isPaid ? Colors.green : AppDesignSystem.warmGold,
                icon: _order!.isPaid ? Icons.verified_rounded : Icons.pending_actions_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Financial Summary',
                style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
              ),
              const SizedBox(height: 16),
              _buildSummaryRow('Net Items', _calculateItemsTotal()),
              _buildSummaryRow('Taxation', _order!.taxPrice),
              Divider(height: 32, color: AppDesignSystem.warmGold, thickness: 0.2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Grand Total',
                    style: AppDesignSystem.titleLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading),
                  ),
                  PriceDisplay(
                    _order!.totalPrice,
                    sourceCurrency: _order!.currency,
                    style: AppDesignSystem.titleLarge.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppDesignSystem.warmGold,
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

  Widget _buildSummaryRow(String label, double amount, {bool isFree = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6))),
          isFree 
            ? Text('Complimentary', style: AppDesignSystem.bodyMedium.copyWith(color: Colors.green, fontWeight: FontWeight.w700))
            : PriceDisplay(
                amount,
                sourceCurrency: _order!.currency,
                style: AppDesignSystem.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.heading),
              ),
        ],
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
          width: 90,
          child: Text(
            title,
            style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
          ),
        ),
        Expanded(
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: valueColor ?? AppDesignSystem.warmGold),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: isSelectable
                    ? SelectableText(
                        value,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: valueColor ?? AppDesignSystem.heading,
                        ),
                      )
                    : Text(
                        value,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: valueColor ?? AppDesignSystem.heading,
                        ),
                      ),
              ),
            ],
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
    } else if (methodLower.contains('direct')) {
      return Icons.handshake_outlined;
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
        return AppDesignSystem.success;
      case 'shipped':
        return AppDesignSystem.info;
      case 'processing':
        return AppDesignSystem.warning;
      case 'cancelled':
        return AppDesignSystem.error;
      default:
        return AppDesignSystem.onSurfaceSecondary;
    }
  }

  Widget _buildBottomBar() {
    // Don't show action buttons for delivered orders
    if (_order!.isDelivered) {
      return const SizedBox.shrink();
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.92),
            border: Border(
              top: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2), width: 1),
            ),
          ),
          child: Row(
            children: [
              if (_order!.trackingNumber != null || _order!.isPaid || _fulfillments.isNotEmpty)
                Expanded(
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppDesignSystem.warmGold, AppDesignSystem.primaryVariant],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => OrderTrackingScreen(orderId: widget.orderId),
                          ),
                        );
                      },
                      icon: const Icon(Icons.location_on_rounded, color: Colors.black87),
                      label: const Text('Track Order'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.black87,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              if (!_order!.isPaid)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Text(
                      _order!.paymentMethod.toLowerCase() == 'direct'
                          ? 'Arrange payment directly with the seller. MUDAY does not collect product payments.'
                          : 'Payment has not yet been confirmed for this order.',
                      textAlign: TextAlign.center,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceSecondary,
                      ),
                    ),
                  ),
                ),
              if (_order!.isPaid && _order!.trackingNumber == null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _fetchOrderDetails,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Check Progress'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppDesignSystem.heading,
                      side: BorderSide(color: AppDesignSystem.warmGold),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderNotFoundView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 60),
          const SizedBox(height: 16),
          Text(
            'Order not found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We couldn\'t find this order in our system.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
}
