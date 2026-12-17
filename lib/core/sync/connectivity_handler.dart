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

/// Resolves multi-interface connectivity results without assuming that the
/// first reported interface is the one carrying network traffic.
ConnectivityStatus mapConnectivityResults(List<ConnectivityResult> results) {
  final hasOnlineTransport = results.any(
    (result) => result == ConnectivityResult.mobile ||
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.ethernet ||
        result == ConnectivityResult.vpn,
  );
  if (hasOnlineTransport) return ConnectivityStatus.online;
  if (results.isEmpty || results.contains(ConnectivityResult.none)) {
    return ConnectivityStatus.offline;
  }
  return ConnectivityStatus.unknown;
}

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
  bool _isInitializing = false;
  DateTime? _lastOfflineTime;
  DateTime? _lastOnlineTime;

  // Callbacks
  final List<ConnectivityStatusCallback> _statusCallbacks = [];
  final List<OnlineCallback> _onlineCallbacks = [];

  ConnectivityHandler._internal();

  /// Initialize connectivity monitoring
  Future<void> initialize() async {
    if (_isInitializing || _connectivitySubscription != null) return;
    _isInitializing = true;
    try {
      try {
        final results = await _connectivity.checkConnectivity();
        _updateStatus(results);
      } catch (error) {
        _logger.w('Initial connectivity check failed', error: error);
      }

      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _updateStatus,
        onError: (error, stackTrace) {
          _logger.e(
            'Connectivity stream error',
            error: error,
            stackTrace: stackTrace,
          );
        },
      );
      _logger.d('Connectivity monitoring initialized');
    } catch (e, stackTrace) {
      _logger.e(
        'Error initializing connectivity handler',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      _isInitializing = false;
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

    final previousStatus = _currentStatus;
    final wasOnline = previousStatus == ConnectivityStatus.online;
    _currentStatus = newStatus;

    _logger.d('Connectivity status changed: $_currentStatus');

    if (newStatus == ConnectivityStatus.offline &&
        previousStatus != ConnectivityStatus.offline) {
      _lastOfflineTime = DateTime.now();
      _notifyStatusChanged(newStatus);
    } else if (newStatus == ConnectivityStatus.online && !wasOnline) {
      _lastOnlineTime = DateTime.now();
      final offlineDuration =
          _lastOnlineTime!.difference(_lastOfflineTime ?? _lastOnlineTime!);
      _logger.i(
        'Device came back online after ${offlineDuration.inSeconds}s offline',
      );

      _notifyStatusChanged(newStatus);
      // Initial online detection also needs to drain operations persisted
      // during the previous app session.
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
    for (final callback in List<ConnectivityStatusCallback>.from(_statusCallbacks)) {
      try {
        callback(status);
      } catch (e) {
        _logger.e('Error in connectivity callback', error: e);
      }
    }
  }

  /// Trigger all online callbacks
  void _triggerOnlineCallbacks() {
    for (final callback in List<OnlineCallback>.from(_onlineCallbacks)) {
      unawaited(
        Future<void>.sync(callback).catchError((Object error, StackTrace stackTrace) {
          _logger.e(
            'Error in online callback',
            error: error,
            stackTrace: stackTrace,
          );
        }),
      );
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
    if (_statusCallbacks.contains(callback)) return;
    _statusCallbacks.add(callback);
    try {
      callback(_currentStatus);
    } catch (error, stackTrace) {
      _logger.e(
        'Error in initial connectivity callback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Remove connectivity status listener
  void removeStatusListener(ConnectivityStatusCallback callback) {
    _statusCallbacks.remove(callback);
  }

  /// Register callback for when device comes online
  void addOnlineCallback(OnlineCallback callback) {
    if (!_onlineCallbacks.contains(callback)) {
      _onlineCallbacks.add(callback);
    }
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
    unawaited(_connectivitySubscription?.cancel());
    _connectivitySubscription = null;
    _isInitializing = false;
    clearAllListeners();
  }
}
