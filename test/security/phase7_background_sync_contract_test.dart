import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String backgroundService;
  late String executionLock;
  late String scheduler;
  late String appDelegate;
  late String infoPlist;
  late String pubspec;
  late String mainSource;
  late String androidBuild;

  setUpAll(() {
    backgroundService = File('lib/core/sync/background_sync_service.dart').readAsStringSync();
    executionLock = File('lib/core/sync/sync_execution_lock.dart').readAsStringSync();
    scheduler = File('lib/core/sync/sync_scheduler.dart').readAsStringSync();
    appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
    pubspec = File('pubspec.yaml').readAsStringSync();
    mainSource = File('lib/main.dart').readAsStringSync();
    androidBuild = File('android/app/build.gradle.kts').readAsStringSync();
  });

  group('Phase 7 background execution contract', () {
    test('uses a retained top-level Workmanager entry point', () {
      expect(backgroundService, contains('@pragma(\'vm:entry-point\')'));
      expect(backgroundService, contains('void mudayBackgroundCallbackDispatcher()'));
      expect(pubspec, contains('workmanager: ^0.9.0+4'));
    });

    test('background worker restores secure Supabase session and refuses guest work', () {
      expect(backgroundService, contains('SecureSupabaseLocalStorage'));
      expect(backgroundService, contains('client.auth.currentSession == null'));
      expect(backgroundService, contains('LocalOutboxProcessor.instance.processPending()'));
      expect(backgroundService, contains('DeltaSyncProcessor.instance.pullPendingChanges()'));
      expect(backgroundService, contains('SyncManager.instance.processPendingOperations(dio)'));
    });

    test('background execution is network and battery constrained with retry backoff', () {
      expect(backgroundService, contains('NetworkType.connected'));
      expect(backgroundService, contains('requiresBatteryNotLow: true'));
      expect(backgroundService, contains('BackoffPolicy.exponential'));
      expect(backgroundService, contains('Duration(minutes: 30)'));
    });

    test('foreground and OS workers share an expiring SQLite lease', () {
      expect(executionLock, contains("_table = 'sync_execution_lock'"));
      expect(executionLock, contains('lease_until'));
      expect(executionLock, contains('lock_token'));
      expect(scheduler, contains('SyncExecutionLock.instance.acquire'));
      expect(scheduler, contains('SyncExecutionLock.instance.release'));
      expect(backgroundService, contains('SyncExecutionLock.instance'));
    });

    test('app resume and connectivity restoration request a best-effort OS run', () {
      expect(scheduler, contains('BackgroundSyncService.instance.scheduleOneOff()'));
      expect(mainSource, contains('BackgroundSyncService.instance.initialize()'));
    });

    test('Android minimum SDK matches Workmanager requirements', () {
      expect(androidBuild, contains('minSdk = maxOf(flutter.minSdkVersion, 23)'));
    });

    test('iOS registers its permitted task and background fetch capability', () {
      expect(appDelegate, contains('WorkmanagerPlugin.registerLaunchHandlers()'));
      expect(appDelegate, contains('WorkmanagerPlugin.setPluginRegistrantCallback'));
      expect(appDelegate, contains('com.mudayshop.app.sync'));
      expect(infoPlist, contains('<string>fetch</string>'));
      expect(infoPlist, contains('<string>com.mudayshop.app.sync</string>'));
    });
  });
}
