import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Network connectivity status
enum ConnectivityStatus {
  online,
  offline,
  unknown,
}

/// Callback when connectivity status changes
typedef ConnectivityStatusCallback = void Function(ConnectivityStatus status);

/// Callback when device comes back online
typedef OnlineCallback = Future<void> Function();

/// Manages network connectivity state and provides automatic retry mechanisms
///
/// Features:
/// - Real-time connectivity monitoring
/// - Automatic sync trigger on reconnect
/// - Offline mode indicator
/// - Connection quality detection (if possible)
/// - Listener support for UI updates
class ConnectivityHandler {
  static final ConnectivityHandler _instance =
      ConnectivityHandler._internal();
  static ConnectivityHandler get instance => _instance;

  final ModuleLogger _logger =
      AppLogger.getModuleLogger('ConnectivityHandler');
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  ConnectivityStatus _currentStatus = ConnectivityStatus.unknown;
  DateTime? _lastOfflineTime;
  DateTime? _lastOnlineTime;

  // Callbacks
  final List<ConnectivityStatusCallback> _statusCallbacks = [];
  final List<OnlineCallback> _onlineCallbacks = [];

  ConnectivityHandler._internal();

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    try {
      // Get initial connectivity status
      final results = await _connectivity.checkConnectivity();
      _updateStatus(results);

      // Listen for changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _updateStatus,
        onError: (error) {
          _logger.e('Connectivity stream error', error: error);
        },
      );

      _logger.d('Connectivity monitoring initialized');
    } catch (e) {
      _logger.e('Error initializing connectivity handler', error: e);
    }
  }

  /// Update connectivity status
  void _updateStatus(List<ConnectivityResult> results) {
    final connectivityResult =
        results.isNotEmpty ? results.first : ConnectivityResult.none;

    final newStatus = _mapConnectivityResult(connectivityResult);

    if (newStatus == _currentStatus && newStatus != ConnectivityStatus.unknown) {
      return; // No change in status
    }

    final wasOffline = !isOnline;
    _currentStatus = newStatus;

    _logger.d('Connectivity status changed: $_currentStatus');

    if (newStatus == ConnectivityStatus.offline && wasOffline == false) {
      _lastOfflineTime = DateTime.now();
      _notifyStatusChanged(newStatus);
    } else if (newStatus == ConnectivityStatus.online && wasOffline) {
      _lastOnlineTime = DateTime.now();
      final offlineDuration =
          _lastOnlineTime!.difference(_lastOfflineTime ?? _lastOnlineTime!);
      _logger.i(
        'Device came back online after ${offlineDuration.inSeconds}s offline',
      );

      _notifyStatusChanged(newStatus);
      _triggerOnlineCallbacks();
    } else {
      _notifyStatusChanged(newStatus);
    }
  }

  /// Map ConnectivityResult to ConnectivityStatus
  ConnectivityStatus _mapConnectivityResult(ConnectivityResult result) {
    switch (result) {
      case ConnectivityResult.mobile:
      case ConnectivityResult.wifi:
      case ConnectivityResult.ethernet:
      case ConnectivityResult.vpn:
        return ConnectivityStatus.online;
      case ConnectivityResult.none:
        return ConnectivityStatus.offline;
      case ConnectivityResult.other:
      case ConnectivityResult.bluetooth:
      case ConnectivityResult.satellite:
        return ConnectivityStatus.unknown;
    }
  }

  /// Notify all listeners of status change
  void _notifyStatusChanged(ConnectivityStatus status) {
    for (final callback in _statusCallbacks) {
      try {
        callback(status);
      } catch (e) {
        _logger.e('Error in connectivity callback', error: e);
      }
    }
  }

  /// Trigger all online callbacks
  void _triggerOnlineCallbacks() {
    for (final callback in _onlineCallbacks) {
      try {
        unawaited(callback());
      } catch (e) {
        _logger.e('Error in online callback', error: e);
      }
    }
  }

  /// Get current connectivity status
  ConnectivityStatus get status => _currentStatus;

  /// Check if device is online
  bool get isOnline => _currentStatus == ConnectivityStatus.online;

  /// Check if device is offline
  bool get isOffline => _currentStatus == ConnectivityStatus.offline;

  /// Get offline duration in seconds (if offline)
  int? get offlineDurationSeconds {
    if (isOnline || _lastOfflineTime == null) return null;
    return DateTime.now().difference(_lastOfflineTime!).inSeconds;
  }

  /// Get last online time
  DateTime? get lastOnlineTime => _lastOnlineTime;

  /// Get last offline time
  DateTime? get lastOfflineTime => _lastOfflineTime;

  /// Register connectivity status listener
  void addStatusListener(ConnectivityStatusCallback callback) {
    _statusCallbacks.add(callback);
    // Immediately call with current status
    callback(_currentStatus);
  }

  /// Remove connectivity status listener
  void removeStatusListener(ConnectivityStatusCallback callback) {
    _statusCallbacks.remove(callback);
  }

  /// Register callback for when device comes online
  void addOnlineCallback(OnlineCallback callback) {
    _onlineCallbacks.add(callback);
  }

  /// Remove online callback
  void removeOnlineCallback(OnlineCallback callback) {
    _onlineCallbacks.remove(callback);
  }

  /// Clear all listeners
  void clearAllListeners() {
    _statusCallbacks.clear();
    _onlineCallbacks.clear();
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    clearAllListeners();
  }
}
