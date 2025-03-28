import 'dart:developer';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Define a top-level function to handle background messages.
/// This function must be outside of any class.
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase in the background.
  await Firebase.initializeApp();
  log('Handling a background message: ${message.messageId}');

  // Display the notification using local notifications.
  await FirebaseMessagingService.displayNotification(message);
}

/// A service to handle Firebase Cloud Messaging (FCM) for push notifications
class FirebaseMessagingService {
  static final FirebaseMessagingService _instance = FirebaseMessagingService._internal();
  static FirebaseMessagingService get instance => _instance;

  FirebaseMessagingService._internal();

  static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  /// Initialize the Firebase Messaging service
  Future<void> initialize() async {
    // Set the background message handler.
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Initialize local notifications plugin.
    await _configureLocalNotifications();

    // Request permission to send notifications.
    await requestNotificationPermissions();

    // Get the FCM token.
    final fcmToken = await FirebaseMessaging.instance.getToken();
    log('FCM Token: $fcmToken');

    // Listen for incoming messages while the app is in the foreground.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log('Got a message whilst in the foreground!');
      log('Message data: ${message.data}');

      if (message.notification != null) {
        log('Message also contained a notification: ${message.notification}');
        displayNotification(message);
      }
    });

    // Listen for when a notification is opened and the app is in the foreground.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      log('onMessageOpenedApp: $message');
      // Handle navigation or other actions when the notification is opened.
      _handleNotificationNavigation(message);
    });

    // Listen for when a notification is opened and the app is in the background
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        log('getInitialMessage: $message');
        _handleNotificationNavigation(message);
      }
    });
  }

  /// Configure local notifications plugin.
  Future<void> _configureLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    /// Note: permissions aren't requested here just to demonstrate that can be done later using the `requestPermissions()` method
    /// of the `FlutterLocalNotificationsPlugin` class
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  /// Request permission to send notifications
  Future<void> requestNotificationPermissions() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    log('User granted notifications permission: ${settings.authorizationStatus}');
  }

  /// Display a notification using the flutter_local_notifications plugin
  static Future<void> displayNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    AndroidNotification? android = message.notification?.android;

    if (notification != null && android != null) {
      flutterLocalNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'channel_id',
            'channel_name',
            channelDescription: 'Channel description',
            icon: android.smallIcon,
            priority: Priority.high,
            importance: Importance.max,
          ),
        ),
      );
    }
  }

  /// Handle navigation when a notification is opened
  void _handleNotificationNavigation(RemoteMessage message) {
    // Extract relevant data from the notification message
    final route = message.data['route'];

    // Navigate to the specified route, if provided
    if (route != null) {
      // You'll need to use your navigation system (e.g., GoRouter) to navigate to the route.
      log('Navigating to route: $route');
      // Example using GoRouter:
      // GoRouter.of(context).go(route);
    }
  }
}