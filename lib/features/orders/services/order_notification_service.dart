import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:logging/logging.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrderNotificationService {
  static final OrderNotificationService _instance = OrderNotificationService._internal();
  factory OrderNotificationService() => _instance;
  OrderNotificationService._internal();

  final Logger _logger = Logger('OrderNotificationService');
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Initialize Firebase messaging
      await _initializeFirebaseMessaging();

      _isInitialized = true;
      _logger.info('Order notification service initialized successfully');
    } catch (e) {
      _logger.severe('Failed to initialize notification service: $e');
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Request permissions for Android 13+
    await _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  /// Initialize Firebase messaging
  Future<void> _initializeFirebaseMessaging() async {
    // Request permission
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      _logger.info('User granted permission for notifications');
    } else {
      _logger.warning('User declined or has not accepted permission');
    }

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification taps when app is terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  /// Handle notification tap
  void _onNotificationTap(NotificationResponse response) {
    _logger.info('Notification tapped: ${response.payload}');
    
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!);
        final orderId = data['orderId'] as String?;
        
        if (orderId != null) {
          // Navigate to order details - this would need to be handled by the app
          _handleOrderNotificationTap(orderId);
        }
      } catch (e) {
        _logger.warning('Failed to parse notification payload: $e');
      }
    }
  }

  /// Handle order notification tap
  void _handleOrderNotificationTap(String orderId) {
    // Store the navigation intent for the app to handle
    _storeNavigationIntent('order_details', orderId);
  }

  /// Store navigation intent for the app to handle
  Future<void> _storeNavigationIntent(String type, String data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pending_navigation_type', type);
      await prefs.setString('pending_navigation_data', data);
    } catch (e) {
      _logger.warning('Failed to store navigation intent: $e');
    }
  }

  /// Check and handle pending navigation intents
  Future<Map<String, String>?> getPendingNavigationIntent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final type = prefs.getString('pending_navigation_type');
      final data = prefs.getString('pending_navigation_data');
      
      if (type != null && data != null) {
        // Clear the stored intent
        await prefs.remove('pending_navigation_type');
        await prefs.remove('pending_navigation_data');
        
        return {'type': type, 'data': data};
      }
    } catch (e) {
      _logger.warning('Failed to get pending navigation intent: $e');
    }
    return null;
  }

  /// Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    _logger.info('Received foreground message: ${message.messageId}');
    
    if (message.data.isNotEmpty) {
      _showLocalNotification(
        title: message.notification?.title ?? 'Order Update',
        body: message.notification?.body ?? 'Your order has been updated',
        payload: jsonEncode(message.data),
      );
    }
  }

  /// Handle message opened app
  void _handleMessageOpenedApp(RemoteMessage message) {
    _logger.info('Message opened app: ${message.messageId}');
    
    final orderId = message.data['orderId'] as String?;
    if (orderId != null) {
      _handleOrderNotificationTap(orderId);
    }
  }

  /// Show local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'order_updates',
      'Order Updates',
      channelDescription: 'Notifications for order status updates',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }

  /// Send notification for order placed
  Future<void> notifyOrderPlaced(OrderModel order) async {
    await _showLocalNotification(
      title: 'Order Placed Successfully',
      body: 'Your order #${order.shortId} has been placed for ${order.formattedTotal}',
      payload: jsonEncode({'orderId': order.id, 'type': 'order_placed'}),
    );
  }

  /// Send notification for order confirmed
  Future<void> notifyOrderConfirmed(OrderModel order) async {
    await _showLocalNotification(
      title: 'Order Confirmed',
      body: 'Your order #${order.shortId} has been confirmed and is being processed',
      payload: jsonEncode({'orderId': order.id, 'type': 'order_confirmed'}),
    );
  }

  /// Send notification for order shipped
  Future<void> notifyOrderShipped(OrderModel order) async {
    String body = 'Your order #${order.shortId} has been shipped';
    if (order.trackingNumber != null) {
      body += ' with tracking number ${order.trackingNumber}';
    }
    
    await _showLocalNotification(
      title: 'Order Shipped',
      body: body,
      payload: jsonEncode({'orderId': order.id, 'type': 'order_shipped'}),
    );
  }

  /// Send notification for order delivered
  Future<void> notifyOrderDelivered(OrderModel order) async {
    await _showLocalNotification(
      title: 'Order Delivered',
      body: 'Your order #${order.shortId} has been delivered successfully',
      payload: jsonEncode({'orderId': order.id, 'type': 'order_delivered'}),
    );
  }

  /// Send notification for order cancelled
  Future<void> notifyOrderCancelled(OrderModel order) async {
    await _showLocalNotification(
      title: 'Order Cancelled',
      body: 'Your order #${order.shortId} has been cancelled. Refund will be processed shortly.',
      payload: jsonEncode({'orderId': order.id, 'type': 'order_cancelled'}),
    );
  }

  /// Send notification for return request
  Future<void> notifyReturnRequested(OrderModel order) async {
    await _showLocalNotification(
      title: 'Return Request Submitted',
      body: 'Your return request for order #${order.shortId} has been submitted and is being reviewed',
      payload: jsonEncode({'orderId': order.id, 'type': 'return_requested'}),
    );
  }

  /// Send notification for return approved
  Future<void> notifyReturnApproved(OrderModel order) async {
    await _showLocalNotification(
      title: 'Return Approved',
      body: 'Your return request for order #${order.shortId} has been approved. Check your email for return instructions.',
      payload: jsonEncode({'orderId': order.id, 'type': 'return_approved'}),
    );
  }

  /// Send notification for payment reminder
  Future<void> notifyPaymentReminder(OrderModel order) async {
    await _showLocalNotification(
      title: 'Payment Reminder',
      body: 'Payment for order #${order.shortId} is still pending. Complete your payment to avoid cancellation.',
      payload: jsonEncode({'orderId': order.id, 'type': 'payment_reminder'}),
    );
  }

  /// Send custom notification
  Future<void> sendCustomNotification({
    required String title,
    required String body,
    String? orderId,
    Map<String, dynamic>? extraData,
  }) async {
    final payload = <String, dynamic>{
      'type': 'custom',
      if (orderId != null) 'orderId': orderId,
      if (extraData != null) ...extraData,
    };

    await _showLocalNotification(
      title: title,
      body: body,
      payload: jsonEncode(payload),
    );
  }

  /// Schedule notification for future delivery
  Future<void> scheduleNotification({
    required DateTime scheduledDate,
    required String title,
    required String body,
    String? orderId,
  }) async {
    // This would be implemented with a proper scheduling system
    // For now, we'll just show immediately if the date is in the past
    if (scheduledDate.isBefore(DateTime.now())) {
      await _showLocalNotification(
        title: title,
        body: body,
        payload: jsonEncode({
          'orderId': orderId,
          'type': 'scheduled',
        }),
      );
    }
  }

  /// Get Firebase messaging token
  Future<String?> getMessagingToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      _logger.warning('Failed to get messaging token: $e');
      return null;
    }
  }

  /// Subscribe to topic for order updates
  Future<void> subscribeToOrderUpdates(String userId) async {
    try {
      await _messaging.subscribeToTopic('user_$userId');
      _logger.info('Subscribed to order updates for user: $userId');
    } catch (e) {
      _logger.warning('Failed to subscribe to order updates: $e');
    }
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromOrderUpdates(String userId) async {
    try {
      await _messaging.unsubscribeFromTopic('user_$userId');
      _logger.info('Unsubscribed from order updates for user: $userId');
    } catch (e) {
      _logger.warning('Failed to unsubscribe from order updates: $e');
    }
  }
}

/// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final logger = Logger('BackgroundMessageHandler');
  logger.info('Handling background message: ${message.messageId}');
  
  // Handle the background message
  // You can save to local storage, update badge count, etc.
}