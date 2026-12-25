import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 3 authentication and recovery', () {
    late String authState;
    late String authService;
    late String router;
    late String resetScreen;
    late String authConfig;
    late String authApiService;
    late String nativeProfileEditor;
    late String loginScreen;
    late String registerScreen;
    late String forgotPasswordScreen;
    late String confirmationScreen;

    setUpAll(() {
      authState = File('lib/features/auth/services/auth_state.dart').readAsStringSync();
      authService = File('lib/features/auth/services/auth_service.dart').readAsStringSync();
      router = File('lib/main.dart').readAsStringSync();
      resetScreen = File('lib/features/profile/presentation/screens/reset_password_screen.dart').readAsStringSync();
      authConfig = File('supabase/config.toml').readAsStringSync();
      authApiService = File('lib/features/auth/services/auth_api_service.dart').readAsStringSync();
      nativeProfileEditor = File('lib/features/profile/presentation/screens/my_info_screen.dart').readAsStringSync();
      loginScreen = File('lib/features/auth/presentation/screens/login_screen.dart').readAsStringSync();
      registerScreen = File('lib/features/auth/presentation/screens/register_screen.dart').readAsStringSync();
      forgotPasswordScreen = File('lib/features/auth/presentation/screens/forgot_password_screen.dart').readAsStringSync();
      confirmationScreen = File('lib/features/auth/presentation/screens/email_confirmation_screen.dart').readAsStringSync();
    });

    test('keeps password recovery distinct from ordinary authenticated sessions', () {
      expect(authState.contains('final bool isPasswordRecovery;'), isTrue);
      expect(authService.contains('AuthChangeEvent.passwordRecovery'), isTrue);
      expect(authService.contains('passwordRecovery: true'), isTrue);
      expect(authService.contains('AuthChangeEvent.userUpdated'), isTrue);
      expect(authService.contains('_authSubscription?.cancel()'), isTrue);
      expect(authService.contains('_initialSessionTimeout?.cancel()'), isTrue);
      expect(authService.contains('AuthStateUpdate(isPasswordRecovery: false)'), isTrue);
      expect(router.contains('A verified recovery link must reach the password form'), isTrue);
      expect(resetScreen.contains('authState.isPasswordRecovery'), isTrue);
    });

    test('email changes use Supabase Auth rather than direct profile-table writes', () {
      expect(authService.contains('Future<bool> updateEmail(String email'), isTrue);
      expect(authService.contains('UserAttributes(email: normalizedEmail, nonce: nonce)'), isTrue);
      expect(authService.contains('Future<bool> requestReauthentication()'), isTrue);
      expect(authService.contains('emailRedirectTo: kIsWeb'), isTrue);
      expect(authService.contains('nonce: emailChangeNonce'), isTrue);
      expect(nativeProfileEditor.contains('requestReauthentication()'), isTrue);
      expect(nativeProfileEditor.contains('emailChangeNonce: emailChangeNonce'), isTrue);
      expect(authService.contains("updates['email'] = email"), isFalse);
      expect(authService.contains('await FcmPushService.instance.unregisterCurrentDevice();'), isTrue);
    });

    test('native auth responses do not reveal account existence or credentials', () {
      expect(authService.contains('Email or password is incorrect. Please try again.'), isTrue);
      expect(authService.contains('We could not create the account with those details.'), isTrue);
      expect(authService.contains('We could not create the seller account with those details.'), isTrue);
      expect(authService.contains('Apple sign-in could not be completed.'), isTrue);
      expect(authApiService.contains('response.user?.email:'), isFalse);
      expect(authApiService.contains('response.session:'), isFalse);
      expect(registerScreen.contains('Register button pressed with email:'), isFalse);
      expect(registerScreen.contains('Calling authService.register with email:'), isFalse);
      expect(loginScreen.contains('final message = e.toString()'), isFalse);
      expect(forgotPasswordScreen.contains('If an account exists for this address, recovery instructions will be sent.'), isTrue);
      expect(forgotPasswordScreen.contains('dispatched to \${_emailController.text}'), isFalse);
      expect(confirmationScreen.contains('If this address is eligible, a new verification email will be sent.'), isTrue);
      expect(confirmationScreen.contains('We could not resend the email.'), isFalse);
    });

    test('profile email synchronization is left to the auth-user database trigger', () {
      expect(authService.contains('final emailUpdated = await updateEmail(email, nonce: emailChangeNonce);'), isTrue);
      expect(authService.contains('if (updates.isEmpty) return true;'), isTrue);
      expect(authService.contains("updates['email']"), isFalse);
    });

    test('canonical web and native callback URLs are allowlisted', () {
      expect(authConfig.contains('https://app.mudayshop.com'), isTrue);
      expect(authConfig.contains('https://app.mudayshop.com/reset-password'), isTrue);
      expect(authConfig.contains('"muday://auth"'), isTrue);
      expect(authConfig.contains('"com.mudayshop.app://auth"'), isFalse);
      expect(authApiService.contains("emailRedirectTo: 'muday://auth'"), isFalse);
      expect(authApiService.contains('emailRedirectTo: kIsWeb'), isTrue);
      expect(authApiService.contains('no duplicate resend is needed'), isTrue);
    });
  });

  group('Phase 3 notification and device delivery', () {
    late String notificationService;
    late String androidManifest;
    late String pushFunction;
    late String iosEntitlements;
    late String preferencesModel;
    late String fcmService;
    late String pushRetryMigration;
    late String pushAuditMigration;
    late String pushAttemptTimeMigration;
    late String pushRetryWorkerMigration;
    late String cronHistoryCleanupMigration;

    setUpAll(() {
      notificationService = File('lib/features/notifications/presentation/providers/notification_provider.dart').readAsStringSync();
      androidManifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      pushFunction = File('supabase/functions/send-push-notification/index.ts').readAsStringSync();
      iosEntitlements = File('ios/Runner/Runner.entitlements').readAsStringSync();
      preferencesModel = File('lib/features/notifications/data/models/notification_preferences_model.dart').readAsStringSync();
      fcmService = File('lib/features/notifications/data/services/fcm_push_service.dart').readAsStringSync();
      pushRetryMigration = File('supabase/migrations/20261223044926_retry_stale_push_delivery_claims.sql').readAsStringSync();
      pushAuditMigration = File('supabase/migrations/20261223045213_preserve_push_delivery_audit_on_token_removal.sql').readAsStringSync();
      pushAttemptTimeMigration = File('supabase/migrations/20261223050050_track_push_delivery_attempt_time.sql').readAsStringSync();
      pushRetryWorkerMigration = File('supabase/migrations/20261223050758_schedule_push_delivery_retries.sql').readAsStringSync();
      cronHistoryCleanupMigration = File('supabase/migrations/20261223051139_prune_push_retry_cron_history.sql').readAsStringSync();
    });

    test('notification data service does not reference widget/notifier mounted state', () {
      final serviceEnd = notificationService.indexOf('class NotificationPageResult');
      expect(serviceEnd, greaterThan(0));
      final serviceSource = notificationService.substring(0, serviceEnd);
      expect(serviceSource.contains('mounted'), isFalse);
    });

    test('Android callback and verified app links use the Muday domain', () {
      expect(androidManifest.contains('android:scheme="muday" android:host="auth"'), isTrue);
      expect(androidManifest.contains('android:host="app.mudayshop.com"'), isTrue);
      expect(androidManifest.contains('muday.com'), isFalse);
    });

    test('iOS associated domain matches the canonical Muday app host', () {
      expect(iosEntitlements.contains('applinks:app.mudayshop.com'), isTrue);
    });

    test('local notification banners respect each category preference', () {
      expect(preferencesModel.contains('bool allowsType(String type)'), isTrue);
      expect(preferencesModel.contains('return orderUpdates;'), isTrue);
      expect(preferencesModel.contains('return promotions;'), isTrue);
      expect(preferencesModel.contains('return restockAlerts;'), isTrue);
      expect(preferencesModel.contains('return securityAlerts;'), isTrue);
      expect(preferencesModel.contains('return messageAlerts;'), isTrue);
      expect(notificationService.contains('state.preferences.allowsType(notification.type)'), isTrue);
    });

    test('FCM token refresh and cleanup are safe across account switches', () {
      expect(fcmService.contains('_registerTokenSafely(token)'), isTrue);
      expect(fcmService.contains('client.auth.currentUser?.id != userId'), isTrue);
      expect(fcmService.contains('client.auth.currentUser?.id == userId'), isTrue);
      expect(fcmService.contains('never leak token material in logs'), isTrue);
    });

    test('push delivery claims recover stale sends with bounded backoff', () {
      expect(pushRetryMigration.contains("status = 'sending'"), isTrue);
      expect(pushRetryMigration.contains("interval '10 minutes'"), isTrue);
      expect(pushRetryMigration.contains("attempt_count < 5"), isTrue);
      expect(pushRetryMigration.contains("power(2"), isTrue);
      expect(pushFunction.contains('Could not persist failed push delivery'), isTrue);
      expect(pushFunction.contains('Could not persist expired-token delivery failure'), isTrue);
    });

    test('scheduled push retry worker is bounded and service-only', () {
      expect(pushRetryWorkerMigration.contains('CREATE EXTENSION IF NOT EXISTS pg_cron'), isTrue);
      expect(pushRetryWorkerMigration.contains("'muday-push-delivery-retry'"), isTrue);
      expect(pushRetryWorkerMigration.contains("'* * * * *'"), isTrue);
      expect(pushRetryWorkerMigration.contains('LIMIT 100'), isTrue);
      expect(pushRetryWorkerMigration.contains("interval '5 minutes'"), isTrue);
      expect(pushRetryWorkerMigration.contains("interval '7 days'"), isTrue);
      expect(pushRetryWorkerMigration.contains('REVOKE ALL ON FUNCTION public.dispatch_retryable_push_notifications() FROM PUBLIC, anon, authenticated, service_role'), isTrue);
      expect(pushRetryWorkerMigration.contains('x-push-dispatch-secret'), isTrue);
    });

    test('cron retry history is pruned without touching other jobs', () {
      expect(cronHistoryCleanupMigration.contains("'muday-cron-run-history-cleanup'"), isTrue);
      expect(cronHistoryCleanupMigration.contains("'15 3 * * *'"), isTrue);
      expect(cronHistoryCleanupMigration.contains("'muday-push-delivery-retry'"), isTrue);
      expect(cronHistoryCleanupMigration.contains("end_time < now() - interval '7 days'"), isTrue);
    });

    test('push retry timing does not rewrite the delivery creation timestamp', () {
      expect(pushAttemptTimeMigration.contains('last_attempt_at'), isTrue);
      expect(pushAttemptTimeMigration.contains('last_attempt_at = now()'), isTrue);
      expect(pushAttemptTimeMigration.contains('created_at = now()'), isFalse);
      expect(pushAttemptTimeMigration.contains('SET last_attempt_at = created_at'), isTrue);
    });

    test('expired-token cleanup retains the delivery audit row', () {
      expect(pushAuditMigration.contains('ALTER COLUMN device_token_id DROP NOT NULL'), isTrue);
      expect(pushAuditMigration.contains('ON DELETE SET NULL'), isTrue);
      final failureWrite = pushFunction.indexOf('FCM token expired; removed');
      final tokenDelete = pushFunction.indexOf('device_push_tokens?id=eq.');
      expect(failureWrite, greaterThanOrEqualTo(0));
      expect(tokenDelete, greaterThan(failureWrite));
    });

    test('FCM dispatcher accepts Muday release and debug package identifiers', () {
      expect(pushFunction.contains('"com.mudayshop.app"'), isTrue);
      expect(pushFunction.contains('"com.mudayshop.app.debug"'), isTrue);
      expect(pushFunction.contains('configuredFcmProjectId || account.project_id'), isTrue);
    });
  });
}
