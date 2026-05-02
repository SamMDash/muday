import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/sync/sync_scheduler.dart';

/// Connectivity status provider
final connectivityStatusProvider =
    StateNotifierProvider<ConnectivityNotifier, ConnectivityStatus>((ref) {
  return ConnectivityNotifier();
});

/// Notifier for connectivity status
class ConnectivityNotifier extends StateNotifier<ConnectivityStatus> {
  final ConnectivityHandler _connectivity = ConnectivityHandler.instance;

  ConnectivityNotifier() : super(ConnectivityStatus.online) {
    _connectivity.addStatusListener((status) {
      state = status;
    });
  }
}

/// Provider to check if device is online
final isOnlineProvider = Provider<bool>((ref) {
  final status = ref.watch(connectivityStatusProvider);
  return status == ConnectivityStatus.online;
});

/// Provider to check if device is offline
final isOfflineProvider = Provider<bool>((ref) {
  final status = ref.watch(connectivityStatusProvider);
  return status == ConnectivityStatus.offline;
});

/// Provider for offline duration in seconds
final offlineDurationProvider = FutureProvider<int?>((ref) async {
  final connectivity = ConnectivityHandler.instance;
  return connectivity.offlineDurationSeconds;
});

/// Provider for pending sync count
final pendingSyncCountProvider =
    FutureProvider<int>((ref) async {
  final scheduler = SyncScheduler.instance;
  return await scheduler.getPendingCount();
});

/// Provider for sync statistics
final syncStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final scheduler = SyncScheduler.instance;
  return await scheduler.getSyncStats();
});

/// Provider to check if sync is in progress
final isSyncingProvider = Provider<bool>((ref) {
  final scheduler = SyncScheduler.instance;
  return scheduler.isSyncing;
});

/// Provider for offline banner visibility
final showOfflineIndicatorProvider = Provider<bool>((ref) {
  final isOffline = ref.watch(isOfflineProvider);
  return isOffline;
});

/// Provider for pending changes indicator
final hasPendingChangesProvider =
    FutureProvider<bool>((ref) async {
  final count = await ref.watch(pendingSyncCountProvider.future);
  return count > 0;
});
