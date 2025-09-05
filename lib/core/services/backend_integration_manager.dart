import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/core/services/graphql/graphql_service.dart';
import 'package:zemen/core/services/websocket/websocket_service.dart';
import 'package:zemen/core/services/realtime/realtime_inventory_service.dart';
import 'package:zemen/core/services/realtime/realtime_order_service.dart';
import 'package:zemen/features/notifications/services/push_notification_service.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/services/synchronization/sync_service.dart';
import 'package:zemen/core/services/database/offline_storage_service.dart';

/// Central service for managing all backend integrations
class BackendIntegrationManager {
  static BackendIntegrationManager? _instance;
  static BackendIntegrationManager get instance => _instance ??= BackendIntegrationManager._internal();
  
  BackendIntegrationManager._internal();
  
  bool _isInitialized = false;
  bool _isInitializing = false;
  
  // Service instances
  late final ApiService _apiService;
  late final GraphQLService _graphqlService;
  late final WebSocketService _webSocketService;
  late final RealTimeInventoryService _realtimeInventoryService;
  late final RealTimeOrderService _realtimeOrderService;
  late final PushNotificationService _pushNotificationService;
  late final AnalyticsService _analyticsService;
  late final SyncService _syncService;
  late final OfflineStorageService _offlineStorageService;
  
  /// Initialize all backend services
  Future<void> initialize() async {
    if (_isInitialized || _isInitializing) return;
    
    _isInitializing = true;
    
    try {
      if (kDebugMode) {
        print('Initializing Backend Integration Manager...');
      }
      
      // Initialize services in order of dependency
      await _initializeServices();
      
      _isInitialized = true;
      _isInitializing = false;
      
      if (kDebugMode) {
        print('Backend Integration Manager initialized successfully');
      }
      
      // Track initialization success
      _analyticsService.logEvent('backend_integration_initialized', parameters: {
        'success': true,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
    } catch (e) {
      _isInitializing = false;
      
      if (kDebugMode) {
        print('Error initializing Backend Integration Manager: $e');
      }
      
      // Track initialization failure
      _analyticsService.logEvent('backend_integration_init_error', parameters: {
        'error': e.toString(),
        'timestamp': DateTime.now().toIso8601String(),
      });
      
      rethrow;
    }
  }
  
  /// Initialize all services in the correct order
  Future<void> _initializeServices() async {
    // 1. Initialize offline storage first (required by others)
    _offlineStorageService = OfflineStorageService.instance;
    await _offlineStorageService.initialize();
    
    // 2. Initialize analytics service (for tracking)
    _analyticsService = AnalyticsService.instance;
    await _analyticsService.initialize();
    
    // 3. Initialize API service (REST endpoints)
    _apiService = ApiService();
    
    // 4. Initialize GraphQL service (optional alternative API)
    _graphqlService = GraphQLService.instance;
    await _graphqlService.initialize();
    
    // 5. Initialize WebSocket service (real-time communication)
    _webSocketService = WebSocketService.instance;
    await _webSocketService.connect();
    
    // 6. Initialize push notification service
    _pushNotificationService = PushNotificationService.instance;
    await _pushNotificationService.initialize();
    
    // 7. Initialize real-time inventory service (depends on WebSocket)
    _realtimeInventoryService = RealTimeInventoryService.instance;
    await _realtimeInventoryService.initialize();
    
    // 8. Initialize real-time order service (depends on WebSocket)
    _realtimeOrderService = RealTimeOrderService.instance;
    await _realtimeOrderService.initialize();
    
    // 9. Initialize sync service last (uses other services)
    _syncService = SyncService.instance;
    await _syncService.init();
    
    if (kDebugMode) {
      print('All backend services initialized');
    }
  }
  
  /// Get API service instance
  ApiService get apiService {
    _checkInitialized();
    return _apiService;
  }
  
  /// Get GraphQL service instance
  GraphQLService get graphqlService {
    _checkInitialized();
    return _graphqlService;
  }
  
  /// Get WebSocket service instance
  WebSocketService get webSocketService {
    _checkInitialized();
    return _webSocketService;
  }
  
  /// Get real-time inventory service instance
  RealTimeInventoryService get realtimeInventoryService {
    _checkInitialized();
    return _realtimeInventoryService;
  }

  /// Get real-time order service instance
  RealTimeOrderService get realtimeOrderService {
    _checkInitialized();
    return _realtimeOrderService;
  }
  
  /// Get push notification service instance
  PushNotificationService get pushNotificationService {
    _checkInitialized();
    return _pushNotificationService;
  }
  
  /// Get analytics service instance
  AnalyticsService get analyticsService {
    _checkInitialized();
    return _analyticsService;
  }
  
  /// Get sync service instance
  SyncService get syncService {
    _checkInitialized();
    return _syncService;
  }
  
  /// Get offline storage service instance
  OfflineStorageService get offlineStorageService {
    _checkInitialized();
    return _offlineStorageService;
  }
  
  /// Check if all services are initialized
  void _checkInitialized() {
    if (!_isInitialized) {
      throw StateError('BackendIntegrationManager is not initialized. Call initialize() first.');
    }
  }
  
  /// Get initialization status
  bool get isInitialized => _isInitialized;
  
  /// Get initialization progress
  bool get isInitializing => _isInitializing;
  
  /// Check service health status
  Future<Map<String, bool>> checkServiceHealth() async {
    if (!_isInitialized) {
      return {
        'offline_storage': false,
        'analytics': false,
        'api': false,
        'graphql': false,
        'websocket': false,
        'push_notifications': false,
        'realtime_inventory': false,
        'realtime_orders': false,
        'sync': false,
      };
    }
    
    return {
      'offline_storage': _offlineStorageService.isInitialized,
      'analytics': _analyticsService.isInitialized,
      'api': true, // API service doesn't have initialization check
      'graphql': true, // Assume GraphQL is healthy if initialized
      'websocket': _webSocketService.isConnected,
      'push_notifications': _pushNotificationService.isInitialized,
      'realtime_inventory': _realtimeInventoryService.isInitialized,
      'realtime_orders': _realtimeOrderService.isInitialized,
      'sync': true, // Sync service doesn't have health check
    };
  }
  
  /// Reconnect all services
  Future<void> reconnectServices() async {
    try {
      if (kDebugMode) {
        print('Reconnecting backend services...');
      }
      
      // Reconnect WebSocket
      if (!_webSocketService.isConnected) {
        await _webSocketService.connect();
      }
      
      // Reinitialize real-time services if needed
      if (!_realtimeInventoryService.isInitialized) {
        await _realtimeInventoryService.initialize();
      }
      
      if (!_realtimeOrderService.isInitialized) {
        await _realtimeOrderService.initialize();
      }
      
      // Trigger sync to catch up on missed data
      await _syncService.sync();
      
      if (kDebugMode) {
        print('Backend services reconnected successfully');
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('Error reconnecting backend services: $e');
      }
      rethrow;
    }
  }
  
  /// Handle app lifecycle changes
  Future<void> handleAppLifecycleChange(AppLifecycleState state) async {
    if (!_isInitialized) return;
    
    switch (state) {
      case AppLifecycleState.paused:
        // App going to background
        if (kDebugMode) {
          print('App paused - managing backend services');
        }
        break;
        
      case AppLifecycleState.resumed:
        // App coming back to foreground
        if (kDebugMode) {
          print('App resumed - reconnecting backend services');
        }
        await reconnectServices();
        break;
        
      case AppLifecycleState.detached:
        // App being terminated
        dispose();
        break;
        
      default:
        break;
    }
  }
  
  /// Subscribe to notification topics based on user preferences
  Future<void> subscribeToNotificationTopics(Map<String, bool> preferences) async {
    if (!_isInitialized) return;
    
    for (final entry in preferences.entries) {
      if (entry.value) {
        await _pushNotificationService.subscribeToTopic(entry.key);
      } else {
        await _pushNotificationService.unsubscribeFromTopic(entry.key);
      }
    }
  }
  
  /// Track user engagement
  Future<void> trackUserEngagement(String action, Map<String, dynamic>? parameters) async {
    if (!_isInitialized) return;
    
    await _analyticsService.logEvent('user_engagement', parameters: {
      'action': action,
      ...?parameters,
    });
  }
  
  /// Get comprehensive service status
  Future<Map<String, dynamic>> getServiceStatus() async {
    final health = await checkServiceHealth();
    
    return {
      'is_initialized': _isInitialized,
      'is_initializing': _isInitializing,
      'service_health': health,
      'websocket_connected': _isInitialized ? _webSocketService.isConnected : false,
      'fcm_token': _isInitialized ? _pushNotificationService.fcmToken : null,
      'subscribed_products': _isInitialized ? _realtimeInventoryService.subscribedProducts.length : 0,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
  
  /// Dispose all services
  void dispose() {
    if (!_isInitialized) return;
    
    try {
      // Dispose services in reverse order
      _realtimeOrderService.dispose();
      _realtimeInventoryService.dispose();
      _webSocketService.dispose();
      _pushNotificationService.dispose();
      _syncService.dispose();
      _offlineStorageService.dispose();
      // Note: Analytics service disposal is handled internally
      
      _isInitialized = false;
      
      if (kDebugMode) {
        print('Backend Integration Manager disposed');
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('Error disposing Backend Integration Manager: $e');
      }
    }
  }
}

/// App lifecycle state enum for backward compatibility
enum AppLifecycleState {
  resumed,
  inactive,
  paused,
  detached,
}