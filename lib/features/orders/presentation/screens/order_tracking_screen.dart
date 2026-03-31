import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart'; // Updated import
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:intl/intl.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-tracking';
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  OrderModel? _order;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<OrderModel>? _orderSubscription;
  final MapController _mapController = MapController();

  // Mock delivery location - would be replaced with real tracking data in production
  final LatLng _deliveryLocation = LatLng(37.7749, -122.4194); // San Francisco
  final LatLng _warehouseLocation = LatLng(37.3382, -121.8863); // San Jose
  LatLng? _courierLocation;

  // Estimated delivery times - would come from backend in real app
  DateTime? _estimatedDeliveryDate;
  String _deliveryTimeRemaining = '';

  // Order tracking statuses (would be synced with backend in real app)
  final List<OrderTrackingStatus> _trackingStatuses = [
    OrderTrackingStatus(
      status: 'Order Placed',
      description: 'Your order has been received',
      icon: Icons.receipt_long,
      time: DateTime.now().subtract(const Duration(hours: 3)),
      isCompleted: true,
    ),
    OrderTrackingStatus(
      status: 'Order Confirmed',
      description: 'Your order has been confirmed',
      icon: Icons.check_circle_outline,
      time: DateTime.now().subtract(const Duration(hours: 2, minutes: 30)),
      isCompleted: true,
    ),
    OrderTrackingStatus(
      status: 'Processing',
      description: 'Your order is being prepared for shipping',
      icon: Icons.inventory_2_outlined,
      time: DateTime.now().subtract(const Duration(hours: 1)),
      isCompleted: true,
    ),
    OrderTrackingStatus(
      status: 'Shipped',
      description: 'Your order has been shipped',
      icon: Icons.local_shipping_outlined,
      time: DateTime.now().subtract(const Duration(minutes: 30)),
      isCompleted: true,
    ),
    OrderTrackingStatus(
      status: 'Out for Delivery',
      description: 'Your order is out for delivery',
      icon: Icons.delivery_dining,
      time: DateTime.now(),
      isCompleted: true,
    ),
    OrderTrackingStatus(
      status: 'Delivered',
      description: 'Your order has been delivered',
      icon: Icons.home_outlined,
      isCompleted: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
    _startOrderTracking();

    // Set up mock delivery data
    _estimatedDeliveryDate = DateTime.now().add(const Duration(hours: 2));
    _updateDeliveryTimeRemaining();
    _simulateDelivery();

    // Update countdown timer every minute
    Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) {
        _updateDeliveryTimeRemaining();
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }

  // Load initial order details
  Future<void> _loadOrderDetails() async {
    try {
      final orderNotifier = ref.read(orderProvider.notifier);

      // Check if the orderId is numeric (timestamp) and needs to be converted
      final String orderIdToUse =
          _isNumericId(widget.orderId)
              ? _convertToValidObjectId(widget.orderId)
              : widget.orderId;

      final order = await orderNotifier.getOrderDetails(orderIdToUse);

      if (order != null) {
        setState(() {
          _order = order;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage =
              ref.read(orderProvider).error ?? 'Failed to load order details';
        });
      }
    } catch (error) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'An error occurred: $error';
      });
    }
  }

  // Check if the ID is numeric (like a timestamp)
  bool _isNumericId(String id) {
    return int.tryParse(id) != null;
  }

  // Convert numeric IDs to a valid ObjectId format
  String _convertToValidObjectId(String numericId) {
    // If ID is already 24 characters, just return it
    if (numericId.length == 24) {
      return numericId;
    }

    // Convert to hex to match MongoDB ObjectId format
    // MongoDB ObjectIds are 24 character hex strings
    final String hexId = int.parse(
      numericId,
    ).toRadixString(16).padLeft(24, '0');
    return hexId;
  }

  // Start listening for real-time order updates
  void _startOrderTracking() {
    // Instead of using a non-existent stream, we'll set up periodic polling
    Timer.periodic(const Duration(seconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      ref
          .read(orderProvider.notifier)
          .getOrderDetails(widget.orderId)
          .then(
            (updatedOrder) {
              if (updatedOrder != null && mounted) {
                setState(() {
                  _order = updatedOrder;

                  // Update tracking statuses based on order status
                  _updateTrackingStatuses(updatedOrder);
                });
              }
            },
            onError: (error) {
              if (mounted) {
                setState(() {
                  _errorMessage = 'Error tracking order: $error';
                });
              }
            },
          );
    });
  }

  // Update tracking statuses based on order state
  void _updateTrackingStatuses(OrderModel order) {
    if (order.isPaid && !_trackingStatuses[1].isCompleted) {
      _trackingStatuses[1].isCompleted = true;
      _trackingStatuses[1].time = order.paidAt ?? DateTime.now();
    }

    if (order.isDelivered) {
      for (var status in _trackingStatuses) {
        status.isCompleted = true;
      }
      _trackingStatuses.last.time = order.deliveredAt ?? DateTime.now();
    }
  }

  // Calculate and update the time remaining until delivery
  void _updateDeliveryTimeRemaining() {
    if (_estimatedDeliveryDate != null) {
      final now = DateTime.now();
      final difference = _estimatedDeliveryDate!.difference(now);

      if (difference.isNegative) {
        setState(() {
          _deliveryTimeRemaining = 'Delivery expected soon';
        });
      } else {
        final hours = difference.inHours;
        final minutes = difference.inMinutes % 60;

        setState(() {
          _deliveryTimeRemaining = '$hours h $minutes min';
        });
      }
    }
  }

  // Simulate courier movement for demo purposes
  void _simulateDelivery() {
    // Start at warehouse location
    setState(() {
      _courierLocation = _warehouseLocation;
    });

    // Update courier location every few seconds to simulate movement
    Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // If already delivered, stop updating
      if (_order?.isDelivered == true) {
        timer.cancel();
        setState(() {
          _courierLocation = _deliveryLocation;
        });
        return;
      }

      // Move courier location slightly closer to delivery location
      if (_courierLocation != null) {
        final lat =
            _courierLocation!.latitude +
            (_deliveryLocation.latitude - _courierLocation!.latitude) * 0.05;
        final lng =
            _courierLocation!.longitude +
            (_deliveryLocation.longitude - _courierLocation!.longitude) * 0.05;

        setState(() {
          _courierLocation = LatLng(lat, lng);
        });

        // If courier is close to delivery location, mark as "out for delivery"
        final distanceToDestination = _calculateDistance(
          _courierLocation!,
          _deliveryLocation,
        );

        if (distanceToDestination < 0.05) {
          // Courier has arrived
          timer.cancel();

          // In a real app, this would be triggered by a server event
          if (_trackingStatuses[4].isCompleted &&
              !_trackingStatuses[5].isCompleted) {
            setState(() {
              _trackingStatuses[5].isCompleted = true;
              _trackingStatuses[5].time = DateTime.now();
            });
          }
        }
      }
    });
  }

  // Simple distance calculation for demo
  double _calculateDistance(LatLng point1, LatLng point2) {
    return (point1.latitude - point2.latitude).abs() +
        (point1.longitude - point2.longitude).abs();
  }

  // Contact support
  Future<void> _contactSupport() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@zemen.com',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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

          Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold))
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
            color: Colors.white.withValues(alpha: 0.4),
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
              'Live Tracking',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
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
          const Icon(Icons.error_outline, color: AppDesignSystem.error, size: 60),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Failed to load tracking information',
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.error),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadOrderDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.warmGold,
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingView() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Delivery estimate card
          _buildDeliveryEstimateCard(),

          // Map view
          _buildMapView(),

          // Detailed tracking timeline
          _buildDetailedTrackingTimeline(),

          // Order summary
          _buildOrderSummary(),
        ],
      ),
    );
  }

  Widget _buildDeliveryEstimateCard() {
    final currentStatus =
        _trackingStatuses
            .lastWhere(
              (status) => status.isCompleted,
              orElse: () => _trackingStatuses.first,
            )
            .status;

    final bool isDelivered = _order?.isDelivered ?? false;

    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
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
                      'Live Status',
                      style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                    ),
                    _buildStatusBadge(currentStatus, isDelivered),
                  ],
                ),
                const SizedBox(height: 16),
                if (!isDelivered && _estimatedDeliveryDate != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated Arrival',
                        style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            DateFormat('EEEE, MMM d').format(_estimatedDeliveryDate!),
                            style: AppDesignSystem.bodyLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('h:mm a').format(_estimatedDeliveryDate!),
                            style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_deliveryTimeRemaining.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined, size: 16, color: AppDesignSystem.warmBrown),
                              const SizedBox(width: 6),
                              Text(
                                'Approximately $_deliveryTimeRemaining away',
                                style: AppDesignSystem.labelMedium.copyWith(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                if (isDelivered && _order?.deliveredAt != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Completed On',
                        style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            DateFormat('EEEE, MMM d').format(_order!.deliveredAt!),
                            style: AppDesignSystem.bodyLarge.copyWith(fontWeight: FontWeight.w900, color: Colors.green),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('h:mm a').format(_order!.deliveredAt!),
                            style: AppDesignSystem.bodyMedium.copyWith(color: Colors.green.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isDelivered) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDelivered ? Colors.green.withValues(alpha: 0.1) : AppDesignSystem.warmGold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDelivered ? Colors.green.withValues(alpha: 0.3) : AppDesignSystem.warmGold.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: isDelivered ? Colors.green : AppDesignSystem.warmGold,
          fontWeight: FontWeight.w900,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildMapView() {
    if (_courierLocation == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 15,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _courierLocation ?? const LatLng(0, 0),
                initialZoom: 12.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                  subdomains: const ['a', 'b', 'c'],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _warehouseLocation,
                      child: const _MapMarker(icon: Icons.inventory_2_rounded, color: AppDesignSystem.warmBrown),
                    ),
                    Marker(
                      point: _deliveryLocation,
                      child: const _MapMarker(icon: Icons.home_rounded, color: Colors.green),
                    ),
                    Marker(
                      point: _courierLocation!,
                      width: 45,
                      height: 45,
                      child: _CourierMarker(),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.my_location_rounded, color: AppDesignSystem.warmBrown, size: 20),
                      onPressed: () {
                        if (_courierLocation != null) {
                          _mapController.move(_courierLocation!, 13.0);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedTrackingTimeline() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tracking Ledger',
                  style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                ),
                const SizedBox(height: 24),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _trackingStatuses.length,
                  itemBuilder: (ctx, i) {
                    final status = _trackingStatuses[i];
                    final isLast = i == _trackingStatuses.length - 1;
                    final bool isLead = status.isCompleted && (isLast || !_trackingStatuses[i+1].isCompleted);

                    return TimelineTile(
                      isFirst: i == 0,
                      isLast: isLast,
                      indicatorStyle: IndicatorStyle(
                        width: 32,
                        height: 32,
                        indicator: Container(
                          decoration: BoxDecoration(
                            color: status.isCompleted ? AppDesignSystem.warmGold : Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: status.isCompleted ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.2),
                              width: 2,
                            ),
                            boxShadow: isLead ? [
                              BoxShadow(color: AppDesignSystem.warmGold.withValues(alpha: 0.4), blurRadius: 10)
                            ] : null,
                          ),
                          child: Icon(
                            status.icon, 
                            color: status.isCompleted ? Colors.black87 : AppDesignSystem.warmBrown.withValues(alpha: 0.3), 
                            size: 14
                          ),
                        ),
                      ),
                      beforeLineStyle: LineStyle(
                        color: status.isCompleted ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.1),
                        thickness: 2,
                      ),
                      afterLineStyle: LineStyle(
                        color: i < _trackingStatuses.length - 1 && _trackingStatuses[i + 1].isCompleted
                            ? AppDesignSystem.warmGold
                            : AppDesignSystem.warmGold.withValues(alpha: 0.1),
                        thickness: 2,
                      ),
                      endChild: Container(
                        constraints: const BoxConstraints(minHeight: 80),
                        padding: const EdgeInsets.fromLTRB(16, 12, 0, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  status.status,
                                  style: AppDesignSystem.bodyMedium.copyWith(
                                    fontWeight: status.isCompleted ? FontWeight.w900 : FontWeight.w600,
                                    color: status.isCompleted ? AppDesignSystem.warmBrown : AppDesignSystem.warmBrown.withValues(alpha: 0.4),
                                  ),
                                ),
                                if (status.time != null)
                                  Text(
                                    DateFormat('h:mm a').format(status.time!),
                                    style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              status.description,
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: status.isCompleted ? AppDesignSystem.warmBrown.withValues(alpha: 0.7) : AppDesignSystem.warmBrown.withValues(alpha: 0.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
              color: Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Recap',
                  style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmBrown),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildSummaryItem('Placed', DateFormat('MMM d').format(_order!.createdAt)),
                    _buildSummaryItem('Items', '${_order!.orderItems.length} Vol'),
                    _buildSummaryItem(
                      'Grand Total',
                      PriceDisplay(
                        _order!.totalPrice,
                        sourceCurrency: 'ETB',
                        style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.warmGold),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32, color: AppDesignSystem.warmGold, thickness: 0.2),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OrderDetailsScreen(orderId: widget.orderId),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Inspect Manifest',
                          style: AppDesignSystem.labelLarge.copyWith(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.receipt_long_rounded, size: 16, color: AppDesignSystem.warmBrown),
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
          Text(label, style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmBrown.withValues(alpha: 0.6))),
          const SizedBox(height: 4),
          if (value is Widget) value else Text(
            value.toString(),
            style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.warmBrown),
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
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            border: Border(top: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2))),
          ),
          child: Row(
            children: [
              const Icon(Icons.support_agent_rounded, color: AppDesignSystem.warmBrown),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Assistance required?',
                  style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppDesignSystem.warmBrown),
                ),
              ),
              TextButton(
                onPressed: _contactSupport,
                style: TextButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmGold,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Connect Support', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapMarker extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _MapMarker({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8)],
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }
}

class _CourierMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 30,
          height: 30,
          decoration: const BoxDecoration(
            color: AppDesignSystem.warmGold,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: const Icon(Icons.delivery_dining_rounded, color: Colors.black, size: 18),
        ),
      ],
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
