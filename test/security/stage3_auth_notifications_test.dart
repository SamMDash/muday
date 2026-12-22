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

    setUpAll(() {
      authState = File('lib/features/auth/services/auth_state.dart').readAsStringSync();
      authService = File('lib/features/auth/services/auth_service.dart').readAsStringSync();
      router = File('lib/main.dart').readAsStringSync();
      resetScreen = File('lib/features/profile/presentation/screens/reset_password_screen.dart').readAsStringSync();
      authConfig = File('supabase/config.toml').readAsStringSync();
      authApiService = File('lib/features/auth/services/auth_api_service.dart').readAsStringSync();
      nativeProfileEditor = File('lib/features/profile/presentation/screens/my_info_screen.dart').readAsStringSync();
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
      expect(authService.contains('emailChangeNonce: emailChangeNonce'), isTrue);
      expect(nativeProfileEditor.contains('requestReauthentication()'), isTrue);
      expect(nativeProfileEditor.contains('emailChangeNonce: emailChangeNonce'), isTrue);
      expect(authService.contains("updates['email'] = email"), isFalse);
      expect(authService.contains('await FcmPushService.instance.unregisterCurrentDevice();'), isTrue);
    });

    test('profile email synchronization is left to the auth-user database trigger', () {
      expect(authService.contains('final emailUpdated = await updateEmail(email)'), isTrue);
      expect(authService.contains('if (updates.isNotEmpty)'), isTrue);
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

    setUpAll(() {
      notificationService = File('lib/features/notifications/presentation/providers/notification_provider.dart').readAsStringSync();
      androidManifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      pushFunction = File('supabase/functions/send-push-notification/index.ts').readAsStringSync();
      iosEntitlements = File('ios/Runner/Runner.entitlements').readAsStringSync();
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

    test('FCM dispatcher accepts Muday release and debug package identifiers', () {
      expect(pushFunction.contains('"com.mudayshop.app"'), isTrue);
      expect(pushFunction.contains('"com.mudayshop.app.debug"'), isTrue);
      expect(pushFunction.contains('configuredFcmProjectId || account.project_id'), isTrue);
    });
  });
}
