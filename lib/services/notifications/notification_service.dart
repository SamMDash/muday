import 'dart:async';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';

final logger = Logger();

/// A service to handle push notifications in the app
class NotificationService {
  /// Firebase Messaging instance
  final FirebaseMessaging _firebaseMessaging;
  
  /// Local notifications plugin
  final FlutterLocalNotificationsPlugin _localNotifications;

  /// Stream controller for notification taps
  final StreamController<Map<String, dynamic>> _notificationStreamController;
  
  /// Stream for notification tap events
  Stream<Map<String, dynamic>> get notificationStream => _notificationStreamController.stream;
  
  /// Notification permissions status
  bool _hasPermission = false;
  
  /// Topic subscriptions
  final Set<String> _subscribedTopics = {};
  
  /// Singleton instance
  static NotificationService? _instance;

  /// Private constructor
  NotificationService._({
    FirebaseMessaging? firebaseMessaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    StreamController<Map<String, dynamic>>? streamController,
  }) : 
    _firebaseMessaging = firebaseMessaging ?? FirebaseMessaging.instance,
    _localNotifications = localNotifications ?? FlutterLocalNotificationsPlugin(),
    _notificationStreamController = streamController ?? StreamController<Map<String, dynamic>>.broadcast();

  /// Get singleton instance
  static Future<NotificationService> getInstance() async {
    if (_instance == null) {
      _instance = NotificationService._();
      await _instance!._initialize();
    }
    return _instance!;
  }
  
  /// Initialize the notification service
  Future<void> _initialize() async {
    // Setup notification channels for Android
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@drawable/notification_icon');
    
    // Setup notification settings for iOS
    final DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
    );
    
    // Initialize local notifications
    final InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onTapNotification,
    );
    
    // Create notification channel for Android
    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'order_updates',
        'Order Updates',
        description: 'Notifications about your order status',
        importance: Importance.high,
      );
      
      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
    
    // Configure Firebase Messaging
    await _firebaseMessaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    
    // Listen for messages
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedFromBackground);
    FirebaseMessaging.onBackgroundMessage(_backgroundMessageHandler);
    
    // Check initial message (if app was opened from a notification)
    final RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleRemoteMessage(initialMessage);
    }
    
    // Load topic subscriptions
    await _loadSubscribedTopics();
  }
  
  /// Handle foreground messages
  void _onForegroundMessage(RemoteMessage message) {
    // Get notification details
    final RemoteNotification? notification = message.notification;
    final AndroidNotification? android = message.notification?.android;
    
    // Display local notification for Android
    if (notification != null && android != null) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'order_updates',
            'Order Updates',
            channelDescription: 'Notifications about your order status',
            importance: Importance.high,
            priority: Priority.high,
            icon: android.smallIcon,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data.toString(),
      );
    }
    
    // Forward notification data to stream
    _handleRemoteMessage(message);
  }
  
  /// Handle notifications when tapped
  void _onTapNotification(NotificationResponse response) {
    // Extract payload
    final String? payload = response.payload;
    
    if (payload != null) {
      try {
        // Parse and forward to stream
        final Map<String, dynamic> data = Map<String, dynamic>.from(
          payload as Map<dynamic, dynamic>
        );
        _notificationStreamController.add(data);
      } catch (e) {
        logger.e('Error parsing notification payload: $e');
      }
    }
  }
  
  /// Handle iOS local notification tap
  void _onDidReceiveLocalNotification(int id, String? title, String? body, String? payload) {
    logger.i('Received iOS local notification: $title');
    
    // Forward to stream if payload exists
    if (payload != null) {
      try {
        final Map<String, dynamic> data = Map<String, dynamic>.from(
          payload as Map<dynamic, dynamic>
        );
        _notificationStreamController.add(data);
      } catch (e) {
        logger.e('Error parsing iOS notification payload: $e');
      }
    }
  }
  
  /// Handle notification tap from background or terminated state
  void _onMessageOpenedFromBackground(RemoteMessage message) {
    _handleRemoteMessage(message);
  }
  
  /// Process remote message data
  void _handleRemoteMessage(RemoteMessage message) {
    // Extract useful data from message
    final Map<String, dynamic> notificationData = {
      ...message.data,
      'title': message.notification?.title,
      'body': message.notification?.body,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    
    // Add to stream for UI to handle
    _notificationStreamController.add(notificationData);
  }
  
  /// Request permission to show notifications
  Future<bool> requestPermission() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    
    _hasPermission = settings.authorizationStatus == AuthorizationStatus.authorized ||
                    settings.authorizationStatus == AuthorizationStatus.provisional;
    
    return _hasPermission;
  }
  
  /// Check if we have permission to show notifications
  Future<bool> checkPermission() async {
    final NotificationSettings settings = await _firebaseMessaging.getNotificationSettings();
    
    _hasPermission = settings.authorizationStatus == AuthorizationStatus.authorized ||
                    settings.authorizationStatus == AuthorizationStatus.provisional;
    
    return _hasPermission;
  }
  
  /// Get device token for sending targeted notifications
  Future<String?> getToken() async {
    return await _firebaseMessaging.getToken();
  }
  
  /// Subscribe to order updates for a specific order
  Future<void> subscribeToOrderUpdates(String orderId) async {
    final topic = 'order_$orderId';
    await _subscribeToTopic(topic);
  }
  
  /// Subscribe to general topics
  Future<void> subscribeToGeneralUpdates() async {
    await _subscribeToTopic('promotions');
    await _subscribeToTopic('announcements');
  }
  
  /// Subscribe to specific product category updates
  Future<void> subscribeToCategory(String categoryId) async {
    final topic = 'category_$categoryId';
    await _subscribeToTopic(topic);
  }
  
  /// Subscribe to a topic and save it
  Future<void> _subscribeToTopic(String topic) async {
    if (!_subscribedTopics.contains(topic)) {
      await _firebaseMessaging.subscribeToTopic(topic);
      _subscribedTopics.add(topic);
      await _saveSubscribedTopics();
    }
  }
  
  /// Unsubscribe from a topic
  Future<void> unsubscribeFromTopic(String topic) async {
    if (_subscribedTopics.contains(topic)) {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      _subscribedTopics.remove(topic);
      await _saveSubscribedTopics();
    }
  }
  
  /// Save subscribed topics to preferences
  Future<void> _saveSubscribedTopics() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('notification_topics', _subscribedTopics.toList());
  }
  
  /// Load subscribed topics from preferences
  Future<void> _loadSubscribedTopics() async {
    final prefs = await SharedPreferences.getInstance();
    final topics = prefs.getStringList('notification_topics') ?? [];
    
    _subscribedTopics.clear();
    _subscribedTopics.addAll(topics);
    
    // Re-subscribe to all topics (in case of token refresh)
    for (final topic in _subscribedTopics) {
      await _firebaseMessaging.subscribeToTopic(topic);
    }
  }
  
  /// Show a local notification
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? imageUrl,
  }) async {
    // Create notification details
    final androidDetails = AndroidNotificationDetails(
      'order_updates',
      'Order Updates',
      channelDescription: 'Notifications about your order status',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: imageUrl != null 
        ? BigPictureStyleInformation(
            FilePathAndroidBitmap(imageUrl),
            hideExpandedLargeIcon: false,
          )
        : null,
    );
    
    final iosDetails = DarwinNotificationDetails(
      attachments: imageUrl != null ? [DarwinNotificationAttachment(imageUrl)] : null,
    );
    
    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    // Show notification
    await _localNotifications.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }
  
  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    await _localNotifications.cancelAll();
  }
  
  /// Dispose resources
  void dispose() {
    _notificationStreamController.close();
  }
}

/// Handle background messages
@pragma('vm:entry-point')
Future<void> _backgroundMessageHandler(RemoteMessage message) async {
  // This function works even when app is closed
  // Keep it simple and avoid complex operations
  logger.i("Handling background message: ${message.messageId}");
  
  // You can store the message in shared preferences or a database
  // to process it when the app is opened next time
}