import 'package:dio/dio.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/sync/sync_manager.dart';
import 'package:zemen/core/sync/sync_scheduler.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Initializes the complete offline-first system
/// 
/// Call this in main.dart before app launch
/// 
/// Example:
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   
///   // Initialize all services
///   await OfflineFirstInitializer.initialize(
///     httpClient: dioInstance,
///   );
///   
///   runApp(MyApp());
/// }
/// ```
class OfflineFirstInitializer {
  static final ModuleLogger _logger =
      AppLogger.getModuleLogger('OfflineFirstInitializer');

  /// Initialize all offline-first services
  static Future<void> initialize({
    required Dio httpClient,
    SyncSchedulerConfig? syncConfig,
  }) async {
    try {
      _logger.d('Starting OfflineFirst System Initialization...\n');

      // 1. Initialize database
      _logger.d('❶ Initializing Database...');
      await AppDatabase.instance.database;
      _logger.d('   ✓ Database initialized\n');

      // 2. Initialize connectivity handler
      _logger.d('❷ Initializing Connectivity Handler...');
      final connectivity = ConnectivityHandler.instance;
      await connectivity.initialize();
      _logger.d(
        '   ✓ Connectivity initialized (status: ${connectivity.status})\n',
      );

      // 4. Initialize image cache
      _logger.d('❹ Initializing Image Cache Manager...');
      await ImageCacheManager.instance.initialize();
      _logger.d('   ✓ Image cache initialized\n');

      // 5. Initialize sync manager
      _logger.d('❺ Initializing Sync Manager...');
      SyncManager.instance.setCallbacks(
        onSuccess: (operation) async {
          _logger.i(
            '✓ Sync Success: ${operation.method} ${operation.endpoint}',
          );
        },
        onFailure: (operation, error, st) async {
          _logger.e(
            '✗ Sync Failed: ${operation.method} ${operation.endpoint}',
            error: error,
          );
        },
      );
      _logger.d('   ✓ Sync manager initialized\n');

      // 6. Initialize sync scheduler
      _logger.d('❻ Initializing Sync Scheduler...');
      final scheduler = SyncScheduler.instance;
      await scheduler.initialize(
        httpClient: httpClient,
        config: syncConfig ?? const SyncSchedulerConfig(),
      );
      _logger.d('   ✓ Sync scheduler initialized\n');

      _logger.d(
        '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n'
        'OfflineFirst System Ready! 🚀\n'
        '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n',
      );

      // Print initialization summary
      await _printInitializationSummary();
    } catch (e, st) {
      _logger.e(
        'Critical Error: OfflineFirst initialization failed!',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Print initialization summary
  static Future<void> _printInitializationSummary() async {
    try {
      final db = AppDatabase.instance;
      final stats = await db.getDatabaseStats();

      _logger.d('''
📊 SYSTEM STATUS:
  Database Statistics:
    - User Profiles: ${stats['user_profile']}
    - Products: ${stats['products']}
    - Cart Items: ${stats['cart']}
    - Wishlist Items: ${stats['wishlist']}
    - Orders: ${stats['orders']}
    - Pending Syncs: ${stats['pendingSync']}

  Connectivity:
    - Current Status: ${ConnectivityHandler.instance.status}
    - Is Online: ${ConnectivityHandler.instance.isOnline}
''');
    } catch (e) {
      _logger.e('Error printing summary', error: e);
    }
  }

  /// Get initialization checklist
  static Future<Map<String, bool>> getInitializationChecklist() async {
    try {
      return {
        'Database': true,
        'Connectivity': ConnectivityHandler.instance.isOnline,
         'Sync Manager': true,
         'Sync Scheduler': true,
         'Image Cache': true,
       };
    } catch (e) {
      _logger.e('Error getting checklist', error: e);
      return {};
    }
  }

  /// Cleanup when app closes
  static Future<void> dispose() async {
    _logger.d('Cleaning up OfflineFirst System...');
    SyncScheduler.instance.dispose();
    ConnectivityHandler.instance.dispose();
    ImageCacheManager.instance.dispose();
    await AppDatabase.instance.close();
    _logger.d('Cleanup complete');
  }
}
