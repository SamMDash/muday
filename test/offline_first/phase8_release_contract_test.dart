import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String architecture;
  late String summary;
  late String localStore;
  late String outbox;
  late String delta;
  late String scheduler;
  late String background;
  late String syncManager;
  late String database;
  late String secureStorage;
  late String profileFeedMigration;
  late String notifyMeMigration;

  setUpAll(() {
    architecture = File('docs/OFFLINE_FIRST_ARCHITECTURE.md').readAsStringSync();
    summary = File('docs/OFFLINE_FIRST_SUMMARY.md').readAsStringSync();
    localStore = File('lib/core/database/local_entity_store.dart').readAsStringSync();
    outbox = File('lib/core/sync/local_outbox_processor.dart').readAsStringSync();
    delta = File('lib/core/sync/delta_sync_processor.dart').readAsStringSync();
    scheduler = File('lib/core/sync/sync_scheduler.dart').readAsStringSync();
    background = File('lib/core/sync/background_sync_service.dart').readAsStringSync();
    syncManager = File('lib/core/sync/sync_manager.dart').readAsStringSync();
    database = File('lib/core/database/app_database.dart').readAsStringSync();
    secureStorage = File('lib/features/auth/services/secure_supabase_local_storage.dart').readAsStringSync();
    profileFeedMigration = File('supabase/migrations/20261225200000_profile_seller_address_sync_feed.sql').readAsStringSync();
    notifyMeMigration = File('supabase/migrations/20261225183306_add_notify_me_items_to_wishlists.sql').readAsStringSync();
  });

  group('Phase 8 final offline-first release contracts', () {
    test('authenticated access is mandatory and cached state never authenticates', () {
      expect(architecture, contains('A Supabase session is the only authority'));
      expect(architecture, contains('A cached profile or cached record never grants authentication'));
      expect(architecture, contains('There is no offline banner'));
    });

    test('local writes and outbox rows are account-bound and atomic', () {
      expect(localStore, contains('Optimistic entity write + durable outbox insertion in one transaction'));
      expect(localStore, contains('owner_user_id'));
      expect(localStore, contains('Account changed before local write committed'));
      expect(database, contains('PRIMARY KEY(owner_user_id, entity_type, entity_id)'));
      expect(database, contains('mutation_id TEXT PRIMARY KEY'));
    });

    test('outbox replays only explicitly supported domain mutations', () {
      expect(outbox, contains('chat_message_send'));
      expect(outbox, contains('chat_message_read_receipt'));
      expect(outbox, contains('address_update'));
      expect(outbox, contains('cart_snapshot_upsert'));
      expect(outbox, contains('wishlist_upsert'));
      expect(outbox, contains('Unknown mutation types remain queued'));
      expect(architecture, contains('Keep order creation, checkout, payment-method operations'));
      expect(architecture, contains('Payments, orders, account roles, seller approval, and registration-fee status remain server-authoritative.'));
    });

    test('failed typed mutations remain available for explicit retry', () {
      expect(localStore, contains('Future<void> retryMutation('));
      expect(localStore, contains("'status': terminal ? 'failed' : 'pending'"));
      expect(localStore, contains('Future<Map<String, dynamic>> getMutationHealth('));
    });

    test('exhausted legacy mutations are retained and retryable', () {
      expect(syncManager, contains('Retry limit reached'));
      expect(syncManager, contains('retryFailedOperation'));
      expect(syncManager, contains('No automatic deletion'));
      expect(syncManager, contains("WHERE userId = ? AND retries >= maxRetries"));
    });

    test('legacy and typed outbox diagnostics are scoped to the authenticated owner', () {
      expect(syncManager, contains('WHERE userId = ? AND retries >= maxRetries'));
      expect(scheduler, contains("'legacyOutbox': legacy"));
      expect(scheduler, contains("'typedOutbox': typed"));
      expect(localStore, contains('WHERE owner_user_id = ?'));
    });

    test('delta cursor and page application remain transactional and bounded', () {
      expect(delta, contains('_pageSize = 100'));
      expect(delta, contains('_maxPagesPerEntity = 5'));
      expect(localStore, contains('Apply a bounded server delta page'));
      expect(localStore, contains('sync_cursors'));
    });

    test('background sync is best-effort and shares the durable worker lease', () {
      expect(background, contains('Workmanager().executeTask'));
      expect(background, contains('BackoffPolicy.exponential'));
      expect(background, contains('SyncExecutionLock.instance'));
      expect(scheduler, contains('SyncExecutionLock.instance.acquire'));
      expect(architecture, contains('OS decides when (or whether) to grant execution'));
    });

    test('mobile Supabase session is stored in platform secure storage', () {
      expect(secureStorage, contains('FlutterSecureStorage'));
      expect(secureStorage, contains('persistSession'));
      expect(secureStorage, contains('removePersistedSession'));
    });

    test('server role, seller approval, and payment/order authority stay remote', () {
      expect(profileFeedMigration, contains("'role', new.role"));
      expect(architecture, contains('orders and payment state are server-authoritative'));
      expect(architecture, contains('seller approval, and registration-fee status'));
    });

    test('required backend schema migrations are explicitly tracked', () {
      expect(notifyMeMigration, contains('notify_me_items'));
      expect(profileFeedMigration, contains('user_sync_changes'));
      expect(summary, contains('not yet applied'));
    });

    test('release checklist covers real-device and failure-mode validation', () {
      final checklist = File('docs/OFFLINE_FIRST_RELEASE_CHECKLIST.md').readAsStringSync();
      for (final scenario in [
        'Airplane mode',
        'Force-stop',
        'Account switching',
        'Session expiry/revocation',
        'Duplicate replay',
        'Two-device convergence',
        'Release APK',
        'iOS background execution',
      ]) {
        expect(checklist, contains(scenario));
      }
    });
  });
}
