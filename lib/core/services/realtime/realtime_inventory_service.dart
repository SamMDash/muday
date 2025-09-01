import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/services/websocket/websocket_service.dart';
import 'package:zemen/features/notifications/services/push_notification_service.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/services/database/offline_storage_service.dart';

/// Service for handling real-time inventory updates
class RealTimeInventoryService {
  static RealTimeInventoryService? _instance;
  static RealTimeInventoryService get instance => _instance ??= RealTimeInventoryService._internal();
  
  RealTimeInventoryService._internal();
  
  final Map<String, StreamController<InventoryUpdate>> _productControllers = {};
  final Map<String, InventoryUpdate> _productInventoryCache = {};
  final Set<String> _subscribedProducts = {};
  
  StreamSubscription? _webSocketSubscription;
  bool _isInitialized = false;
  
  /// Initialize the real-time inventory service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Connect to WebSocket if not already connected
      if (!WebSocketService.instance.isConnected) {
        await WebSocketService.instance.connect();
      }
      
      // Subscribe to inventory updates from WebSocket
      _webSocketSubscription = WebSocketService.instance
          .subscribe(WebSocketEventTypes.inventoryUpdate)
          .listen(_handleInventoryUpdate);
      
      // Subscribe to product price updates
      WebSocketService.instance
          .subscribe(WebSocketEventTypes.productPriceUpdate)
          .listen(_handlePriceUpdate);
      
      _isInitialized = true;
      
      if (kDebugMode) {
        print('Real-time inventory service initialized');
      }
      
      AnalyticsService.instance.logEvent('realtime_inventory_initialized');
      
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing real-time inventory service: $e');
      }
      
      AnalyticsService.instance.logEvent('realtime_inventory_init_error', parameters: {
        'error': e.toString(),
      });
    }
  }
  
  /// Subscribe to inventory updates for a specific product
  Stream<InventoryUpdate> subscribeToProduct(String productId) {
    if (!_productControllers.containsKey(productId)) {
      _productControllers[productId] = StreamController<InventoryUpdate>.broadcast();
    }
    
    // Add to subscribed products set
    _subscribedProducts.add(productId);
    
    // Request subscription via WebSocket
    WebSocketService.instance.send({
      'type': 'subscribe_product_inventory',
      'productId': productId,
    });
    
    // Send cached data if available
    final cachedUpdate = _productInventoryCache[productId];
    if (cachedUpdate != null) {
      _productControllers[productId]!.add(cachedUpdate);
    }
    
    return _productControllers[productId]!.stream;
  }
  
  /// Unsubscribe from inventory updates for a specific product
  void unsubscribeFromProduct(String productId) {
    // Remove from subscribed products
    _subscribedProducts.remove(productId);
    
    // Request unsubscription via WebSocket
    WebSocketService.instance.send({
      'type': 'unsubscribe_product_inventory',
      'productId': productId,
    });
    
    // Close and remove the controller
    _productControllers[productId]?.close();
    _productControllers.remove(productId);
    
    // Remove from cache
    _productInventoryCache.remove(productId);
  }
  
  /// Subscribe to inventory updates for multiple products
  void subscribeToProducts(List<String> productIds) {
    for (final productId in productIds) {
      subscribeToProduct(productId);
    }
  }
  
  /// Unsubscribe from multiple products
  void unsubscribeFromProducts(List<String> productIds) {
    for (final productId in productIds) {
      unsubscribeFromProduct(productId);
    }
  }
  
  /// Handle inventory update from WebSocket
  void _handleInventoryUpdate(Map<String, dynamic> data) {
    try {
      final inventoryData = data['data'] as Map<String, dynamic>? ?? data;
      final productId = inventoryData['productId'] as String;
      
      final update = InventoryUpdate(
        productId: productId,
        countInStock: inventoryData['countInStock'] as int,
        price: inventoryData['price']?.toDouble(),
        discount: inventoryData['discount']?.toDouble(),
        lastUpdated: DateTime.tryParse(inventoryData['lastUpdated'] ?? '') ?? DateTime.now(),
      );
      
      // Cache the update
      _productInventoryCache[productId] = update;
      
      // Emit to subscribers
      if (_productControllers.containsKey(productId)) {
        _productControllers[productId]!.add(update);
      }
      
      // Update local storage
      _updateLocalStorage(update);
      
      // Show notification if product is low in stock
      _checkLowStockNotification(update);
      
      if (kDebugMode) {
        print('Inventory update for $productId: ${update.countInStock} in stock');
      }
      
      AnalyticsService.instance.logEvent('inventory_update_received', parameters: {
        'product_id': productId,
        'count_in_stock': update.countInStock,
        'price': update.price ?? 0,
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('Error handling inventory update: $e');
      }
    }
  }
  
  /// Handle price update from WebSocket
  void _handlePriceUpdate(Map<String, dynamic> data) {
    try {
      final priceData = data['data'] as Map<String, dynamic>? ?? data;
      final productId = priceData['productId'] as String;
      
      final update = PriceUpdate(
        productId: productId,
        price: priceData['price']?.toDouble() ?? 0.0,
        oldPrice: priceData['oldPrice']?.toDouble(),
        discount: priceData['discount']?.toDouble(),
        lastUpdated: DateTime.tryParse(priceData['lastUpdated'] ?? '') ?? DateTime.now(),
      );
      
      if (kDebugMode) {
        print('Price update for $productId: \$${update.price}');
      }
      
      AnalyticsService.instance.logEvent('price_update_received', parameters: {
        'product_id': productId,
        'new_price': update.price,
        'old_price': update.oldPrice ?? 0,
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('Error handling price update: $e');
      }
    }
  }
  
  /// Update local storage with inventory data
  Future<void> _updateLocalStorage(InventoryUpdate update) async {
    try {
      final offlineStorage = OfflineStorageService.instance;
      
      // Update product inventory in local database
      await offlineStorage.updateProductInventory(
        update.productId,
        update.countInStock,
        update.price,
        update.discount,
      );
      
    } catch (e) {
      if (kDebugMode) {
        print('Error updating local storage: $e');
      }
    }
  }
  
  /// Check if product is low in stock and show notification
  void _checkLowStockNotification(InventoryUpdate update) {
    const lowStockThreshold = 10; // Configure as needed
    
    if (update.countInStock <= lowStockThreshold && update.countInStock > 0) {
      // Send local notification about low stock
      _sendLowStockNotification(update);
    } else if (update.countInStock == 0) {
      // Send out of stock notification
      _sendOutOfStockNotification(update);
    }
  }
  
  /// Send low stock notification
  void _sendLowStockNotification(InventoryUpdate update) {
    // This would trigger a local notification
    // Implementation depends on how notifications are handled in the app
    if (kDebugMode) {
      print('Low stock notification for ${update.productId}: ${update.countInStock} remaining');
    }
  }
  
  /// Send out of stock notification
  void _sendOutOfStockNotification(InventoryUpdate update) {
    // This would trigger a local notification
    if (kDebugMode) {
      print('Out of stock notification for ${update.productId}');
    }
  }
  
  /// Get cached inventory for a product
  InventoryUpdate? getCachedInventory(String productId) {
    return _productInventoryCache[productId];
  }
  
  /// Get all cached inventory data
  Map<String, InventoryUpdate> get cachedInventory => Map.unmodifiable(_productInventoryCache);
  
  /// Get subscribed products
  Set<String> get subscribedProducts => Set.unmodifiable(_subscribedProducts);
  
  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
  
  /// Dispose all resources
  void dispose() {
    _webSocketSubscription?.cancel();
    
    // Close all product controllers
    for (final controller in _productControllers.values) {
      controller.close();
    }
    _productControllers.clear();
    
    // Clear cache and subscriptions
    _productInventoryCache.clear();
    _subscribedProducts.clear();
    
    _isInitialized = false;
  }
}

/// Model for inventory updates
class InventoryUpdate {
  final String productId;
  final int countInStock;
  final double? price;
  final double? discount;
  final DateTime lastUpdated;
  
  InventoryUpdate({
    required this.productId,
    required this.countInStock,
    this.price,
    this.discount,
    required this.lastUpdated,
  });
  
  Map<String, dynamic> toJson() => {
    'productId': productId,
    'countInStock': countInStock,
    'price': price,
    'discount': discount,
    'lastUpdated': lastUpdated.toIso8601String(),
  };
  
  factory InventoryUpdate.fromJson(Map<String, dynamic> json) => InventoryUpdate(
    productId: json['productId'],
    countInStock: json['countInStock'],
    price: json['price']?.toDouble(),
    discount: json['discount']?.toDouble(),
    lastUpdated: DateTime.parse(json['lastUpdated']),
  );
  
  @override
  String toString() => 'InventoryUpdate(productId: $productId, countInStock: $countInStock, price: $price, discount: $discount, lastUpdated: $lastUpdated)';
}

/// Model for price updates
class PriceUpdate {
  final String productId;
  final double price;
  final double? oldPrice;
  final double? discount;
  final DateTime lastUpdated;
  
  PriceUpdate({
    required this.productId,
    required this.price,
    this.oldPrice,
    this.discount,
    required this.lastUpdated,
  });
  
  /// Check if price has decreased
  bool get isPriceDecrease => oldPrice != null && price < oldPrice!;
  
  /// Check if price has increased  
  bool get isPriceIncrease => oldPrice != null && price > oldPrice!;
  
  /// Get price change percentage
  double? get priceChangePercentage {
    if (oldPrice == null || oldPrice == 0) return null;
    return ((price - oldPrice!) / oldPrice!) * 100;
  }
  
  Map<String, dynamic> toJson() => {
    'productId': productId,
    'price': price,
    'oldPrice': oldPrice,
    'discount': discount,
    'lastUpdated': lastUpdated.toIso8601String(),
  };
  
  factory PriceUpdate.fromJson(Map<String, dynamic> json) => PriceUpdate(
    productId: json['productId'],
    price: json['price']?.toDouble() ?? 0.0,
    oldPrice: json['oldPrice']?.toDouble(),
    discount: json['discount']?.toDouble(),
    lastUpdated: DateTime.parse(json['lastUpdated']),
  );
}