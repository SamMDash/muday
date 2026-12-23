import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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

  // These values belong to the new Muday Firebase project and are supplied
  // through --dart-define in CI or the local build environment. Empty values
  // deliberately disable native FCM until the new Firebase apps are registered.
  static String _configValue(String key, String compileTimeValue) {
    try {
      return dotenv.env[key] ?? compileTimeValue;
    } catch (_) {
      return compileTimeValue;
    }
  }

  static String get _projectId => _configValue('FIREBASE_PROJECT_ID', const String.fromEnvironment('FIREBASE_PROJECT_ID'));
  static String get _senderId => _configValue('FIREBASE_MESSAGING_SENDER_ID', const String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'));
  static String get _androidApiKey => _configValue('FIREBASE_ANDROID_API_KEY', const String.fromEnvironment('FIREBASE_ANDROID_API_KEY'));
  static String get _iosApiKey => _configValue('FIREBASE_IOS_API_KEY', const String.fromEnvironment('FIREBASE_IOS_API_KEY'));
  static String get _androidReleaseAppId => _configValue('FIREBASE_ANDROID_RELEASE_APP_ID', const String.fromEnvironment('FIREBASE_ANDROID_RELEASE_APP_ID'));
  static String get _androidDebugAppId => _configValue('FIREBASE_ANDROID_DEBUG_APP_ID', const String.fromEnvironment('FIREBASE_ANDROID_DEBUG_APP_ID'));
  static String get _iosAppId => _configValue('FIREBASE_IOS_APP_ID', const String.fromEnvironment('FIREBASE_IOS_APP_ID'));
  static const _iosBundleId = 'com.mudayshop.app';

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _tapSubscription;
  bool _initialized = false;
  bool _available = false;

  FirebaseOptions? _firebaseOptions() {

    if (Platform.isAndroid) {
      final appId = kDebugMode
          ? _androidDebugAppId
          : _androidReleaseAppId;
      if (appId.isEmpty || _projectId.isEmpty || _senderId.isEmpty || _androidApiKey.isEmpty) return null;
      return FirebaseOptions(
        apiKey: _androidApiKey,
        appId: appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
      );
    }

    if (Platform.isIOS && _iosAppId.isNotEmpty && _projectId.isNotEmpty && _senderId.isNotEmpty && _iosApiKey.isNotEmpty) {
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
        unawaited(_registerTokenSafely(token));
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

  Future<void> _registerTokenSafely(String token) async {
    try {
      await _registerToken(token);
    } catch (_) {
      // Token refresh is best-effort; never leak token material in logs.
      debugPrint('MUDAY FCM token refresh registration failed.');
    }
  }

  Future<void> _registerToken(String token) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null || token.isEmpty) return;

    final package = await PackageInfo.fromPlatform();
    if (client.auth.currentUser?.id != userId) return;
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
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty &&
          client.auth.currentUser?.id == userId) {
        await client.rpc(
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
