import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

/// Service for managing WebSocket connections for real-time updates
class WebSocketService {
  static WebSocketService? _instance;
  static WebSocketService get instance => _instance ??= WebSocketService._internal();
  
  WebSocketService._internal();
  
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final Map<String, StreamController<Map<String, dynamic>>> _eventControllers = {};
  
  bool _isConnected = false;
  bool _isConnecting = false;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;
  static const Duration _reconnectDelay = Duration(seconds: 5);
  static const Duration _heartbeatInterval = Duration(seconds: 30);
  
  /// Initialize WebSocket connection
  Future<void> connect() async {
    if (_isConnected || _isConnecting) return;
    
    _isConnecting = true;
    
    try {
      final token = await TokenStorage.getToken();
      final wsUrl = '${ApiConfig.baseUrl.replaceFirst('http', 'ws')}/ws';
      
      final uri = Uri.parse('$wsUrl?token=${token ?? ''}');
      
      _channel = IOWebSocketChannel.connect(uri);
      
      _subscription = _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDisconnection,
      );
      
      _isConnected = true;
      _isConnecting = false;
      _reconnectAttempts = 0;
      
      // Start heartbeat to keep connection alive
      _startHeartbeat();
      
      if (kDebugMode) {
        print('WebSocket connected successfully');
      }
      
      // Subscribe to default channels
      _subscribeToDefaultChannels();
      
    } catch (e) {
      _isConnecting = false;
      if (kDebugMode) {
        print('WebSocket connection error: $e');
      }
      _scheduleReconnect();
    }
  }
  
  /// Disconnect WebSocket
  void disconnect() {
    _stopHeartbeat();
    _stopReconnectTimer();
    
    _subscription?.cancel();
    _channel?.sink.close();
    
    _isConnected = false;
    _isConnecting = false;
    _reconnectAttempts = 0;
    
    if (kDebugMode) {
      print('WebSocket disconnected');
    }
  }
  
  /// Send message through WebSocket
  void send(Map<String, dynamic> message) {
    if (!_isConnected || _channel == null) {
      if (kDebugMode) {
        print('WebSocket not connected. Message not sent: $message');
      }
      return;
    }
    
    try {
      _channel!.sink.add(json.encode(message));
    } catch (e) {
      if (kDebugMode) {
        print('Error sending WebSocket message: $e');
      }
    }
  }
  
  /// Subscribe to specific event type
  Stream<Map<String, dynamic>> subscribe(String eventType) {
    if (!_eventControllers.containsKey(eventType)) {
      _eventControllers[eventType] = StreamController<Map<String, dynamic>>.broadcast();
    }
    
    return _eventControllers[eventType]!.stream;
  }
  
  /// Unsubscribe from event type
  void unsubscribe(String eventType) {
    _eventControllers[eventType]?.close();
    _eventControllers.remove(eventType);
  }
  
  /// Handle incoming messages
  void _handleMessage(dynamic message) {
    try {
      final Map<String, dynamic> data = json.decode(message);
      final eventType = data['type'] as String?;
      
      if (eventType == null) return;
      
      // Handle system messages
      if (eventType == 'pong') {
        // Heartbeat response received
        return;
      }
      
      // Emit to subscribers
      if (_eventControllers.containsKey(eventType)) {
        _eventControllers[eventType]!.add(data);
      }
      
      // Emit to generic event controller if it exists
      if (_eventControllers.containsKey('*')) {
        _eventControllers['*']!.add(data);
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('Error handling WebSocket message: $e');
      }
    }
  }
  
  /// Handle WebSocket errors
  void _handleError(dynamic error) {
    if (kDebugMode) {
      print('WebSocket error: $error');
    }
    
    _isConnected = false;
    _scheduleReconnect();
  }
  
  /// Handle WebSocket disconnection
  void _handleDisconnection() {
    if (kDebugMode) {
      print('WebSocket disconnected');
    }
    
    _isConnected = false;
    _stopHeartbeat();
    _scheduleReconnect();
  }
  
  /// Schedule reconnection attempt
  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      if (kDebugMode) {
        print('Max reconnection attempts reached');
      }
      return;
    }
    
    _stopReconnectTimer();
    
    _reconnectTimer = Timer(_reconnectDelay, () {
      _reconnectAttempts++;
      if (kDebugMode) {
        print('Attempting to reconnect WebSocket (attempt $_reconnectAttempts)');
      }
      connect();
    });
  }
  
  /// Stop reconnection timer
  void _stopReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }
  
  /// Start heartbeat to keep connection alive
  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_isConnected) {
        send({'type': 'ping'});
      }
    });
  }
  
  /// Stop heartbeat timer
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }
  
  /// Subscribe to default channels after connection
  void _subscribeToDefaultChannels() {
    // Subscribe to inventory updates
    send({
      'type': 'subscribe',
      'channel': 'inventory_updates',
    });
    
    // Subscribe to order updates for authenticated users
    send({
      'type': 'subscribe', 
      'channel': 'order_updates',
    });
    
    // Subscribe to general notifications
    send({
      'type': 'subscribe',
      'channel': 'notifications',
    });
  }
  
  /// Get connection status
  bool get isConnected => _isConnected;
  
  /// Dispose all resources
  void dispose() {
    disconnect();
    
    // Close all event controllers
    for (final controller in _eventControllers.values) {
      controller.close();
    }
    _eventControllers.clear();
  }
}

/// WebSocket event types for type-safe event handling
class WebSocketEventTypes {
  static const String inventoryUpdate = 'inventory_update';
  static const String orderStatusUpdate = 'order_status_update';
  static const String productPriceUpdate = 'product_price_update';
  static const String notification = 'notification';
  static const String cartUpdate = 'cart_update';
  static const String wishlistUpdate = 'wishlist_update';
  static const String userStatusUpdate = 'user_status_update';
}

/// Models for WebSocket messages
class WebSocketMessage {
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  
  WebSocketMessage({
    required this.type,
    required this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
  
  Map<String, dynamic> toJson() => {
    'type': type,
    'data': data,
    'timestamp': timestamp.toIso8601String(),
  };
  
  factory WebSocketMessage.fromJson(Map<String, dynamic> json) => WebSocketMessage(
    type: json['type'],
    data: json['data'] ?? {},
    timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
  );
}

/// Inventory update message
class InventoryUpdateMessage {
  final String productId;
  final int countInStock;
  final double? price;
  final double? discount;
  final DateTime lastUpdated;
  
  InventoryUpdateMessage({
    required this.productId,
    required this.countInStock,
    this.price,
    this.discount,
    required this.lastUpdated,
  });
  
  factory InventoryUpdateMessage.fromJson(Map<String, dynamic> json) => InventoryUpdateMessage(
    productId: json['productId'],
    countInStock: json['countInStock'],
    price: json['price']?.toDouble(),
    discount: json['discount']?.toDouble(),
    lastUpdated: DateTime.parse(json['lastUpdated']),
  );
}

/// Order status update message
class OrderStatusUpdateMessage {
  final String orderId;
  final String status;
  final String? trackingNumber;
  final Map<String, dynamic>? metadata;
  final DateTime updatedAt;
  
  OrderStatusUpdateMessage({
    required this.orderId,
    required this.status,
    this.trackingNumber,
    this.metadata,
    required this.updatedAt,
  });
  
  factory OrderStatusUpdateMessage.fromJson(Map<String, dynamic> json) => OrderStatusUpdateMessage(
    orderId: json['orderId'],
    status: json['status'],
    trackingNumber: json['trackingNumber'],
    metadata: json['metadata'],
    updatedAt: DateTime.parse(json['updatedAt']),
  );
}