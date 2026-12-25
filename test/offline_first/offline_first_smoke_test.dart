import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/sync/sync_manager.dart';
import 'package:zemen/core/sync/sync_scheduler.dart';
import '../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // SyncScheduler binds to Supabase.instance during singleton construction.
    // Initialize the same isolated test client used by the integration suite
    // before the smoke test first touches SyncScheduler.instance.
    await initializeTestSupabase();
  });

  group('Offline-first smoke tests', () {
    test('singleton services are available', () {
      expect(LocalPersistenceManager.instance, isNotNull);
      expect(ConnectivityHandler.instance, isNotNull);
      expect(SyncManager.instance, isNotNull);
      expect(SyncScheduler.instance, isNotNull);
    });

    test('cache config has safe defaults', () {
      const config = CacheConfig();
      expect(config.productTtl.inHours, 24);
      expect(config.profileTtl.inHours, 1);
      expect(config.searchTtl.inMinutes, 30);
    });

    test('sync scheduler config defaults are stable', () {
      const config = SyncSchedulerConfig();
      expect(config.syncOnConnect, isTrue);
      expect(config.periodicSync, isTrue);
      expect(config.syncInterval.inMinutes, 5);
    });
  });
}
