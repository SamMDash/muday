import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/core/services/crash/crash_reporting_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// A service for tracking analytics, events, and crashes
/// Refactored to remove Firebase dependencies.
class AnalyticsService {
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

  /// App version info
  late String _appVersion;
  late String _buildNumber;

  /// Singleton instance
  static AnalyticsService? _instance;

  static AnalyticsService get instance {
    if (_instance == null) {
      // If not initialized, create a temporary instance or handle gracefully
      // But for safety, let's just create it here (even though it's async)
      // We'll add a warning log
      if (kDebugMode) {
        print(
          'Warning: AnalyticsService accessed before getInstance() called. Initializing on demand.',
        );
      }
    }
    // Since getInstance() is async, we can't fully initialize here, but we can at least not throw
    // Let's modify to allow accessing even if not fully initialized, with a fallback
    _instance ??= AnalyticsService._();
    return _instance!;
  }

  /// Constructor
  AnalyticsService._({DeviceInfoPlugin? deviceInfo, Connectivity? connectivity})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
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

    // Set app and device information
    await _setAppAndDeviceInfo();

    // Listen for connectivity changes
    _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);

    // Attempt to process any queued offline events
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
    }
  }

  /// Set app and device information
  Future<void> _setAppAndDeviceInfo() async {
    try {
      await _setPlatformSpecificDeviceInfo();
      // Log app version info for debugging
      AppLogger.debug('App Version: $_appVersion, Build: $_buildNumber');
    } catch (e) {
      AppLogger.debug('Error setting device info: $e');
    }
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
    AppLogger.debug(
      'Android Device: ${androidInfo.model}, Version: ${androidInfo.version.release}',
    );
  }

  /// Set iOS-specific device information
  Future<void> _setIOSDeviceInfo() async {
    final iosInfo = await _deviceInfo.iosInfo;
    AppLogger.debug(
      'iOS Device: ${iosInfo.model}, Version: ${iosInfo.systemVersion}',
    );
  }

  /// Handle connectivity changes
  Future<void> _handleConnectivityChange(
    List<ConnectivityResult> results,
  ) async {
    if (results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi)) {
      // We're back online, try to process queued events
      _processOfflineEventQueue();
    }
  }

  /// Persist queued events only for the account that created them.
  Future<void> _processOfflineEventQueue() async {
    if (_offlineEventQueue.isEmpty || !_analyticsEnabled) return;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final connectivityResults = await _connectivity.checkConnectivity();
    final isOnline =
        connectivityResults.contains(ConnectivityResult.mobile) ||
        connectivityResults.contains(ConnectivityResult.wifi);
    if (!isOnline) return;

    final eventsToProcess = List<Map<String, dynamic>>.from(_offlineEventQueue);
    _offlineEventQueue = [];

    for (final event in eventsToProcess) {
      // Never transfer queued activity from one signed-in account to another.
      if (event['user_id'] != user.id) continue;
      event['id'] ??= const Uuid().v4();
      try {
        await _insertEvent(
          userId: user.id,
          eventName: event['name'] as String,
          parameters: Map<String, dynamic>.from(event['parameters'] as Map? ?? {}),
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (event['timestamp'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
            isUtc: true,
          ),
          eventId: event['id'] as String,
        );
      } catch (e) {
        _offlineEventQueue.add(event);
        AppLogger.debug('Queued analytics event will be retried: $e');
      }
    }

    await _saveOfflineEventQueue();
  }

  String _normalizedEventName(String value) {
    var name = value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
    name = name.replaceAll(RegExp(r'_+'), '_');
    name = name.replaceAll(RegExp(r'^_|_$'), '');
    if (name.isEmpty) name = 'app_event';
    if (!RegExp(r'^[a-z]').hasMatch(name)) name = 'event_$name';
    return name.length > 64 ? name.substring(0, 64) : name;
  }

  Map<String, dynamic> _safeProperties(Map<String, dynamic>? parameters) {
    const sensitive = {
      'email', 'phone', 'name', 'full_name', 'address', 'message',
      'message_body', 'password', 'token', 'access_token', 'refresh_token',
      'transaction_id', 'user_id', 'payment_method', 'account_number',
    };
    final safe = <String, dynamic>{};
    for (final entry in (parameters ?? {}).entries) {
      final key = entry.key.trim().toLowerCase();
      final value = entry.value;
      if (key.isEmpty || sensitive.contains(key)) continue;
      if (value is num || value is bool) {
        safe[key] = value;
      } else if (value is String && value.length <= 120) {
        safe[key] = value;
      }
      if (safe.length >= 30) break;
    }
    return safe;
  }

  String _platformName() {
    if (kIsWeb) return 'web';
    final name = defaultTargetPlatform.name;
    return const {'android', 'ios', 'windows', 'macos', 'linux'}.contains(name)
        ? name
        : 'unknown';
  }

  String _versionName() {
    try {
      return _appVersion;
    } catch (_) {
      return 'unknown';
    }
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

  /// Track a screen view as a privacy-filtered analytics event.
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    try {
      CrashReportingService.addBreadcrumb('Screen: $screenName', category: 'navigation');
      await logEvent('screen_view', parameters: {
        'screen_name': screenName,
        if (screenClass != null) 'screen_class': screenClass,
      });
    } catch (e) {
      AppLogger.debug('Error logging screen view: $e');
    }
  }

  /// Record consented events in Supabase; queue them only for the current account.
  Future<void> logEvent(
    String eventName, {
    Map<String, dynamic>? parameters,
  }) async {
    String? eventId;
    try {
      CrashReportingService.addBreadcrumb('Event: $eventName', category: 'action');
      if (!_analyticsEnabled) return;

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final connectivityResults = await _connectivity.checkConnectivity();
      final isOnline =
          connectivityResults.contains(ConnectivityResult.mobile) ||
          connectivityResults.contains(ConnectivityResult.wifi);
      final timestamp = DateTime.now().toUtc();
      eventId = const Uuid().v4();

      if (isOnline) {
        await _insertEvent(
          userId: user.id,
          eventName: eventName,
          parameters: _safeProperties(parameters),
          timestamp: timestamp,
          eventId: eventId!,
        );
      } else {
        _queueEvent(user.id, eventName, parameters, timestamp, eventId: eventId);
        await _saveOfflineEventQueue();
      }
    } catch (e) {
      AppLogger.debug('Error recording analytics event: $e');
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null || !_analyticsEnabled) return;
        _queueEvent(user.id, eventName, parameters, DateTime.now().toUtc(), eventId: eventId);
        await _saveOfflineEventQueue();
      } catch (queueError) {
        AppLogger.debug('Failed to queue analytics event: $queueError');
      }
    }
  }

  void _queueEvent(
    String userId,
    String eventName,
    Map<String, dynamic>? parameters,
    DateTime timestamp, {
    String? eventId,
  }) {
    _offlineEventQueue.add({
      'id': eventId ?? const Uuid().v4(),
      'user_id': userId,
      'name': _normalizedEventName(eventName),
      'parameters': _safeProperties(parameters),
      'timestamp': timestamp.millisecondsSinceEpoch,
    });
    if (_offlineEventQueue.length > 500) {
      _offlineEventQueue.removeRange(0, _offlineEventQueue.length - 500);
    }
  }

  /// Log a purchase event
  Future<void> logPurchase({
    required String orderId,
    required double value,
    required String currency,
    int? itemCount,
    double? tax,
    double? shipping,
  }) async {
    await logEvent(
      'purchase',
      parameters: {
        'transaction_id': orderId,
        'value': value,
        'currency': currency,
        if (itemCount != null) 'item_count': itemCount,
        if (tax != null) 'tax': tax,
        if (shipping != null) 'shipping': shipping,
      },
    );
  }

  /// Log a non-fatal error
  Future<void> logError(
    dynamic error, {
    StackTrace? stackTrace,
    String? reason,
  }) async {
    try {
      if (!_crashReportingEnabled) return;

      AppLogger.error('Error Tracked: $error', error, stackTrace);
      CrashReportingService.recordError(
        error,
        stackTrace: stackTrace,
        reason: reason,
        fatal: false,
      );
    } catch (e) {
      AppLogger.debug('Error logging error event: $e');
    }
  }
}
), '');
    if (name.isEmpty) name = 'app_event';
    if (!RegExp(r'^[a-z]').hasMatch(name)) name = 'event_$name';
    return name.length > 64 ? name.substring(0, 64) : name;
  }

  Map<String, dynamic> _safeProperties(Map<String, dynamic>? parameters) {
    const sensitive = {
      'email', 'phone', 'name', 'full_name', 'address', 'message',
      'message_body', 'password', 'token', 'access_token', 'refresh_token',
      'transaction_id', 'user_id', 'payment_method', 'account_number',
    };
    final safe = <String, dynamic>{};
    for (final entry in (parameters ?? {}).entries) {
      final key = entry.key.trim().toLowerCase();
      final value = entry.value;
      if (key.isEmpty || sensitive.contains(key)) continue;
      if (value is num || value is bool) {
        safe[key] = value;
      } else if (value is String && value.length <= 120) {
        safe[key] = value;
      }
      if (safe.length >= 30) break;
    }
    return safe;
  }

  String _platformName() {
    if (kIsWeb) return 'web';
    final name = defaultTargetPlatform.name;
    return const {'android', 'ios', 'windows', 'macos', 'linux'}.contains(name)
        ? name
        : 'unknown';
  }

  String _versionName() {
    try {
      return _appVersion;
    } catch (_) {
      return 'unknown';
    }
  }

  Future<void> _insertEvent({
    required String userId,
    required String eventName,
    required Map<String, dynamic> parameters,
    required DateTime timestamp,
    required String eventId,
  }) async {
    await Supabase.instance.client.from('analytics_events').upsert({
      'id': eventId,
      'user_id': userId,
      'event_name': _normalizedEventName(eventName),
      'event_properties': _safeProperties(parameters),
      'platform': _platformName(),
      'app_version': _versionName(),
      'occurred_at': timestamp.toUtc().toIso8601String(),
    }, onConflict: 'id', ignoreDuplicates: true);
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

  /// Track a screen view
  Future<void> logScreenView(String screenName, {String? screenClass}) async {
    try {
      CrashReportingService.addBreadcrumb('Screen: $screenName', category: 'navigation');
      if (!_analyticsEnabled) return;

      AppLogger.debug('Screen View: $screenName, Class: $screenClass');
    } catch (e) {
      AppLogger.debug('Error logging screen view: $e');
    }
  }

  /// Log a custom event with parameters
  Future<void> logEvent(
    String eventName, {
    Map<String, dynamic>? parameters,
  }) async {
    try {
      CrashReportingService.addBreadcrumb('Event: $eventName', category: 'action');
      if (!_analyticsEnabled) return;

      // Check if we're online
      final connectivityResults = await _connectivity.checkConnectivity();
      final isOnline =
          connectivityResults.contains(ConnectivityResult.mobile) ||
          connectivityResults.contains(ConnectivityResult.wifi);

      if (isOnline) {
        // Log to console for now
        AppLogger.debug('Event: $eventName, Params: $parameters');
      } else {
        // Save event to send later
        _offlineEventQueue.add({
          'name': eventName,
          'parameters': parameters ?? {},
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });

        // Save updated queue
        await _saveOfflineEventQueue();
      }
    } catch (e) {
      AppLogger.debug('Error logging event: $e');

      // If logging fails, try to add to offline queue
      try {
        _offlineEventQueue.add({
          'name': eventName,
          'parameters': parameters ?? {},
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });

        await _saveOfflineEventQueue();
      } catch (queueError) {
        AppLogger.debug('Failed to save event to offline queue: $queueError');
      }
    }
  }

  /// Log a purchase event
  Future<void> logPurchase({
    required String orderId,
    required double value,
    required String currency,
    int? itemCount,
    double? tax,
    double? shipping,
  }) async {
    await logEvent(
      'purchase',
      parameters: {
        'transaction_id': orderId,
        'value': value,
        'currency': currency,
        if (itemCount != null) 'item_count': itemCount,
        if (tax != null) 'tax': tax,
        if (shipping != null) 'shipping': shipping,
      },
    );
  }

  /// Log a non-fatal error
  Future<void> logError(
    dynamic error, {
    StackTrace? stackTrace,
    String? reason,
  }) async {
    try {
      if (!_crashReportingEnabled) return;

      AppLogger.error('Error Tracked: $error', error, stackTrace);
      CrashReportingService.recordError(
        error,
        stackTrace: stackTrace,
        reason: reason,
        fatal: false,
      );
    } catch (e) {
      AppLogger.debug('Error logging error event: $e');
    }
  }
}
