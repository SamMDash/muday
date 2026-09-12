import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      appBar: CustomAppBar(
        title: 'Track Order #${widget.orderId.substring(0, 8).toUpperCase()}',
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? _buildErrorView()
              : _buildTrackingView(),
      bottomNavigationBar: _buildSupportSection(),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 60),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Failed to load tracking information',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadOrderDetails,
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

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Delivery Status',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isDelivered
                            ? Colors.green
                            : Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    currentStatus,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!isDelivered && _estimatedDeliveryDate != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Estimated Delivery',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        DateFormat(
                          'EEEE, MMM d',
                        ).format(_estimatedDeliveryDate!),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('h:mm a').format(_estimatedDeliveryDate!),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_deliveryTimeRemaining.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.blue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Arriving in $_deliveryTimeRemaining',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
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
                  const Text(
                    'Delivered On',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        DateFormat('EEEE, MMM d').format(_order!.deliveredAt!),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('h:mm a').format(_order!.deliveredAt!),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 16, color: Colors.green),
                        SizedBox(width: 4),
                        Text(
                          'Package delivered',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w500,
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

  Widget _buildMapView() {
    if (_courierLocation == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 200,
      child: Card(
        clipBehavior: Clip.antiAliasWithSaveLayer,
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
                  urlTemplate:
                      "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                  subdomains: const ['a', 'b', 'c'],
                ),
                MarkerLayer(
                  markers: [
                    // Warehouse marker
                    Marker(
                      point: _warehouseLocation,
                      child: const Icon(
                        Icons.store,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                    // Delivery location marker
                    Marker(
                      point: _deliveryLocation,
                      child: const Icon(
                        Icons.home,
                        color: Colors.green,
                        size: 30,
                      ),
                    ),
                    // Courier marker
                    Marker(
                      point: _courierLocation!,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_shipping,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              bottom: 10,
              right: 10,
              child: FloatingActionButton.small(
                onPressed: () {
                  if (_courierLocation != null) {
                    _mapController.move(_courierLocation!, 13.0);
                  }
                },
                child: const Icon(Icons.my_location, size: 20),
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
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tracking Updates',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _trackingStatuses.length,
                itemBuilder: (ctx, i) {
                  final status = _trackingStatuses[i];
                  final isLast = i == _trackingStatuses.length - 1;

                  return TimelineTile(
                    isFirst: i == 0,
                    isLast: isLast,
                    indicatorStyle: IndicatorStyle(
                      width: 30,
                      height: 30,
                      indicator: Container(
                        decoration: BoxDecoration(
                          color:
                              status.isCompleted ? Colors.green : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(status.icon, color: Colors.white, size: 16),
                      ),
                    ),
                    beforeLineStyle: LineStyle(
                      color:
                          status.isCompleted
                              ? Colors.green
                              : Colors.grey.shade300,
                    ),
                    afterLineStyle: LineStyle(
                      color:
                          i < _trackingStatuses.length - 1 &&
                                  _trackingStatuses[i + 1].isCompleted
                              ? Colors.green
                              : Colors.grey.shade300,
                    ),
                    endChild: Container(
                      constraints: const BoxConstraints(minHeight: 70),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                status.status,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      status.isCompleted
                                          ? Colors.black
                                          : Colors.grey,
                                ),
                              ),
                              if (status.time != null)
                                Text(
                                  DateFormat('h:mm a').format(status.time!),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            status.description,
                            style: TextStyle(
                              fontSize: 13,
                              color:
                                  status.isCompleted
                                      ? Colors.black87
                                      : Colors.grey,
                            ),
                          ),
                          if (status.time != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                DateFormat('EEEE, MMMM d').format(status.time!),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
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
    );
  }

  Widget _buildOrderSummary() {
    if (_order == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order Summary',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Order Date',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('MMM d, yyyy').format(_order!.createdAt),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Items',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_order!.orderItems.length} ${_order!.orderItems.length == 1 ? 'item' : 'items'}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        PriceDisplay(
                          _order!.totalPrice,
                          sourceCurrency: 'ETB',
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
              const Divider(height: 32),
              InkWell(
                onTap: () {
                  // Navigate to full order details
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                              OrderDetailsScreen(orderId: widget.orderId),
                    ),
                  );
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'View Full Order Details',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 16, color: Colors.blue),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupportSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha(51),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.support_agent, color: Colors.blue),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Need help with your order?',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            onPressed: _contactSupport,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Contact Support'),
          ),
        ],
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
