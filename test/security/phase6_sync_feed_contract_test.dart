import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String migration;
  late String deltaProcessor;
  late String localEntityStore;
  late String authService;
  late String addressService;
  late String addressProvider;
  late String scheduler;
  late String navigationProviders;
  late String sellerService;

  setUpAll(() {
    migration = File(
      'supabase/migrations/20261225200000_profile_seller_address_sync_feed.sql',
    ).readAsStringSync();
    deltaProcessor = File('lib/core/sync/delta_sync_processor.dart').readAsStringSync();
    localEntityStore = File('lib/core/database/local_entity_store.dart').readAsStringSync();
    authService = File('lib/features/auth/services/auth_service.dart').readAsStringSync();
    addressService = File('lib/features/profile/services/address_service.dart').readAsStringSync();
    addressProvider = File('lib/features/profile/presentation/providers/address_provider.dart').readAsStringSync();
    scheduler = File('lib/core/sync/sync_scheduler.dart').readAsStringSync();
    navigationProviders = File('lib/shared/providers/navigation_providers.dart').readAsStringSync();
    sellerService = File('lib/shared/services/seller_service.dart').readAsStringSync();
  });

  group('Phase 6 durable change-feed contract', () {
    test('adds only the intended profile, seller, and address feed types', () {
      expect(migration, contains("'profile'"));
      expect(migration, contains("'seller_profile'"));
      expect(migration, contains("'profile_address'"));
      expect(migration, contains('user_sync_changes_entity_type_check'));
    });

    test('feed reads remain owner-scoped and trigger functions are not callable by clients', () {
      expect(migration, contains('private.capture_profile_sync_change'));
      expect(migration, contains('private.capture_seller_profile_sync_change'));
      expect(migration, contains('private.capture_profile_address_sync_change'));
      expect(migration, contains('security definer'));
      expect(migration, contains("set search_path = ''"));
      expect(migration, contains('from public, anon, authenticated'));
      expect(migration, contains('pg_advisory_xact_lock'));
    });

    test('profile projection includes server-owned role but excludes auth identity', () {
      final start = migration.indexOf('create or replace function private.capture_profile_sync_change()');
      final end = migration.indexOf('revoke all on function private.capture_profile_sync_change()', start);
      final body = migration.substring(start, end);
      expect(body, contains("'notification_preferences'"));
      expect(body, contains("'role', new.role"));
      expect(body, isNot(contains("'email'")));
      expect(body, isNot(contains("'registration_fee_paid'")));
    });

    test('seller projection carries server-authoritative approval and verification', () {
      final start = migration.indexOf('create or replace function private.capture_seller_profile_sync_change()');
      final end = migration.indexOf('revoke all on function private.capture_seller_profile_sync_change()', start);
      final body = migration.substring(start, end);
      expect(body, contains("'seller_profile'"));
      expect(body, contains("'approval_status'"));
      expect(body, contains("'is_verified'"));
      expect(body, isNot(contains("'email'")));
    });

    test('address changes include owner-bound payloads and delete tombstones', () {
      final start = migration.indexOf('create or replace function private.capture_profile_address_sync_change()');
      final end = migration.indexOf('revoke all on function private.capture_profile_address_sync_change()', start);
      final body = migration.substring(start, end);
      expect(body, contains("v_owner := new.user_id"));
      expect(body, contains("'user_id', new.user_id"));
      expect(body, contains("v_deleted_at := (extract"));
      expect(body, contains("values (v_owner, 'profile_address'"));
    });

    test('client pulls all three new feed types and validates owner projections', () {
      expect(deltaProcessor, contains("'profile'"));
      expect(deltaProcessor, contains("'seller_profile'"));
      expect(deltaProcessor, contains("'profile_address'"));
      expect(deltaProcessor, contains('Profile feed projection is invalid'));
      expect(deltaProcessor, contains('Seller profile feed projection is invalid'));
      expect(deltaProcessor, contains('Address feed projection is invalid'));
      expect(deltaProcessor, contains('sequence <= previousSequence'));
    });

    test('delta application never overwrites pending or failed local intent', () {
      // Outbox rows in either unresolved state protect the local entity from
      // snapshot replacement, while failed entity state is also recognized.
      expect(localEntityStore, contains("status IN ('pending', 'failed')"));
      expect(localEntityStore, contains("existing.first['sync_state'] == 'pending'"));
      expect(localEntityStore, contains("localRows.first['sync_state'] == 'failed'"));
      expect(localEntityStore, contains("'sync_state': 'failed'"));
      expect(localEntityStore, contains('Unresolved local mutation blocks delta'));
      expect(localEntityStore, contains('Pending local default-address mutation blocks the address delta page'));
      expect(localEntityStore, contains("'seller': payload"));
      expect(localEntityStore, contains("'products': existingPayload['products']"));
      expect(localEntityStore, contains("columns: ['sync_state', 'deleted_at', 'payload']"));
    });

    test('profile and seller deltas reconcile into authenticated local identity', () {
      expect(authService, contains("_localEntityStore.watch('profile')"));
      expect(authService, contains("_localEntityStore.watch('seller_profile')"));
      expect(authService, contains('loadPendingProfileUpdates'));
      // The handler validates the feed row against the initially authenticated
      // identity, then rechecks session generation after asynchronous work.
      expect(authService, contains("payload['id']?.toString() != initial.id"));
      expect(authService, contains('_isCurrentSession(session, generation)'));
      expect(authService, contains('_applySyncedSellerProfileChange'));
    });

    test('address provider observes local and cross-device SQLite changes', () {
      expect(addressService, contains("watch('profile_address')"));
      expect(addressProvider, contains('_service.watchAddresses()'));
      expect(addressProvider, contains('_applyLocalAddressSnapshot'));
      expect(navigationProviders, contains("ref.watch(localEntitiesProvider('seller_profile'))"));
      expect(sellerService, contains('cachedRole != \'seller\' || cachedApproval != \'approved\''));
    });

    test('realtime only wakes the durable cursor pull for the active owner', () {
      expect(migration, contains('alter publication supabase_realtime add table public.user_sync_changes'));
      expect(scheduler, contains("table: 'user_sync_changes'"));
      expect(scheduler, contains("column: 'user_id'"));
      expect(scheduler, contains('_performSync()'));
    });
  });
}
