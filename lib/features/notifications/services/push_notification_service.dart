import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';

/// Service for handling push notifications using Firebase Cloud Messaging
class PushNotificationService {
  static PushNotificationService? _instance;
  static PushNotificationService get instance => _instance ??= PushNotificationService._internal();
  
  PushNotificationService._internal();
  
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  // Stream controllers for different notification types
  final _notificationStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final _orderUpdateStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final _inventoryUpdateStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final _promotionStreamController = StreamController<Map<String, dynamic>>.broadcast();
  
  bool _isInitialized = false;
  String? _fcmToken;
  
  /// Initialize push notification service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Request permission for notifications
      await _requestPermissions();
      
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Get FCM token
      _fcmToken = await _firebaseMessaging.getToken();
      if (kDebugMode && _fcmToken != null) {
        debugPrint('FCM Token: $_fcmToken');
      }
      
      // Configure FCM
      await _configureFCM();
      
      // Listen for token refresh
      _firebaseMessaging.onTokenRefresh.listen(_onTokenRefresh);
      
      _isInitialized = true;
      
      if (kDebugMode) {
        debugPrint('Push notification service initialized successfully');
      }
      
      // Track initialization
      AnalyticsService.instance.logEvent('push_notifications_initialized');
      
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error initializing push notifications: $e');
      }
      AnalyticsService.instance.logEvent('push_notifications_init_error', parameters: {
        'error': e.toString(),
      });
    }
  }
  
  /// Request notification permissions
  Future<void> _requestPermissions() async {
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    
    if (kDebugMode) {
      debugPrint('Notification permission status: ${settings.authorizationStatus}');
    }
    
    // Track permission status
    AnalyticsService.instance.logEvent('notification_permission_requested', parameters: {
      'status': settings.authorizationStatus.toString(),
    });
  }
  
  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const iosSettings = DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
    
    // Create notification channels for Android
    if (Platform.isAndroid) {
      await _createNotificationChannels();
    }
  }
  
  /// Create Android notification channels
  Future<void> _createNotificationChannels() async {
    const List<AndroidNotificationChannel> channels = [
      AndroidNotificationChannel(
        'order_updates',
        'Order Updates',
        description: 'Notifications about order status changes',
        importance: Importance.high,
        sound: RawResourceAndroidNotificationSound('notification'),
      ),
      AndroidNotificationChannel(
        'inventory_alerts',
        'Inventory Alerts',
        description: 'Notifications about product availability',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'promotions',
        'Promotions',
        description: 'Promotional offers and deals',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'general',
        'General Notifications',
        description: 'General app notifications',
        importance: Importance.defaultImportance,
      ),
    ];
    
    for (final channel in channels) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }
  
  /// Configure Firebase Cloud Messaging
  Future<void> _configureFCM() async {
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);
    
    // Handle notification taps when app is in background or terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
    
    // Check if app was opened from a notification
    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }
  }
  
  /// Handle foreground messages
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    if (kDebugMode) {
      debugPrint('Received foreground message: ${message.messageId}');
    }
    
    // Show local notification for foreground messages
    await _showLocalNotification(message);
    
    // Emit to appropriate stream
    _emitNotificationToStream(message);
    
    // Track notification received
    AnalyticsService.instance.logEvent('push_notification_received', parameters: {
      'message_id': message.messageId ?? '',
      'notification_type': message.data['type'] ?? 'general',
      'foreground': true,
    });
  }
  
  /// Handle background messages
  static Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    if (kDebugMode) {
      debugPrint('Received background message: ${message.messageId}');
    }
    
    // Track background notification
    AnalyticsService.instance.logEvent('push_notification_received', parameters: {
      'message_id': message.messageId ?? '',
      'notification_type': message.data['type'] ?? 'general',
      'background': true,
    });
  }
  
  /// Handle notification tap
  Future<void> _handleNotificationTap(RemoteMessage message) async {
    if (kDebugMode) {
      debugPrint('Notification tapped: ${message.messageId}');
    }
    
    // Emit to general notification stream
    _notificationStreamController.add({
      'type': 'notification_tapped',
      'message': message.toMap(),
    });
    
    // Track notification tap
    AnalyticsService.instance.logEvent('push_notification_tapped', parameters: {
      'message_id': message.messageId ?? '',
      'notification_type': message.data['type'] ?? 'general',
    });
  }
  
  /// Handle local notification tap
  void _onNotificationTapped(NotificationResponse response) {
    if (kDebugMode) {
      debugPrint('Local notification tapped: ${response.id}');
    }
    
    // Parse payload and emit to appropriate stream
    if (response.payload != null) {
      try {
        final Map<String, dynamic> payload = Map<String, dynamic>.from(
          Uri.splitQueryString(response.payload!),
        );
        
        _notificationStreamController.add({
          'type': 'local_notification_tapped',
          'payload': payload,
        });
        
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error parsing notification payload: $e');
        }
      }
    }
  }
  
  /// Show local notification
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    
    final notificationType = message.data['type'] ?? 'general';
    String channelId = 'general';
    
    // Determine channel based on notification type
    switch (notificationType) {
      case 'order_update':
        channelId = 'order_updates';
        break;
      case 'inventory_alert':
        channelId = 'inventory_alerts';
        break;
      case 'promotion':
        channelId = 'promotions';
        break;
      default:
        channelId = 'general';
    }
    
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelId.replaceAll('_', ' ').toUpperCase(),
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    // Create payload for local notification
    final payload = Uri(queryParameters: message.data).query;
    
    await _localNotifications.show(
      message.hashCode,
      notification.title,
      notification.body,
      platformDetails,
      payload: payload,
    );
  }
  
  /// Emit notification to appropriate stream
  void _emitNotificationToStream(RemoteMessage message) {
    final notificationData = {
      'id': message.messageId,
      'title': message.notification?.title,
      'body': message.notification?.body,
      'data': message.data,
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    // Emit to general stream
    _notificationStreamController.add(notificationData);
    
    // Emit to specific type streams
    final type = message.data['type'];
    switch (type) {
      case 'order_update':
        _orderUpdateStreamController.add(notificationData);
        break;
      case 'inventory_alert':
        _inventoryUpdateStreamController.add(notificationData);
        break;
      case 'promotion':
        _promotionStreamController.add(notificationData);
        break;
    }
  }
  
  /// Handle token refresh
  void _onTokenRefresh(String newToken) {
    _fcmToken = newToken;
    if (kDebugMode) {
      debugPrint('FCM Token refreshed: $newToken');
    }
    
    // TODO: Send new token to backend
    _sendTokenToBackend(newToken);
    
    // Track token refresh
    AnalyticsService.instance.logEvent('fcm_token_refreshed');
  }
  
  /// Send FCM token to backend
  Future<void> _sendTokenToBackend(String token) async {
    try {
      // TODO: Implement API call to send token to backend
      // This would typically be an endpoint like POST /api/users/fcm-token
      
      if (kDebugMode) {
        debugPrint('Sending FCM token to backend: $token');
      }
      
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error sending FCM token to backend: $e');
      }
    }
  }
  
  /// Subscribe to notification topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      if (kDebugMode) {
        debugPrint('Subscribed to topic: $topic');
      }
      
      AnalyticsService.instance.logEvent('notification_topic_subscribed', parameters: {
        'topic': topic,
      });
      
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error subscribing to topic $topic: $e');
      }
    }
  }
  
  /// Unsubscribe from notification topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      if (kDebugMode) {
        debugPrint('Unsubscribed from topic: $topic');
      }
      
      AnalyticsService.instance.logEvent('notification_topic_unsubscribed', parameters: {
        'topic': topic,
      });
      
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error unsubscribing from topic $topic: $e');
      }
    }
  }
  
  /// Get notification preferences
  Future<Map<String, bool>> getNotificationPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'order_updates': prefs.getBool('notify_order_updates') ?? true,
      'inventory_alerts': prefs.getBool('notify_inventory_alerts') ?? true,
      'promotions': prefs.getBool('notify_promotions') ?? true,
      'general': prefs.getBool('notify_general') ?? true,
    };
  }
  
  /// Update notification preference
  Future<void> updateNotificationPreference(String type, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notify_$type', enabled);
    
    // Subscribe/unsubscribe from topics based on preference
    if (enabled) {
      await subscribeToTopic(type);
    } else {
      await unsubscribeFromTopic(type);
    }
  }
  
  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    await _localNotifications.cancelAll();
  }
  
  /// Get FCM token
  String? get fcmToken => _fcmToken;
  
  /// Get notification streams
  Stream<Map<String, dynamic>> get notificationStream => _notificationStreamController.stream;
  Stream<Map<String, dynamic>> get orderUpdateStream => _orderUpdateStreamController.stream;
  Stream<Map<String, dynamic>> get inventoryUpdateStream => _inventoryUpdateStreamController.stream;
  Stream<Map<String, dynamic>> get promotionStream => _promotionStreamController.stream;
  
  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
  
  /// Dispose all resources
  void dispose() {
    _notificationStreamController.close();
    _orderUpdateStreamController.close();
    _inventoryUpdateStreamController.close();
    _promotionStreamController.close();
  }
}

/// Notification categories for easy management
class NotificationCategories {
  static const String orderUpdates = 'order_updates';
  static const String inventoryAlerts = 'inventory_alerts';
  static const String promotions = 'promotions';
  static const String general = 'general';
  
  static const List<String> all = [
    orderUpdates,
    inventoryAlerts,
    promotions,
    general,
  ];
}