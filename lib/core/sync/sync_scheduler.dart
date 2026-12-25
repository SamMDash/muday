import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/sync/sync_manager.dart';
import 'package:zemen/core/sync/local_outbox_processor.dart';
import 'package:zemen/core/sync/delta_sync_processor.dart';
import 'package:zemen/core/sync/sync_execution_lock.dart';
import 'package:zemen/core/sync/background_sync_service.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Configuration for sync scheduler
class _ResumeSyncObserver with WidgetsBindingObserver {
  _ResumeSyncObserver(this.onResume);

  final VoidCallback onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}

class SyncSchedulerConfig {
  /// How often to sync pending operations (if online)
  final Duration syncInterval;

  /// How often to clean up old operations
  final Duration cleanupInterval;

  /// Whether to sync immediately when coming online
  final bool syncOnConnect;

  /// Whether to sync periodically even if idle
  final bool periodicSync;

  const SyncSchedulerConfig({
    this.syncInterval = const Duration(minutes: 5),
    this.cleanupInterval = const Duration(hours: 1),
    this.syncOnConnect = true,
    this.periodicSync = true,
  });
}

/// Handles background synchronization of offline operations
/// 
/// Features:
/// - Periodic sync intervals
/// - Sync on reconnection
/// - Automatic cleanup of old operations
/// - Exponential backoff for failures
/// - Configurable sync frequency
class SyncScheduler {
  static final SyncScheduler _instance = SyncScheduler._internal();
  static SyncScheduler get instance => _instance;

  final ModuleLogger _logger = AppLogger.getModuleLogger('SyncScheduler');
  final SyncManager _syncManager = SyncManager.instance;
  final ConnectivityHandler _connectivity = ConnectivityHandler.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  late SyncSchedulerConfig _config;
  late Dio _httpClient;

  Timer? _syncTimer;
  Timer? _cleanupTimer;
  bool _isInitialized = false;
  bool _isSyncing = false;
  _ResumeSyncObserver? _lifecycleObserver;
  StreamSubscription<AuthState>? _authStateSubscription;
  RealtimeChannel? _changeFeedChannel;
  String? _changeFeedOwner;

  SyncScheduler._internal();

  /// Initialize the sync scheduler
  /// Must be called early in app lifecycle
  Future<void> initialize({
    required Dio httpClient,
    SyncSchedulerConfig config = const SyncSchedulerConfig(),
  }) async {
    if (_isInitialized) return;

    _httpClient = httpClient;
    _config = config;

    _logger.d('Initializing SyncScheduler');

    _authStateSubscription = _supabase.auth.onAuthStateChange.listen((_) {
      unawaited(_refreshChangeFeedSubscription());
    });
    await _refreshChangeFeedSubscription();

    // Resume is another silent synchronization trigger. It never blocks
    // the resumed frame or displays an offline/sync status banner.
    _lifecycleObserver = _ResumeSyncObserver(() {
      if (_connectivity.isOnline) {
        unawaited(_performSync());
        unawaited(BackgroundSyncService.instance.scheduleOneOff());
      }
    });
    WidgetsBinding.instance.addObserver(_lifecycleObserver!);

    // Listen for connectivity changes
    _connectivity.addOnlineCallback(_handleOnline);

    // Start periodic sync if configured
    if (_config.periodicSync) {
      _startPeriodicSync();
    }

    // Start cleanup task
    _startCleanupTask();

    _isInitialized = true;
    _logger.d('SyncScheduler initialized');
    if (_config.syncOnConnect && _connectivity.isOnline) {
      unawaited(_performSync());
    }
  }

  /// Start periodic sync timer
  void _startPeriodicSync() {
    _syncTimer =
        Timer.periodic(_config.syncInterval, (_) {
          unawaited(_performSync());
        });

    _logger.d(
      'Started periodic sync every ${_config.syncInterval.inMinutes} minutes',
    );
  }

  Future<void> _refreshChangeFeedSubscription() async {
    final owner = _supabase.auth.currentUser?.id;
    final hasSession = _supabase.auth.currentSession != null;
    if (!hasSession || owner == null || owner.isEmpty) {
      final previous = _changeFeedChannel;
      _changeFeedChannel = null;
      _changeFeedOwner = null;
      if (previous != null) await _supabase.removeChannel(previous);
      return;
    }
    if (_changeFeedOwner == owner && _changeFeedChannel != null) return;

    final previous = _changeFeedChannel;
    _changeFeedChannel = null;
    _changeFeedOwner = null;
    if (previous != null) await _supabase.removeChannel(previous);
    if (_supabase.auth.currentUser?.id != owner ||
        _supabase.auth.currentSession == null) {
      return;
    }

    final channel = _supabase
        .channel('user-sync-changes-$owner')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'user_sync_changes',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: owner,
          ),
          callback: (_) {
            if (_supabase.auth.currentUser?.id == owner &&
                _supabase.auth.currentSession != null &&
                _connectivity.isOnline) {
              // Realtime is only a wake-up signal. Cursor pulls recover events
              // missed during suspension or a disconnected WebSocket.
              unawaited(_performSync());
            }
          },
        )
        .subscribe();
    if (_supabase.auth.currentUser?.id == owner &&
        _supabase.auth.currentSession != null) {
      _changeFeedChannel = channel;
      _changeFeedOwner = owner;
    } else {
      await _supabase.removeChannel(channel);
    }
  }

  /// Start cleanup timer
  void _startCleanupTask() {
    _cleanupTimer =
        Timer.periodic(_config.cleanupInterval, (_) {
          unawaited(_performCleanup());
        });

    _logger.d(
      'Started cleanup task every ${_config.cleanupInterval.inMinutes} minutes',
    );
  }

  /// Handle device coming back online
  Future<void> _handleOnline() async {
    if (!_config.syncOnConnect) return;
    if (!_connectivity.isOnline) return;

    _logger.d('Device came online - triggering sync');
    unawaited(BackgroundSyncService.instance.scheduleOneOff());
    await _performSync();
  }

  /// Perform sync operation
  Future<void> _performSync() async {
    if (_isSyncing) {
      _logger.d('Sync already in progress, skipping');
      return;
    }

    if (!_connectivity.isOnline) {
      _logger.d('Device offline, skipping sync');
      return;
    }

    // Never drain an outbox while signed out. Logout clears pending writes;
    // this guard also protects cold starts before auth restoration completes.
    if (Supabase.instance.client.auth.currentSession == null) {
      _logger.d('No authenticated session, skipping sync');
      return;
    }

    final lockToken = await SyncExecutionLock.instance.acquire(
      Supabase.instance.client.auth.currentUser!.id,
    );
    if (lockToken == null) {
      _logger.d('Another foreground/background worker owns the sync lease');
      return;
    }
    _isSyncing = true;

    try {
      _logger.d('Starting sync of pending operations');
      final successCount =
          await _syncManager.processPendingOperations(_httpClient);
      final localOutboxCount =
          await LocalOutboxProcessor.instance.processPending();
      if (localOutboxCount > 0) {
        _logger.i('Successfully synced $localOutboxCount local mutations');
      }

      // Push local intent before pulling server snapshots. If a local snapshot
      // is still pending, the delta transaction refuses to overwrite it.
      final deltaCount =
          await DeltaSyncProcessor.instance.pullPendingChanges();
      if (deltaCount > 0) {
        _logger.i('Applied $deltaCount server changes to local storage');
      }

      if (successCount > 0) {
        _logger.i('Successfully synced $successCount operations');
      }
    } catch (e) {
      _logger.e('Error during sync', error: e);
    } finally {
      _isSyncing = false;
      await SyncExecutionLock.instance.release(lockToken);
    }
  }

  /// Perform cleanup operation
  Future<void> _performCleanup() async {
    try {
      _logger.d('Starting cleanup of expired operations');
      await _syncManager.clearExpiredOperations();

      // Get and log stats
      final stats = await _syncManager.getSyncStats();
      _logger.d('Sync stats: $stats');
    } catch (e) {
      _logger.e('Error during cleanup', error: e);
    }
  }

  /// Manually trigger sync (useful for pull-to-refresh)
  Future<void> triggerSync() async {
    _logger.d('Manual sync triggered');
    await _performSync();
  }

  /// Get current sync status
  bool get isSyncing => _isSyncing;

  /// Get number of pending operations
  Future<int> getPendingCount() async {
    final operations = await _syncManager.getPendingOperations();
    return operations.length;
  }

  /// Get sync statistics
  Future<Map<String, dynamic>> getSyncStats() async {
    final owner = _supabase.auth.currentUser?.id;
    if (owner == null || _supabase.auth.currentSession == null) {
      return const {
        'authenticated': false,
        'legacyOutbox': {'totalPending': 0, 'totalFailed': 0},
        'typedOutbox': {'pending': 0, 'failed': 0, 'total': 0},
      };
    }
    final legacy = await _syncManager.getSyncStats();
    if (_supabase.auth.currentUser?.id != owner ||
        _supabase.auth.currentSession == null) {
      return const {'authenticated': false};
    }
    final typed = await LocalEntityStore().getMutationHealth(
      expectedUserId: owner,
    );
    return {
      'authenticated': true,
      'legacyOutbox': legacy,
      'typedOutbox': typed,
      'isSyncing': _isSyncing,
    };
  }

  /// Dispose resources
  void dispose() {
    _syncTimer?.cancel();
    _cleanupTimer?.cancel();
    _connectivity.removeOnlineCallback(_handleOnline);
    _authStateSubscription?.cancel();
    _authStateSubscription = null;
    final channel = _changeFeedChannel;
    _changeFeedChannel = null;
    _changeFeedOwner = null;
    if (channel != null) unawaited(_supabase.removeChannel(channel));
    final observer = _lifecycleObserver;
    if (observer != null) WidgetsBinding.instance.removeObserver(observer);
    _lifecycleObserver = null;
    _isInitialized = false;
    _logger.d('SyncScheduler disposed');
  }
}
