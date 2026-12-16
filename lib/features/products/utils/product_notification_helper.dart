import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:logger/logger.dart';
import 'package:zemen/features/notifications/data/services/fcm_push_service.dart';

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
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'muday_notifications',
          'MUDAY Notifications',
          description: 'Order, message, account and marketplace updates',
          importance: Importance.high,
        ),
      );
      _isInitialized = true;
    } catch (e) {
      _logger.e('Error initializing notifications: $e');
    }
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    final notificationId = response.payload;
    if (notificationId != null && notificationId.isNotEmpty) {
      FcmPushService.openedNotificationId.value = notificationId;
    }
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
        channelName ?? 'MUDAY Notifications',
        channelDescription: channelDescription ?? 'Notifications from MUDAY app',
        importance: Importance.high,
        priority: Priority.high,
        color: color ?? AppDesignSystem.primary,
      );

      final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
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

      final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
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

      final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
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
