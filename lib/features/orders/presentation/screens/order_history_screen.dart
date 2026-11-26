import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/features/orders/presentation/providers/order_history_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/custom_error_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
    final orderIdString = order.id;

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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(isLoading),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      return await ref
                          .read(orderHistoryProvider.notifier)
                          .fetchOrderHistory();
                    },
                    color: AppDesignSystem.warmGold,
                    child:
                        isLoading
                            ? _buildLoadingShimmer()
                            : _buildOrdersList(orderHistoryState),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(bool isLoading) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: const BoxDecoration(color: Colors.transparent),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              'MY ORDERS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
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
            actions: [
              IconButton(
                icon: Icon(
                  Icons.refresh_rounded,
                  color: AppDesignSystem.heading,
                ),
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
              const SizedBox(width: 8),
            ],
          ),
        ),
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
    final showOfflineNotice = orderHistoryState.isOffline;

    if (orderHistoryState.error != null) {
      return CustomErrorWidget(
        message: orderHistoryState.error ?? 'An error occurred',
        icon: showOfflineNotice ? Icons.wifi_off : Icons.error_outline,
        onRetry: () {
          ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
        },
      );
    }

    final orders = orderHistoryState.orders;
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (orders.isEmpty) {
      final emptyContent = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 80,
              color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              'No orders yet',
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
                color: AppDesignSystem.heading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your order history will appear here',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.heading.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppDesignSystem.warmGold, AppDesignSystem.primaryVariant],
                ),
                borderRadius: BorderRadius.circular(27),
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
                  TabsScreen.navigateToTab(context, 0);
                },
                icon: const Icon(
                  Icons.explore_rounded,
                  color: Colors.black87,
                ),
                label: const Text('Start Shopping'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.black87,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(27),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

      if (isDesktop) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            if (showOfflineNotice) _buildOfflineNotice(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: emptyContent,
            ),
            const WebFooter(),
          ],
        );
      }

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (showOfflineNotice) _buildOfflineNotice(),
          const SizedBox(height: 40),
          emptyContent,
        ],
      );
    }

    if (isDesktop) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          WebLayout.constrain(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Breadcrumbs
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.go('/'),
                        child: const Text('Home', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ),
                      const Text(' / ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      GestureDetector(
                        onTap: () => context.go('/profile'),
                        child: const Text('My Account', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ),
                      const Text(' / ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(
                        'Order History',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppDesignSystem.heading),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'MY ORDERS (${orders.length})',
                        style: AppDesignSystem.headlineSmall.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => ref.read(orderHistoryProvider.notifier).fetchOrderHistory(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Refresh'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppDesignSystem.heading,
                          side: BorderSide(color: AppDesignSystem.warmGold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (showOfflineNotice) ...[
                    _buildOfflineNotice(),
                    const SizedBox(height: 16),
                  ],
                  // Grid of orders (2 columns on wide screen)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final useTwoColumns = constraints.maxWidth >= 900;
                      if (!useTwoColumns) {
                        return Column(children: orders.map(_buildOrderItem).toList());
                      }
                      return Wrap(
                        spacing: 24,
                        runSpacing: 20,
                        children: orders.map((o) {
                          return SizedBox(
                            width: (constraints.maxWidth - 24) / 2,
                            child: _buildOrderItem(o),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const WebFooter(),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (showOfflineNotice) ...[
          _buildOfflineNotice(),
          const SizedBox(height: 16),
        ],
        ...orders.map(_buildOrderItem),
      ],
    );
  }

  Widget _buildOfflineNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppDesignSystem.warningContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppDesignSystem.warning),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off, color: AppDesignSystem.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No internet connection. Showing saved orders only.',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.heading,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(orderHistoryProvider.notifier).fetchOrderHistory();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: () => _navigateToOrderDetails(order),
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
                          'Order #${order.id.substring(0, 6).toUpperCase()}',
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppDesignSystem.heading,
                            letterSpacing: 0.5,
                          ),
                        ),
                        _buildStatusBadge(statusName, statusColor),
                      ],
                    ),
                    Divider(
                      height: 24,
                      color: AppDesignSystem.warmGold,
                      thickness: 0.2,
                    ),

                    // Order info
                    Row(
                      children: [
                        _buildInfoColumn(
                          'Date',
                          formattedDate,
                          icon: Icons.calendar_today_rounded,
                        ),
                        const SizedBox(width: 16),
                        _buildInfoColumn(
                          'Items',
                          '$itemCount Total',
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(width: 16),
                        _buildInfoColumn(
                          'Total',
                          PriceDisplay(
                            order.total,
                            sourceCurrency: 'ETB',
                            style: AppDesignSystem.labelLarge.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppDesignSystem.heading,
                            ),
                          ),
                          isHighlighted: true,
                          icon: Icons.payments_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (order.items.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppDesignSystem.warmGold.withValues(
                              alpha: 0.1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppDesignSystem.warmGold.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  normalizeImageUrlForDisplay(
                                    order.items[0]['image'] ?? '',
                                  ),
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, _, _) =>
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
                                    style: AppDesignSystem.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppDesignSystem.heading,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (order.items.length > 1)
                                    Text(
                                      '+ ${order.items.length - 1} more items in this order',
                                      style: AppDesignSystem.bodySmall.copyWith(
                                        color: AppDesignSystem.heading
                                            .withValues(alpha: 0.6),
                                        fontSize: 11,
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
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                          ),
                          label: const Text('View Details'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppDesignSystem.heading,
                            side: BorderSide(
                              color: AppDesignSystem.warmGold,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(27),
                            ),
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
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 12, color: AppDesignSystem.warmGold),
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
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: isHighlighted ? FontWeight.w900 : FontWeight.w600,
                color: AppDesignSystem.heading,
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
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 10,
          letterSpacing: 0.5,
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
}
