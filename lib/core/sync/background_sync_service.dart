import 'dart:async';
import 'dart:ui';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:workmanager/workmanager.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/sync/delta_sync_processor.dart';
import 'package:zemen/core/sync/local_outbox_processor.dart';
import 'package:zemen/core/sync/sync_execution_lock.dart';
import 'package:zemen/core/sync/sync_manager.dart';
import 'package:zemen/features/auth/services/secure_supabase_local_storage.dart';
import 'package:zemen/core/utils/app_logger.dart';

const String mudayBackgroundSyncTask = 'com.mudayshop.app.sync';
const String _periodicTaskName = mudayBackgroundSyncTask;
const String _oneOffTaskName = 'muday-background-sync-once';

/// Must remain a top-level VM entry point for Android/iOS background engines.
@pragma('vm:entry-point')
void mudayBackgroundCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != mudayBackgroundSyncTask &&
        task != Workmanager.iOSBackgroundTask) {
      return true;
    }
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      try {
        await dotenv.load(fileName: '.env');
      } catch (_) {
        // Release builds may use compile-time/default public Supabase config.
      }
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
        authOptions: FlutterAuthClientOptions(
          localStorage: SecureSupabaseLocalStorage(
            persistSessionKey:
                'sb-${Uri.parse(SupabaseConfig.url).host.split('.').first}-auth-token',
          ),
        ),
      );

      final connectivity = await Connectivity().checkConnectivity();
      final online = connectivity.any((result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet ||
          result == ConnectivityResult.vpn);
      if (!online) return true;

      final client = Supabase.instance.client;
      final owner = client.auth.currentUser?.id;
      if (owner == null || client.auth.currentSession == null) {
        // Keep queued work intact. A future authenticated launch will retry.
        return true;
      }

      await AppDatabase.instance.database;
      final lock = SyncExecutionLock.instance;
      final token = await lock.acquire(owner);
      if (token == null) return true;

      try {
        if (client.auth.currentUser?.id != owner ||
            client.auth.currentSession == null) {
          return true;
        }
        final dio = Dio(BaseOptions(
          baseUrl: SupabaseConfig.url,
          connectTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
          receiveTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
          sendTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
          contentType: 'application/json',
        ));
        await SyncManager.instance.processPendingOperations(dio);
        if (client.auth.currentUser?.id != owner ||
            client.auth.currentSession == null) {
          return true;
        }
        await LocalOutboxProcessor.instance.processPending();
        if (client.auth.currentUser?.id != owner ||
            client.auth.currentSession == null) {
          return true;
        }
        await DeltaSyncProcessor.instance.pullPendingChanges();
        return true;
      } finally {
        await lock.release(token);
      }
    } catch (error, stackTrace) {
      AppLogger.getModuleLogger('BackgroundSync').e(
        'OS background sync failed; WorkManager will retry when eligible',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  });
}

/// Registers best-effort OS work. Foreground startup/resume/connectivity remain
/// the guaranteed recovery path and never wait for an OS background window.
class BackgroundSyncService {
  BackgroundSyncService._();

  static final BackgroundSyncService instance = BackgroundSyncService._();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await Workmanager().initialize(mudayBackgroundCallbackDispatcher);
    _initialized = true;
    await schedulePeriodic();
  }

  Future<void> schedulePeriodic() async {
    if (!_initialized) return;
    await Workmanager().registerPeriodicTask(
      _periodicTaskName,
      mudayBackgroundSyncTask,
      frequency: const Duration(minutes: 30),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 2),
    );
  }

  Future<void> scheduleOneOff() async {
    if (!_initialized) return;
    await Workmanager().registerOneOffTask(
      _oneOffTaskName,
      mudayBackgroundSyncTask,
      existingWorkPolicy: ExistingWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 1),
    );
  }
}
