import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';
import 'package:zemen/features/notifications/services/notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
      final service = ref.watch(notificationServiceProvider);
      return NotificationNotifier(service);
    });

class NotificationState {
  final List<NotificationItemModel> notifications;
  final NotificationPreferencesModel preferences;
  final int unreadCount;
  final bool isLoading;
  final bool isUpdatingPreferences;
  final bool isLoadingMore;
  final bool hasNextPage;
  final int page;
  final bool unreadOnly;
  final String? error;

  const NotificationState({
    this.notifications = const [],
    this.preferences = NotificationPreferencesModel.defaults,
    this.unreadCount = 0,
    this.isLoading = false,
    this.isUpdatingPreferences = false,
    this.isLoadingMore = false,
    this.hasNextPage = false,
    this.page = 1,
    this.unreadOnly = false,
    this.error,
  });

  NotificationState copyWith({
    List<NotificationItemModel>? notifications,
    NotificationPreferencesModel? preferences,
    int? unreadCount,
    bool? isLoading,
    bool? isUpdatingPreferences,
    bool? isLoadingMore,
    bool? hasNextPage,
    int? page,
    bool? unreadOnly,
    String? error,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      preferences: preferences ?? this.preferences,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      isUpdatingPreferences:
          isUpdatingPreferences ?? this.isUpdatingPreferences,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      page: page ?? this.page,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      error: error,
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier(this._service) : super(const NotificationState());

  final NotificationService _service;
  String? _currentDeviceToken;

  Future<void> initialize() async {
    await Future.wait([
      fetchNotifications(),
      fetchUnreadCount(),
      fetchPreferences(),
    ]);
  }

  Future<void> fetchNotifications() async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      page: 1,
      error: null,
    );
    try {
      final result = await _service.getNotifications(
        unreadOnly: state.unreadOnly,
        page: 1,
      );
      state = state.copyWith(
        notifications: result.notifications,
        unreadCount: result.unreadCount,
        hasNextPage: result.hasNext,
        page: result.page,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> fetchNextPage() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;

    state = state.copyWith(isLoadingMore: true, error: null);
    try {
      final nextPage = state.page + 1;
      final result = await _service.getNotifications(
        unreadOnly: state.unreadOnly,
        page: nextPage,
      );

      state = state.copyWith(
        notifications: [...state.notifications, ...result.notifications],
        unreadCount: result.unreadCount,
        hasNextPage: result.hasNext,
        page: result.page,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> refreshNotifications() async {
    try {
      final result = await _service.getNotifications(
        unreadOnly: state.unreadOnly,
        page: 1,
      );
      state = state.copyWith(
        notifications: result.notifications,
        unreadCount: result.unreadCount,
        hasNextPage: result.hasNext,
        page: result.page,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> fetchUnreadCount() async {
    try {
      final count = await _service.getUnreadCount();
      state = state.copyWith(unreadCount: count);
    } catch (_) {
      // Keep current count if this call fails.
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final target = state.notifications.firstWhere(
      (n) => n.id == notificationId,
      orElse:
          () => NotificationItemModel(
            id: '',
            title: '',
            body: '',
            type: 'system',
            channel: 'in_app',
            priority: 'normal',
            data: const {},
            isRead: true,
            readAt: null,
            createdAt: DateTime.now(),
          ),
    );

    if (target.id.isEmpty || target.isRead) return;

    await _service.markAsRead(notificationId);

    final updated =
        state.notifications
            .map(
              (n) =>
                  n.id == notificationId
                      ? n.copyWith(isRead: true, readAt: DateTime.now())
                      : n,
            )
            .toList();

    state = state.copyWith(
      notifications: updated,
      unreadCount: state.unreadCount > 0 ? state.unreadCount - 1 : 0,
    );
  }

  Future<void> markAllAsRead() async {
    await _service.markAllAsRead();

    final now = DateTime.now();
    final updated =
        state.notifications
            .map((n) => n.copyWith(isRead: true, readAt: now))
            .toList();

    state = state.copyWith(notifications: updated, unreadCount: 0);
  }

  Future<void> deleteNotification(String notificationId) async {
    final target = state.notifications.firstWhere(
      (n) => n.id == notificationId,
      orElse:
          () => NotificationItemModel(
            id: '',
            title: '',
            body: '',
            type: 'system',
            channel: 'in_app',
            priority: 'normal',
            data: const {},
            isRead: true,
            readAt: null,
            createdAt: DateTime.now(),
          ),
    );

    await _service.deleteNotification(notificationId);

    final updated =
        state.notifications.where((n) => n.id != notificationId).toList();
    final unreadDelta = (!target.isRead && target.id.isNotEmpty) ? 1 : 0;

    state = state.copyWith(
      notifications: updated,
      unreadCount: (state.unreadCount - unreadDelta).clamp(0, 1 << 31),
    );
  }

  Future<void> toggleUnreadOnly(bool unreadOnly) async {
    state = state.copyWith(unreadOnly: unreadOnly, page: 1, hasNextPage: false);
    await fetchNotifications();
  }

  Future<void> fetchPreferences() async {
    try {
      final preferences = await _service.getPreferences();
      state = state.copyWith(preferences: preferences);
    } catch (_) {
      // Keep default preferences if fetch fails.
    }
  }

  Future<bool> updatePreferences(
    NotificationPreferencesModel preferences,
  ) async {
    state = state.copyWith(isUpdatingPreferences: true, error: null);
    try {
      final updatedPreferences = await _service.updatePreferences(preferences);
      state = state.copyWith(
        preferences: updatedPreferences,
        isUpdatingPreferences: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isUpdatingPreferences: false, error: e.toString());
      return false;
    }
  }

  Future<void> syncPushTokenForAuthenticatedUser() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();

      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;

      _currentDeviceToken = token;
      await _service.registerDeviceToken(
        token: token,
        platform: _platformName(),
      );

      messaging.onTokenRefresh.listen((nextToken) async {
        _currentDeviceToken = nextToken;
        await _service.registerDeviceToken(
          token: nextToken,
          platform: _platformName(),
        );
      });
    } catch (_) {
      // Intentionally silent to avoid blocking app flow when push setup fails.
    }
  }

  Future<void> unregisterCurrentDeviceToken() async {
    final token = _currentDeviceToken;
    if (token == null || token.isEmpty) return;

    try {
      await _service.removeDeviceToken(token);
      _currentDeviceToken = null;
    } catch (_) {
      // Keep silent on sign-out cleanup failures.
    }
  }

  String _platformName() {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }
}
