import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:logger/logger.dart';

/// Helper class for managing product-related notifications
class ProductNotificationHelper {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static final Logger _logger = Logger();
  static bool _isInitialized = false;

  /// Initialize the notification system
  static Future<void> init() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    try {
      await _notifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      _isInitialized = true;
    } catch (e) {
      _logger.e('Error initializing notifications: $e');
    }
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - could navigate to product details
    _logger.d('Notification tapped: ${response.payload}');
  }

  /// Show a general notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? channelId,
    String? channelName,
    String? channelDescription,
    Color? color,
  }) async {
    await init();

    try {
      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        channelId ?? 'zemen_notifications',
        channelName ?? 'Zemen Notifications',
        channelDescription: channelDescription ?? 'Notifications from Zemen app',
        importance: Importance.high,
        priority: Priority.high,
        color: color ?? const Color(0xFFD4AF37), // AppDesignSystem.warmGold
      );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _notifications.show(
        id,
        title,
        body,
        platformDetails,
        payload: payload,
      );
    } catch (e) {
      _logger.e('Error showing notification: $e');
    }
  }

  /// Show a notification for product approval
  static Future<void> showProductApprovedNotification(Product product) async {
    await init();

    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'product_status',
            'Product Status',
            channelDescription: 'Notifications about product status changes',
            importance: Importance.high,
            priority: Priority.high,
            color: Colors.green,
          );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _notifications.show(
        product.hashCode, // Use product hashcode for unique notification ID
        'Product Approved!',
        'Your product "${product.name}" has been approved and is now live.',
        platformDetails,
        payload: product.id,
      );
    } catch (e) {
      _logger.e('Error showing approval notification: $e');
    }
  }

  /// Show a notification for product rejection
  static Future<void> showProductRejectedNotification(Product product) async {
    await init();

    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'product_status',
            'Product Status',
            channelDescription: 'Notifications about product status changes',
            importance: Importance.high,
            priority: Priority.high,
            color: Colors.red,
          );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      final String rejectionMessage =
          product.rejectionReason != null && product.rejectionReason!.isNotEmpty
              ? 'Reason: ${product.rejectionReason}'
              : 'Please check your product details and resubmit.';

      await _notifications.show(
        product.hashCode, // Use product hashcode for unique notification ID
        'Product Rejected',
        'Your product "${product.name}" was not approved. $rejectionMessage',
        platformDetails,
        payload: product.id,
      );
    } catch (e) {
      _logger.e('Error showing rejection notification: $e');
    }
  }
}
