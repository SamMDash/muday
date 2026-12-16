import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Firebase Cloud Messaging is the native transport only. Supabase remains
/// authoritative for authentication, preferences, notification history,
/// device ownership and delivery records.
class FcmPushService {
  FcmPushService._();

  static final FcmPushService instance = FcmPushService._();
  static final ValueNotifier<String?> openedNotificationId = ValueNotifier(null);

  String? consumePendingNotificationId() {
    final id = openedNotificationId.value;
    openedNotificationId.value = null;
    return id;
  }

  static const _projectId = 'zemen-ecommerce';
  static const _senderId = '653942563454';
  // Platform-specific Firebase client configuration recovered from the existing project.
  static const _androidApiKey = 'AIzaSyDJ5Xpeu697tFXGLIqTLkUUrB8C_cSZgvE';
  static const _iosApiKey = 'AIzaSyDaFi4Dp2Alv0E2c2595oMroCrEkfRXme0';
  static const _androidReleaseAppId = '1:653942563454:android:d880733e579739cd4dae2f';
  static const _androidDebugAppId = '1:653942563454:android:f3eed7ac1f54fc314dae2f';
  static const _iosAppId = '1:653942563454:ios:eb1bbdedc2c1458b4dae2f';
  static const _iosBundleId = 'com.hibir.zemen';

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _tapSubscription;
  bool _initialized = false;
  bool _available = false;

  FirebaseOptions? _firebaseOptions() {

    if (Platform.isAndroid) {
      final appId = kDebugMode
          ? _androidDebugAppId
          : _androidReleaseAppId;
      if (appId.isEmpty) return null;
      return FirebaseOptions(
        apiKey: _androidApiKey,
        appId: appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
      );
    }

    if (Platform.isIOS && _iosAppId.isNotEmpty) {
      return FirebaseOptions(
        apiKey: _iosApiKey,
        appId: _iosAppId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        iosBundleId: _iosBundleId,
      );
    }
    return null;
  }

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;

    final options = _firebaseOptions();
    if (options == null) {
      debugPrint(
        'MUDAY FCM awaits Firebase app registration/configuration; '
        'Supabase in-app notifications remain active.',
      );
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      FirebaseMessaging.onBackgroundMessage(
        mudayFirebaseMessagingBackgroundHandler,
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.setAutoInitEnabled(true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      _tokenSubscription ??= messaging.onTokenRefresh.listen((token) {
        unawaited(_registerToken(token));
      });
      _tapSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final id = message.data['notification_id']?.toString();
        if (id != null && id.isNotEmpty) openedNotificationId.value = id;
      });
      final initialMessage = await messaging.getInitialMessage();
      final initialId = initialMessage?.data['notification_id']?.toString();
      if (initialId != null && initialId.isNotEmpty) {
        openedNotificationId.value = initialId;
      }

      _available = true;
      _initialized = true;
    } catch (error) {
      debugPrint('MUDAY FCM initialization failed; continuing without push: $error');
      _available = false;
    }
  }

  Future<void> registerCurrentDevice() async {
    if (kIsWeb) return;
    await initialize();
    if (!_available) return;

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    if (Platform.isIOS) {
      // APNs registration may complete slightly after the permission prompt.
      final apnsToken = await messaging.getAPNSToken();
      if (apnsToken == null) {
        debugPrint('MUDAY FCM: APNs token is not available yet.');
        return;
      }
    }

    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return;
    await _registerToken(token);
  }

  Future<void> _registerToken(String token) async {
    final client = Supabase.instance.client;
    if (client.auth.currentUser == null || token.isEmpty) return;

    final package = await PackageInfo.fromPlatform();
    final platform = Platform.isIOS ? 'ios' : 'android';
    await client.rpc('register_device_push_token', params: {
      'p_token': token,
      'p_platform': platform,
      'p_app_identifier': package.packageName,
    });
  }

  /// Must be called while the Supabase session is still active.
  Future<void> unregisterCurrentDevice() async {
    if (kIsWeb || !_available || Supabase.instance.client.auth.currentUser == null) {
      return;
    }
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await Supabase.instance.client.rpc(
          'unregister_device_push_token',
          params: {'p_token': token},
        );
      }
    } catch (error) {
      debugPrint('MUDAY FCM token cleanup failed: $error');
    }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _tapSubscription?.cancel();
    _tokenSubscription = null;
    _tapSubscription = null;
  }
}

@pragma('vm:entry-point')
Future<void> mudayFirebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  if (Firebase.apps.isNotEmpty) return;
  final options = FcmPushService.instance._firebaseOptions();
  if (options != null) {
    await Firebase.initializeApp(options: options);
  }
}
