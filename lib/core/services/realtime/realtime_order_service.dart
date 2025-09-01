import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/services/websocket/websocket_service.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';

/// Service for handling real-time order updates
class RealTimeOrderService {
  static RealTimeOrderService? _instance;
  static RealTimeOrderService get instance => _instance ??= RealTimeOrderService._internal();
  
  RealTimeOrderService._internal();
  
  final Map<String, StreamController<OrderUpdate>> _orderControllers = {};
  final Map<String, OrderUpdate> _orderCache = {};
  final Set<String> _subscribedOrders = {};
  
  StreamSubscription? _webSocketSubscription;
  bool _isInitialized = false;
  
  /// Initialize the real-time order service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Connect to WebSocket if not already connected
      if (!WebSocketService.instance.isConnected) {
        await WebSocketService.instance.connect();
      }
      
      // Subscribe to order status updates from WebSocket
      _webSocketSubscription = WebSocketService.instance
          .subscribe(WebSocketEventTypes.orderStatusUpdate)
          .listen(_handleOrderUpdate);
      
      _isInitialized = true;
      
      if (kDebugMode) {
        print('Real-time order service initialized');
      }
      
      AnalyticsService.instance.logEvent('realtime_order_service_initialized');
      
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing real-time order service: $e');
      }
      
      AnalyticsService.instance.logEvent('realtime_order_service_init_error', parameters: {
        'error': e.toString(),
      });
    }
  }
  
  /// Subscribe to order updates for a specific order
  Stream<OrderUpdate> subscribeToOrder(String orderId) {
    if (!_orderControllers.containsKey(orderId)) {
      _orderControllers[orderId] = StreamController<OrderUpdate>.broadcast();
    }
    
    // Add to subscribed orders set
    _subscribedOrders.add(orderId);
    
    // Request subscription via WebSocket
    WebSocketService.instance.send({
      'type': 'subscribe_order',
      'orderId': orderId,
    });
    
    // Send cached data if available
    final cachedUpdate = _orderCache[orderId];
    if (cachedUpdate != null) {
      _orderControllers[orderId]!.add(cachedUpdate);
    }
    
    return _orderControllers[orderId]!.stream;
  }
  
  /// Unsubscribe from order updates
  void unsubscribeFromOrder(String orderId) {
    // Remove from subscribed orders
    _subscribedOrders.remove(orderId);
    
    // Request unsubscription via WebSocket
    WebSocketService.instance.send({
      'type': 'unsubscribe_order',
      'orderId': orderId,
    });
    
    // Close and remove the controller
    _orderControllers[orderId]?.close();
    _orderControllers.remove(orderId);
    
    // Remove from cache
    _orderCache.remove(orderId);
  }
  
  /// Subscribe to all user orders
  void subscribeToUserOrders() {
    WebSocketService.instance.send({
      'type': 'subscribe_user_orders',
    });
  }
  
  /// Unsubscribe from all user orders
  void unsubscribeFromUserOrders() {
    WebSocketService.instance.send({
      'type': 'unsubscribe_user_orders',
    });
    
    // Clear all subscriptions
    for (final orderId in List.from(_subscribedOrders)) {
      unsubscribeFromOrder(orderId);
    }
  }
  
  /// Handle order update from WebSocket
  void _handleOrderUpdate(Map<String, dynamic> data) {
    try {
      final orderData = data['data'] as Map<String, dynamic>? ?? data;
      final orderId = orderData['orderId'] as String;
      
      final update = OrderUpdate(
        orderId: orderId,
        status: orderData['status'] as String,
        trackingNumber: orderData['trackingNumber'] as String?,
        estimatedDelivery: orderData['estimatedDelivery'] != null
            ? DateTime.tryParse(orderData['estimatedDelivery'])
            : null,
        location: orderData['location'] != null
            ? OrderLocation.fromJson(orderData['location'])
            : null,
        timeline: orderData['timeline'] != null
            ? (orderData['timeline'] as List)
                .map((item) => OrderTimelineItem.fromJson(item))
                .toList()
            : [],
        metadata: orderData['metadata'] as Map<String, dynamic>?,
        updatedAt: DateTime.tryParse(orderData['updatedAt'] ?? '') ?? DateTime.now(),
      );
      
      // Cache the update
      _orderCache[orderId] = update;
      
      // Emit to subscribers
      if (_orderControllers.containsKey(orderId)) {
        _orderControllers[orderId]!.add(update);
      }
      
      if (kDebugMode) {
        print('Order update for $orderId: ${update.status}');
      }
      
      AnalyticsService.instance.logEvent('order_update_received', parameters: {
        'order_id': orderId,
        'status': update.status,
        'has_tracking': update.trackingNumber != null,
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('Error handling order update: $e');
      }
    }
  }
  
  /// Get cached order update
  OrderUpdate? getCachedOrderUpdate(String orderId) {
    return _orderCache[orderId];
  }
  
  /// Get all cached order updates
  Map<String, OrderUpdate> get cachedOrderUpdates => Map.unmodifiable(_orderCache);
  
  /// Get subscribed orders
  Set<String> get subscribedOrders => Set.unmodifiable(_subscribedOrders);
  
  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
  
  /// Dispose all resources
  void dispose() {
    _webSocketSubscription?.cancel();
    
    // Close all order controllers
    for (final controller in _orderControllers.values) {
      controller.close();
    }
    _orderControllers.clear();
    
    // Clear cache and subscriptions
    _orderCache.clear();
    _subscribedOrders.clear();
    
    _isInitialized = false;
  }
}

/// Model for order updates
class OrderUpdate {
  final String orderId;
  final String status;
  final String? trackingNumber;
  final DateTime? estimatedDelivery;
  final OrderLocation? location;
  final List<OrderTimelineItem> timeline;
  final Map<String, dynamic>? metadata;
  final DateTime updatedAt;
  
  OrderUpdate({
    required this.orderId,
    required this.status,
    this.trackingNumber,
    this.estimatedDelivery,
    this.location,
    this.timeline = const [],
    this.metadata,
    required this.updatedAt,
  });
  
  /// Check if order is delivered
  bool get isDelivered => status.toLowerCase() == 'delivered';
  
  /// Check if order is out for delivery
  bool get isOutForDelivery => status.toLowerCase() == 'out_for_delivery';
  
  /// Check if order is shipped
  bool get isShipped => status.toLowerCase() == 'shipped';
  
  /// Get status display text
  String get statusDisplayText {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Order Pending';
      case 'confirmed':
        return 'Order Confirmed';
      case 'processing':
        return 'Processing Order';
      case 'shipped':
        return 'Shipped';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }
  
  Map<String, dynamic> toJson() => {
    'orderId': orderId,
    'status': status,
    'trackingNumber': trackingNumber,
    'estimatedDelivery': estimatedDelivery?.toIso8601String(),
    'location': location?.toJson(),
    'timeline': timeline.map((item) => item.toJson()).toList(),
    'metadata': metadata,
    'updatedAt': updatedAt.toIso8601String(),
  };
  
  factory OrderUpdate.fromJson(Map<String, dynamic> json) => OrderUpdate(
    orderId: json['orderId'],
    status: json['status'],
    trackingNumber: json['trackingNumber'],
    estimatedDelivery: json['estimatedDelivery'] != null
        ? DateTime.parse(json['estimatedDelivery'])
        : null,
    location: json['location'] != null
        ? OrderLocation.fromJson(json['location'])
        : null,
    timeline: json['timeline'] != null
        ? (json['timeline'] as List)
            .map((item) => OrderTimelineItem.fromJson(item))
            .toList()
        : [],
    metadata: json['metadata'],
    updatedAt: DateTime.parse(json['updatedAt']),
  );
}

/// Model for order location
class OrderLocation {
  final double latitude;
  final double longitude;
  final String? address;
  final String? city;
  final String? country;
  
  OrderLocation({
    required this.latitude,
    required this.longitude,
    this.address,
    this.city,
    this.country,
  });
  
  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'city': city,
    'country': country,
  };
  
  factory OrderLocation.fromJson(Map<String, dynamic> json) => OrderLocation(
    latitude: json['latitude'].toDouble(),
    longitude: json['longitude'].toDouble(),
    address: json['address'],
    city: json['city'],
    country: json['country'],
  );
}

/// Model for order timeline items
class OrderTimelineItem {
  final String status;
  final String description;
  final DateTime timestamp;
  final String? location;
  final Map<String, dynamic>? metadata;
  
  OrderTimelineItem({
    required this.status,
    required this.description,
    required this.timestamp,
    this.location,
    this.metadata,
  });
  
  Map<String, dynamic> toJson() => {
    'status': status,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'location': location,
    'metadata': metadata,
  };
  
  factory OrderTimelineItem.fromJson(Map<String, dynamic> json) => OrderTimelineItem(
    status: json['status'],
    description: json['description'],
    timestamp: DateTime.parse(json['timestamp']),
    location: json['location'],
    metadata: json['metadata'],
  );
}