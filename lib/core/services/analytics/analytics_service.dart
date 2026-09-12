import 'dart:async';
import 'dart:convert';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// A service for tracking analytics, events, and crashes
class AnalyticsService {
  /// Firebase Analytics instance
  final FirebaseAnalytics _analytics;

  /// Firebase Crashlytics instance
  final FirebaseCrashlytics _crashlytics;

  /// Device info plugin
  final DeviceInfoPlugin _deviceInfo;

  /// Connectivity plugin
  final Connectivity _connectivity;

  /// Queue of events to send when back online
  List<Map<String, dynamic>> _offlineEventQueue = [];

  /// Whether analytics is enabled by user preference
  bool _analyticsEnabled = true;

  /// Whether crash reporting is enabled by user preference
  bool _crashReportingEnabled = true;

  // Removed unused _userId field

  /// App version info
  late String _appVersion;
  late String _buildNumber;

  /// Singleton instance
  static AnalyticsService? _instance;

  /// Constructor
  AnalyticsService._({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
    DeviceInfoPlugin? deviceInfo,
    Connectivity? connectivity,
  }) : _analytics = analytics ?? FirebaseAnalytics.instance,
       _crashlytics = crashlytics ?? FirebaseCrashlytics.instance,
       _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
       _connectivity = connectivity ?? Connectivity();

  /// Get singleton instance of the service
  static Future<AnalyticsService> getInstance() async {
    if (_instance == null) {
      _instance = AnalyticsService._();
      await _instance!._initialize();
    }
    return _instance!;
  }

  /// Initialize the service
  Future<void> _initialize() async {
    // Load user preferences
    await _loadUserPreferences();

    // Set up app version info
    final packageInfo = await PackageInfo.fromPlatform();
    _appVersion = packageInfo.version;
    _buildNumber = packageInfo.buildNumber;

    // Initialize crash reporting with user preference
    await _crashlytics.setCrashlyticsCollectionEnabled(_crashReportingEnabled);

    // Set app and device information
    await _setAppAndDeviceInfo();

    // Listen for connectivity changes
    _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);

    // Attempt to send any queued offline events
    await _processOfflineEventQueue();
  }

  /// Load user preferences for analytics and crash reporting
  Future<void> _loadUserPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _analyticsEnabled = prefs.getBool('analytics_enabled') ?? true;
      _crashReportingEnabled = prefs.getBool('crash_reporting_enabled') ?? true;

      // Load offline event queue
      final queueJson = prefs.getString('offline_analytics_queue');
      if (queueJson != null) {
        final List<dynamic> decodedList = json.decode(queueJson);
        _offlineEventQueue = decodedList.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      AppLogger.error('Error loading analytics preferences', e);
    }
  }

  /// Set user preferences for analytics and crash reporting
  Future<void> setUserPreferences({
    bool? analyticsEnabled,
    bool? crashReportingEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (analyticsEnabled != null) {
      _analyticsEnabled = analyticsEnabled;
      await prefs.setBool('analytics_enabled', analyticsEnabled);
    }

    if (crashReportingEnabled != null) {
      _crashReportingEnabled = crashReportingEnabled;
      await prefs.setBool('crash_reporting_enabled', crashReportingEnabled);
      await _crashlytics.setCrashlyticsCollectionEnabled(crashReportingEnabled);
    }
  }

  /// Set app and device information for analytics and crash reports
  Future<void> _setAppAndDeviceInfo() async {
    try {
      _setAnalyticsEnabled();
      _setAppVersionInfo();
      await _setPlatformSpecificDeviceInfo();
    } catch (e) {
      AppLogger.debug('Error setting device info: $e');
    }
  }

  /// Enable or disable analytics collection
  void _setAnalyticsEnabled() {
    _analytics.setAnalyticsCollectionEnabled(_analyticsEnabled);
  }

  /// Set app version information in crashlytics
  void _setAppVersionInfo() {
    _crashlytics.setCustomKey('app_version', _appVersion);
    _crashlytics.setCustomKey('build_number', _buildNumber);
  }

  /// Set platform-specific device information
  Future<void> _setPlatformSpecificDeviceInfo() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _setAndroidDeviceInfo();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _setIOSDeviceInfo();
    }
  }

  /// Set Android-specific device information
  Future<void> _setAndroidDeviceInfo() async {
    final androidInfo = await _deviceInfo.androidInfo;
    _crashlytics.setCustomKey('device_model', androidInfo.model);
    _crashlytics.setCustomKey('android_version', androidInfo.version.release);
    _crashlytics.setCustomKey('manufacturer', androidInfo.manufacturer);
  }

  /// Set iOS-specific device information
  Future<void> _setIOSDeviceInfo() async {
    final iosInfo = await _deviceInfo.iosInfo;
    _crashlytics.setCustomKey('device_model', iosInfo.model);
    _crashlytics.setCustomKey('ios_version', iosInfo.systemVersion);
    _crashlytics.setCustomKey('device_name', iosInfo.name);
  }

  /// Handle connectivity changes
  Future<void> _handleConnectivityChange(
    List<ConnectivityResult> results,
  ) async {
    if (results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi)) {
      // We're back online, try to send queued events
      _processOfflineEventQueue();
    }
  }

  /// Process queued offline events
  Future<void> _processOfflineEventQueue() async {
    if (_offlineEventQueue.isEmpty) return;

    // Check if we're online
    final connectivityResults = await _connectivity.checkConnectivity();
    final isOnline =
        connectivityResults.contains(ConnectivityResult.mobile) ||
        connectivityResults.contains(ConnectivityResult.wifi);

    if (!isOnline) return;

    // Process each event in the queue
    final eventsToProcess = List<Map<String, dynamic>>.from(_offlineEventQueue);
    _offlineEventQueue = [];

    for (final event in eventsToProcess) {
      try {
        final eventName = event['name'] as String;
        final parameters = event['parameters'] as Map<String, dynamic>?;

        await _analytics.logEvent(
          name: eventName,
          parameters: parameters?.map(
            (key, value) => MapEntry(key, value as Object),
          ),
        );
      } catch (e) {
        // If there's an error, add back to queue
        _offlineEventQueue.add(event);
      }
    }

    // Save updated queue
    _saveOfflineEventQueue();
  }

  /// Save offline event queue to preferences
  Future<void> _saveOfflineEventQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'offline_analytics_queue',
        json.encode(_offlineEventQueue),
      );
    } catch (e) {
      AppLogger.debug('Error saving offline analytics queue: $e');
    }
  }

  /// Set the user ID for analytics
  // Removed methods related to _userId as it is no longer used
  /// Track a screen view
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    if (!_analyticsEnabled) return;

    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? 'Flutter',
      );
    } catch (e) {
      AppLogger.debug('Error logging screen view: $e');
    }
  }

  /// Log a custom event with parameters
  Future<void> logEvent(
    String eventName, {
    Map<String, dynamic>? parameters,
  }) async {
    if (!_analyticsEnabled) return;

    try {
      // Check if we're online
      final connectivityResults = await _connectivity.checkConnectivity();
      final isOnline =
          connectivityResults.contains(ConnectivityResult.mobile) ||
          connectivityResults.contains(ConnectivityResult.wifi);

      if (isOnline) {
        await _analytics.logEvent(
          name: eventName,
          parameters: parameters?.map(
            (key, value) => MapEntry(key, value as Object),
          ),
        );
      } else {
        // Save event to send later
        _offlineEventQueue.add({
          'name': eventName,
          'parameters': parameters ?? {},
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });

        // Save updated queue
        _saveOfflineEventQueue();
      }
    } catch (e) {
      AppLogger.debug('Error logging event: $e');

      // If logging fails, add to offline queue
      _offlineEventQueue.add({
        'name': eventName,
        'parameters': parameters ?? {},
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      _saveOfflineEventQueue();
    }
  }

  /// Log when a user views a product
  Future<void> logViewProduct({
    required String productId,
    required String productName,
    required double price,
    required String currency,
    String? category,
    String? brand,
  }) async {
    await logEvent(
      'view_product',
      parameters: {
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'currency': currency,
        'category': category ?? '',
        'brand': brand ?? '',
      },
    );
  }

  /// Log when a user adds a product to cart
  Future<void> logAddToCart({
    required String productId,
    required String productName,
    required double price,
    required int quantity,
    required String currency,
    String? category,
    String? brand,
  }) async {
    await logEvent(
      'add_to_cart',
      parameters: {
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'quantity': quantity,
        'currency': currency,
        'category': category ?? '',
        'brand': brand ?? '',
        'value': price * quantity,
      },
    );
  }

  /// Log when a user removes a product from cart
  Future<void> logRemoveFromCart({
    required String productId,
    required String productName,
    required double price,
    required int quantity,
    required String currency,
  }) async {
    await logEvent(
      'remove_from_cart',
      parameters: {
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'quantity': quantity,
        'currency': currency,
        'value': price * quantity,
      },
    );
  }

  /// Log when a user begins checkout
  Future<void> logBeginCheckout({
    required double value,
    required String currency,
    required int itemCount,
  }) async {
    await logEvent(
      'begin_checkout',
      parameters: {
        'value': value,
        'currency': currency,
        'item_count': itemCount,
      },
    );
  }

  /// Log when a purchase is completed
  Future<void> logPurchase({
    required String orderId,
    required double value,
    required String currency,
    required int itemCount,
    String? couponCode,
    double? shipping,
    double? tax,
  }) async {
    await logEvent(
      'purchase',
      parameters: {
        'transaction_id': orderId,
        'value': value,
        'currency': currency,
        'items': itemCount,
        'coupon': couponCode ?? '',
        'shipping': shipping ?? 0.0,
        'tax': tax ?? 0.0,
      },
    );
  }

  /// Log a search event
  Future<void> logSearch(String searchTerm) async {
    await logEvent('search', parameters: {'search_term': searchTerm});
  }

  /// Log when a user adds an item to wishlist
  Future<void> logAddToWishlist({
    required String productId,
    required String productName,
    required double price,
    required String currency,
  }) async {
    await logEvent(
      'add_to_wishlist',
      parameters: {
        'product_id': productId,
        'product_name': productName,
        'price': price,
        'currency': currency,
      },
    );
  }

  /// Record a non-fatal error for analytics
  Future<void> recordError(
    dynamic exception,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_crashReportingEnabled) return;

    try {
      // Safe handling of Firebase exceptions across all platforms
      if (exception != null &&
          exception.toString().contains('FirebaseException')) {
        // Extract meaningful data from the exception as a simple Map
        final String errorMessage =
            exception.message ?? 'Unknown Firebase error';
        final String errorCode = exception.code ?? 'unknown_code';

        // Log as a custom event for analytics
        await logEvent(
          'firebase_error',
          parameters: {
            'error_type': 'FirebaseException',
            'error_code': errorCode,
            'error_message': errorMessage,
            'fatal': fatal,
          },
        );

        // Log a safe string representation to Crashlytics
        await _crashlytics.recordError(
          "Firebase Error ($errorCode): $errorMessage",
          stack,
          reason: reason,
          fatal: fatal,
        );
      } else {
        // Handle normal exceptions
        await _crashlytics.recordError(
          exception,
          stack,
          reason: reason,
          fatal: fatal,
        );
      }
    } catch (e) {
      AppLogger.debug('Error recording error to crashlytics: $e');

      // Fallback to a simpler error reporting if the above fails
      try {
        await _crashlytics.log(
          'Failed to report error: ${exception.toString()}',
        );
      } catch (_) {
        // Last resort - print to console
        AppLogger.debug('Fatal error in error reporting: $exception');
      }
    }
  }

  /// Set custom user properties for better segmentation
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async {
    if (!_analyticsEnabled) return;

    try {
      await _analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      AppLogger.debug('Error setting user property: $e');
    }
  }

  /// Register a global error handler to capture uncaught errors
  void registerErrorHandler() {
    FlutterError.onError = (FlutterErrorDetails details) {
      if (_crashReportingEnabled) {
        _crashlytics.recordFlutterError(details);
      }
      FlutterError.dumpErrorToConsole(details);
    };
  }

  /// Get a navigation observer for auto-tracking screen views
  NavigatorObserver getNavigationObserver() {
    return FirebaseAnalyticsObserver(analytics: _analytics);
  }

  /// Log authentication events
  Future<void> logAuthEvent(
    String eventType, {
    Map<String, dynamic>? parameters,
  }) async {
    final params = {
      'auth_type': eventType,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      ...?parameters,
    };
    await logEvent('auth_event', parameters: params);
  }

  /// Log login attempt
  Future<void> logLogin({
    required String method,
    required bool success,
    String? errorMessage,
  }) async {
    await logAuthEvent(
      'login',
      parameters: {
        'method': method,
        'success': success,
        'error': errorMessage ?? '',
      },
    );
  }

  /// Log logout event
  Future<void> logLogout({String? reason}) async {
    await logAuthEvent(
      'logout',
      parameters: {'reason': reason ?? 'user_initiated'},
    );
  }

  /// Log registration attempt
  Future<void> logSignUp({
    required String method,
    required bool success,
    String? errorMessage,
  }) async {
    await logAuthEvent(
      'sign_up',
      parameters: {
        'method': method,
        'success': success,
        'error': errorMessage ?? '',
      },
    );
  }

  /// Log token refresh event
  Future<void> logTokenRefresh({
    required bool success,
    String? errorMessage,
  }) async {
    await logAuthEvent(
      'token_refresh',
      parameters: {'success': success, 'error': errorMessage ?? ''},
    );
  }

  /// Log social login event (Google, Facebook, etc)
  Future<void> logSocialLogin({
    required String provider,
    required bool success,
    String? errorMessage,
  }) async {
    await logAuthEvent(
      'social_login',
      parameters: {
        'provider': provider,
        'success': success,
        'error': errorMessage ?? '',
      },
    );
  }

  /// Log when user is automatically logged out due to token expiration
  Future<void> logAutoLogout({String reason = 'token_expired'}) async {
    await logAuthEvent('auto_logout', parameters: {'reason': reason});
  }
}
