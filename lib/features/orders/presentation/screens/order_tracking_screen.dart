import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/price_display.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-tracking';
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  OrderModel? _order;
  List<OrderFulfillmentModel> _fulfillments = [];
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _pollingTimer;
  bool _isPolling = false;

  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
    _startOrderTracking();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrderDetails() async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      final orderNotifier = ref.read(orderProvider.notifier);
      final order = await orderNotifier.getOrderDetails(widget.orderId);
      if (order == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = ref.read(orderProvider).error ??
                'This order could not be found or is not available to your account.';
          });
        }
        return;
      }
      final fulfillments = await ref
          .read(orderServiceProvider)
          .getOrderFulfillments(widget.orderId);

      if (mounted) {
        if (order != null) {
          setState(() {
            _order = order;
            _fulfillments = fulfillments;
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
            _errorMessage =
                ref.read(orderProvider).error ?? 'Failed to load order details';
          });
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not load shipment updates. Please try again.';
        });
      }
    } finally {
      _isPolling = false;
    }
  }

  void _startOrderTracking() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 25), (timer) async {
      if (!mounted || _order?.isDelivered == true) {
        timer.cancel();
        return;
      }
      // Avoid overlapping network requests when a refresh takes longer than
      // the polling interval or the user manually refreshes at the same time.
      if (_isPolling) return;
      _isPolling = true;
      try {
        final updatedOrder = await ref
            .read(orderProvider.notifier)
            .getOrderDetails(widget.orderId);
        final updatedFulfillments = await ref
            .read(orderServiceProvider)
            .getOrderFulfillments(widget.orderId);

        if (mounted && updatedOrder != null) {
          setState(() {
            _order = updatedOrder;
            _fulfillments = updatedFulfillments;
          });
          if (updatedOrder.isDelivered) timer.cancel();
        }
      } catch (_) {
        // Keep tracking active; the next interval can recover from transient
        // connectivity or server errors.
      } finally {
        _isPolling = false;
      }
    });
  }

  Future<void> _contactSupport() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@muday.com',
      query: 'subject=Order ${widget.orderId} Support Request',
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open email client')),
        );
      }
    }
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
          ),

          Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: AppDesignSystem.warmGold,
                        ),
                      )
                    : _errorMessage != null
                        ? _buildErrorView()
                        : _buildTrackingView(),
              ),
              _buildSupportSection(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.96),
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
              'Order tracking',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppDesignSystem.heading,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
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
          Icon(
            Icons.error_outline,
            color: AppDesignSystem.error,
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Failed to load tracking information',
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.error,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadOrderDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.warmGold,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingView() {
    final isDesktop = WebLayout.isDesktopWeb(context);
    final hasMultiplePackages = _fulfillments.length > 1;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDeliveryEstimateCard(),
        if (hasMultiplePackages)
          _buildMultiPackageSection()
        else
          _buildSingleTimelineSection(),
        _buildOrderSummary(),
      ],
    );

    if (isDesktop) {
      return SingleChildScrollView(
        child: Column(
          children: [
            WebLayout.constrain(
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: content,
                  ),
                ),
              ),
            ),
            const WebFooter(),
          ],
        ),
      );
    }

    return SingleChildScrollView(child: content);
  }

  Widget _buildDeliveryEstimateCard() {
    final order = _order!;
    final isDelivered = order.isDelivered;
    final hasMultiple = _fulfillments.length > 1;

    int deliveredCount = 0;
    int shippedCount = 0;
    for (final f in _fulfillments) {
      if (f.status == 'delivered') deliveredCount++;
      if (f.status == 'shipped') shippedCount++;
    }

    String summaryText;
    if (hasMultiple) {
      if (deliveredCount == _fulfillments.length) {
        summaryText = 'All ${_fulfillments.length} packages delivered';
      } else if (deliveredCount > 0) {
        summaryText = '$deliveredCount of ${_fulfillments.length} packages delivered';
      } else if (shippedCount > 0) {
        summaryText = '$shippedCount of ${_fulfillments.length} packages in transit';
      } else {
        summaryText = '${_fulfillments.length} packages being prepared';
      }
    } else {
      if (isDelivered) {
        summaryText = 'Package safely delivered';
      } else if (order.isPaid) {
        summaryText = 'Delivery timing has not been provided';
      } else {
        summaryText = 'Awaiting buyer-seller payment arrangement';
      }
    }

    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Current status',
                      style: AppDesignSystem.titleMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppDesignSystem.heading,
                      ),
                    ),
                    _buildStatusBadge(order.status, isDelivered),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  summaryText,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.heading.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Order information refreshes every 25 seconds while this screen is open.',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.onSurfaceSecondary,
                  ),
                ),
                if (isDelivered && order.deliveredAt != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Completed: ${DateFormat('EEE, MMM d, h:mm a').format(order.deliveredAt!)}',
                        style: AppDesignSystem.labelMedium.copyWith(
                          color: AppDesignSystem.success,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isDelivered) {
    Color color;
    switch (status.toLowerCase()) {
      case 'delivered':
        color = AppDesignSystem.success;
        break;
      case 'shipped':
        color = AppDesignSystem.info;
        break;
      case 'processing':
        color = AppDesignSystem.warmGold;
        break;
      case 'cancelled':
        color = AppDesignSystem.error;
        break;
      default:
        color = AppDesignSystem.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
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

  // Multi-package view for multi-seller orders
  Widget _buildMultiPackageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Icon(
                Icons.all_inbox_rounded,
                color: AppDesignSystem.warmGold,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'PACKAGES IN THIS ORDER (${_fulfillments.length})',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: AppDesignSystem.heading,
                ),
              ),
            ],
          ),
        ),
        for (int i = 0; i < _fulfillments.length; i++)
          _buildPackageCard(_fulfillments[i], i + 1, _fulfillments.length),
      ],
    );
  }

  Widget _buildPackageCard(
    OrderFulfillmentModel fulfillment,
    int index,
    int totalPackages,
  ) {
    final stages = _deriveStagesForFulfillment(fulfillment);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Package header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            size: 18,
                            color: AppDesignSystem.heading,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Package $index of $totalPackages',
                              style: AppDesignSystem.bodyMedium.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppDesignSystem.heading,
                              ),
                            ),
                            Text(
                              '${fulfillment.items.length} item${fulfillment.items.length == 1 ? '' : 's'}',
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: AppDesignSystem.heading.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    _buildStatusBadge(
                      fulfillment.status,
                      fulfillment.status == 'delivered',
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tracking Carrier Info if shipped
                if (fulfillment.trackingNumber != null ||
                    fulfillment.shippingCarrier != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                          color: AppDesignSystem.heading,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fulfillment.shippingCarrier ?? 'Standard Carrier',
                                style: AppDesignSystem.labelSmall.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppDesignSystem.heading,
                                ),
                              ),
                              if (fulfillment.trackingNumber != null)
                                SelectableText(
                                  fulfillment.trackingNumber!,
                                  style: AppDesignSystem.bodySmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppDesignSystem.warmGold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (fulfillment.trackingNumber != null)
                          IconButton(
                            icon: const Icon(Icons.copy, size: 16),
                            color: AppDesignSystem.heading,
                            tooltip: 'Copy Tracking Number',
                            onPressed: () => _copyToClipboard(
                              fulfillment.trackingNumber!,
                              'Tracking number',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Package Items Preview
                ...fulfillment.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          if (item.imageUrl.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                normalizeImageUrlForDisplay(item.imageUrl),
                                width: 36,
                                height: 36,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 36,
                                  height: 36,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.inventory_2, size: 16),
                                ),
                              ),
                            )
                          else
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.inventory_2, size: 16),
                            ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${item.quantity}x ${item.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppDesignSystem.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppDesignSystem.heading,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 14),

                // Timeline for this package
                _buildTimelineList(stages),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Single package timeline (or fallback if 0/1 fulfillment)
  Widget _buildSingleTimelineSection() {
    final fulfillment = _fulfillments.isNotEmpty ? _fulfillments.first : null;
    final stages = _deriveStagesForFulfillment(fulfillment);

    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tracking Ledger',
                      style: AppDesignSystem.titleMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppDesignSystem.heading,
                      ),
                    ),
                    if (fulfillment?.trackingNumber != null ||
                        _order?.trackingNumber != null)
                      IconButton(
                        icon: const Icon(Icons.copy, size: 18),
                        color: AppDesignSystem.heading,
                        tooltip: 'Copy Tracking Number',
                        onPressed: () {
                          final tracking = fulfillment?.trackingNumber ??
                              _order?.trackingNumber;
                          if (tracking != null) {
                            _copyToClipboard(tracking, 'Tracking number');
                          }
                        },
                      ),
                  ],
                ),
                if (fulfillment?.shippingCarrier != null ||
                    fulfillment?.trackingNumber != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          size: 16,
                          color: AppDesignSystem.heading,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SelectableText(
                            '${fulfillment?.shippingCarrier ?? 'Carrier'}: ${fulfillment?.trackingNumber ?? 'Tracking pending'}',
                            maxLines: 2,
                            style: AppDesignSystem.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.heading,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _buildTimelineList(stages),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineList(List<OrderTrackingStatus> statuses) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: statuses.length,
      itemBuilder: (ctx, i) {
        final status = statuses[i];
        final isLast = i == statuses.length - 1;
        final bool isLead =
            status.isCompleted && (isLast || !statuses[i + 1].isCompleted);

        return TimelineTile(
          isFirst: i == 0,
          isLast: isLast,
          indicatorStyle: IndicatorStyle(
            width: 30,
            height: 30,
            indicator: Container(
              decoration: BoxDecoration(
                color: status.isCompleted
                    ? AppDesignSystem.warmGold
                    : AppDesignSystem.surfaceVariant.withValues(alpha: 0.55),
                shape: BoxShape.circle,
                border: Border.all(
                  color: status.isCompleted
                      ? AppDesignSystem.warmGold
                      : AppDesignSystem.warmGold.withValues(alpha: 0.2),
                  width: 2,
                ),
                boxShadow: isLead
                    ? [
                        BoxShadow(
                          color: AppDesignSystem.warmGold.withValues(alpha: 0.4),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                status.icon,
                color: status.isCompleted
                    ? Theme.of(context).colorScheme.onPrimary
                    : AppDesignSystem.heading.withValues(alpha: 0.3),
                size: 14,
              ),
            ),
          ),
          beforeLineStyle: LineStyle(
            color: status.isCompleted
                ? AppDesignSystem.warmGold
                : AppDesignSystem.warmGold.withValues(alpha: 0.15),
            thickness: 2,
          ),
          afterLineStyle: LineStyle(
            color: i < statuses.length - 1 && statuses[i + 1].isCompleted
                ? AppDesignSystem.warmGold
                : AppDesignSystem.warmGold.withValues(alpha: 0.15),
            thickness: 2,
          ),
          endChild: Container(
            constraints: const BoxConstraints(minHeight: 65),
            padding: const EdgeInsets.fromLTRB(14, 8, 0, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      status.status,
                      style: AppDesignSystem.bodyMedium.copyWith(
                        fontWeight: status.isCompleted
                            ? FontWeight.w900
                            : FontWeight.w600,
                        color: status.isCompleted
                            ? AppDesignSystem.heading
                            : AppDesignSystem.heading.withValues(alpha: 0.4),
                      ),
                    ),
                    if (status.time != null)
                      Text(
                        DateFormat('MMM d, h:mm a').format(status.time!),
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: AppDesignSystem.warmGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  status.description,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: status.isCompleted
                        ? AppDesignSystem.heading.withValues(alpha: 0.75)
                        : AppDesignSystem.heading.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Derives real tracking stages and timestamps strictly from database state.
  /// No fake DateTime.now().subtract() timestamps.
  List<OrderTrackingStatus> _deriveStagesForFulfillment(
    OrderFulfillmentModel? fulfillment,
  ) {
    final order = _order!;
    final isPaid = order.isPaid;
    final fStatus = fulfillment?.status ?? order.status;

    final isProcessing = isPaid &&
        (fStatus == 'processing' ||
            fStatus == 'shipped' ||
            fStatus == 'delivered');

    final isShipped = isPaid &&
        (fStatus == 'shipped' ||
            fStatus == 'delivered' ||
            fulfillment?.shippedAt != null);

    final isDelivered = order.isDelivered ||
        fStatus == 'delivered' ||
        fulfillment?.deliveredAt != null;

    final isCancelled = fStatus == 'cancelled';

    return [
      OrderTrackingStatus(
        status: 'Order Placed',
        description: 'Your order was recorded in our ledger',
        icon: Icons.receipt_long,
        time: order.createdAt,
        isCompleted: true,
      ),
      OrderTrackingStatus(
        status: 'Payment Confirmed',
        description: isPaid
            ? 'Payment verified and secured'
            : 'Awaiting buyer-seller payment arrangement',
        icon: Icons.check_circle_outline,
        time: order.paidAt,
        isCompleted: isPaid,
      ),
      OrderTrackingStatus(
        status: 'Processing',
        description: isProcessing
            ? 'Seller is preparing your package'
            : (isPaid ? 'Awaiting preparation' : 'Payment arrangement pending'),
        icon: Icons.inventory_2_outlined,
        time: isProcessing ? (fulfillment?.createdAt ?? order.paidAt) : null,
        isCompleted: isProcessing,
      ),
      OrderTrackingStatus(
        status: 'Shipped',
        description: isShipped
            ? ((fulfillment?.shippingCarrier != null &&
                    fulfillment?.trackingNumber != null)
                ? '${fulfillment!.shippingCarrier}: ${fulfillment.trackingNumber}'
                : (order.trackingNumber != null
                    ? 'Tracking: ${order.trackingNumber}'
                    : 'Package dispatched with carrier'))
            : 'Awaiting dispatch',
        icon: Icons.local_shipping_outlined,
        time: fulfillment?.shippedAt,
        isCompleted: isShipped,
      ),
      OrderTrackingStatus(
        status: isCancelled ? 'Cancelled' : 'Delivered',
        description: isCancelled
            ? 'Package was cancelled by seller'
            : (isDelivered
                ? 'Package safely delivered'
                : 'Awaiting final delivery'),
        icon: isCancelled ? Icons.cancel_outlined : Icons.home_outlined,
        time: isCancelled
            ? fulfillment?.cancelledAt
            : (fulfillment?.deliveredAt ?? order.deliveredAt),
        isCompleted: isDelivered || isCancelled,
      ),
    ];
  }

  Widget _buildOrderSummary() {
    if (_order == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Recap',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildSummaryItem(
                      'Placed',
                      DateFormat('MMM d, yyyy').format(_order!.createdAt),
                    ),
                    _buildSummaryItem(
                      'Items',
                      '${_order!.orderItems.length} Vol',
                    ),
                    _buildSummaryItem(
                      'Grand Total',
                      PriceDisplay(
                        _order!.totalPrice,
                        sourceCurrency: _order!.currency,
                        style: AppDesignSystem.labelLarge.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppDesignSystem.warmGold,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(
                  height: 32,
                  color: AppDesignSystem.warmGold,
                  thickness: 0.2,
                ),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            OrderDetailsScreen(orderId: widget.orderId),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Inspect Manifest',
                          style: AppDesignSystem.labelLarge.copyWith(
                            color: AppDesignSystem.heading,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.receipt_long_rounded,
                          size: 16,
                          color: AppDesignSystem.heading,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, dynamic value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.heading.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          if (value is Widget)
            value
          else
            Text(
              value.toString(),
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.heading,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSupportSection() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            16 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.96),
            border: Border(
              top: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.support_agent_rounded,
                color: AppDesignSystem.heading,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Assistance required?',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ),
              TextButton(
                onPressed: _contactSupport,
                style: TextButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmGold,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Connect Support',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderTrackingStatus {
  final String status;
  final String description;
  final IconData icon;
  DateTime? time;
  bool isCompleted;

  OrderTrackingStatus({
    required this.status,
    required this.description,
    required this.icon,
    this.time,
    required this.isCompleted,
  });
}
