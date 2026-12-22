import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';
import 'package:zemen/features/products/utils/product_notification_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/notifications/data/services/fcm_push_service.dart';

class NotificationService {
  final SupabaseClient _client;
  RealtimeChannel? _realtimeChannel;
  final Set<String> _processedNotificationIds = {};
  String? _activeUserId;

  void _rememberProcessed(String id) {
    _processedNotificationIds.add(id);
    // Bound memory use in long-lived sessions while retaining recent dedupe.
    if (_processedNotificationIds.length > 1000) {
      _processedNotificationIds.remove(_processedNotificationIds.first);
    }
  }

  NotificationService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  Future<NotificationPageResult> getNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 30,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    var query = _client.from('notifications').select().eq('user_id', user.id);

    if (unreadOnly) {
      query = query.or('is_read.eq.false,is_read.is.null');
    }

    final from = (page - 1) * limit;
    final to = from + limit - 1;

    final response = await query
        .order('created_at', ascending: false)
        .range(from, to);

    final List<dynamic> data = response;
    final list = data.map((e) => NotificationItemModel.fromJson(e)).toList();
    final unreadResponse = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', user.id)
        .or('is_read.eq.false,is_read.is.null')
        .count(CountOption.exact);

    // Track processed IDs to avoid duplicate local notifications
    for (var item in list) {
      _rememberProcessed(item.id);
    }

    return NotificationPageResult(
      notifications: list,
      unreadCount: unreadResponse.count,
      hasNext: list.length == limit,
      page: page,
    );
  }

  Future<int> getUnreadCount() async {
    final user = _client.auth.currentUser;
    if (user == null) return 0;

    final response = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', user.id)
        .or('is_read.eq.false,is_read.is.null')
        .count(CountOption.exact);
    
    return response.count;
  }

  Future<bool> markAsRead(String notificationId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');
    final updated = await _client
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', notificationId)
        .eq('user_id', user.id)
        .or('is_read.eq.false,is_read.is.null')
        .select('id');
    return updated.isNotEmpty;
  }

  Future<void> markAllAsRead() async {
    if (!mounted) return;
    if (!mounted) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
        .eq('user_id', user.id)
        .or('is_read.eq.false,is_read.is.null');
  }

  Future<void> deleteNotification(String notificationId) async {
    if (!mounted) return;
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');
    await _client.from('notifications').delete()
        .eq('id', notificationId)
        .eq('user_id', user.id);
    _processedNotificationIds.remove(notificationId);
  }

  /// Subscribe to realtime notifications
  void subscribeToNotifications({
    required String userId,
    required Function(NotificationItemModel) onNewNotification,
  }) {
    // Keep dedupe state isolated between signed-in accounts.
    if (_activeUserId != userId) {
      _processedNotificationIds.clear();
      _activeUserId = userId;
    }
    unsubscribeFromNotifications();

    _realtimeChannel = _client
        .channel('public:notifications')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              if (_client.auth.currentUser?.id != userId) return;
              final newNotification = NotificationItemModel.fromJson(payload.newRecord);
              
              // Only show local notification if we haven't processed this one before
              if (!_processedNotificationIds.contains(newNotification.id)) {
                _rememberProcessed(newNotification.id);
                onNewNotification(newNotification);
              }
            } catch (e) {
              AppLogger.error('Error processing realtime notification: $e');
            }
          },
        )
        .subscribe();
  }

  void unsubscribeFromNotifications() {
    _realtimeChannel?.unsubscribe();
    _realtimeChannel = null;
  }

  Future<NotificationPreferencesModel> getPreferences() async {
    final user = _client.auth.currentUser;
    if (user == null) return NotificationPreferencesModel.defaults;

    final response = await _client
        .from('profiles')
        .select('notification_preferences')
        .eq('id', user.id)
        .maybeSingle();

    if (response != null && response['notification_preferences'] != null) {
      return NotificationPreferencesModel.fromJson(response['notification_preferences']);
    }
    return NotificationPreferencesModel.defaults;
  }

  Future<NotificationPreferencesModel> updatePreferences(
    NotificationPreferencesModel preferences,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _client
        .from('profiles')
        .update({'notification_preferences': preferences.toJson()})
        .eq('id', user.id);
    
    return preferences;
  }
}

class NotificationPageResult {
  final List<NotificationItemModel> notifications;
  final int unreadCount;
  final bool hasNext;
  final int page;

  NotificationPageResult({
    required this.notifications,
    required this.unreadCount,
    required this.hasNext,
    required this.page,
  });
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
      final service = ref.watch(notificationServiceProvider);
      return NotificationNotifier(service, ref);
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
  NotificationNotifier(this._service, this._ref) : super(const NotificationState());

  final NotificationService _service;
  final Ref _ref;
  String? _currentUserId;
  final Set<String> _realtimeNotificationIds = {};

  bool _isCurrentUser(String userId) {
    if (!mounted) return false;
    return _ref.read(authServiceProvider).user?.id == userId;
  }

  Future<void> initialize() async {
    if (!mounted) return;
    final authState = _ref.read(authServiceProvider);
    final userId = authState.user?.id;
    if (!authState.isAuthenticated || userId == null) {
      _service.unsubscribeFromNotifications();
      _currentUserId = null;
      _realtimeNotificationIds.clear();
      state = const NotificationState();
      return;
    }

    // Unsubscribe from previous user's notifications
    if (_currentUserId != userId) {
      _service.unsubscribeFromNotifications();
      _currentUserId = userId;
      _realtimeNotificationIds.clear();
      state = const NotificationState();
    }

    final activeUserId = _currentUserId!;

    // Subscribe before loading the initial snapshot so inserts cannot fall
    // into the gap between the query and Realtime subscription.
    if (_ref.read(authServiceProvider).user?.id != activeUserId) return;
    _service.subscribeToNotifications(
      userId: activeUserId,
      onNewNotification: _handleNewNotification,
    );

    await Future.wait([
      fetchNotifications(),
      fetchUnreadCount(),
      fetchPreferences(),
    ]);
  }

  void _handleNewNotification(NotificationItemModel notification) {
    if (!mounted || _currentUserId == null ||
        _ref.read(authServiceProvider).user?.id != _currentUserId ||
        Supabase.instance.client.auth.currentUser?.id != _currentUserId) {
      return;
    }
    // Realtime can overlap with an initial fetch or a refresh response.
    if (state.notifications.any((item) => item.id == notification.id)) return;

    _realtimeNotificationIds.add(notification.id);
    final updatedList = [notification, ...state.notifications];
    final newUnreadCount = state.unreadCount + (notification.isRead ? 0 : 1);

    state = state.copyWith(
      notifications: updatedList,
      unreadCount: newUnreadCount,
    );

    // Show local notification if allowed
    if (state.preferences.allowPushNotifications && !state.preferences.pauseAll) {
      _showLocalNotification(notification);
    }
  }

  Future<void> _showLocalNotification(NotificationItemModel item) async {
    try {
      await ProductNotificationHelper.showNotification(
        id: item.id.hashCode,
        title: item.title,
        body: item.body,
        payload: item.id,
      );
    } catch (e) {
      AppLogger.error('Error showing local notification: $e');
    }
  }

  Future<void> fetchNotifications() async {
    if (!mounted) return;
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return;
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
      if (!_isCurrentUser(userId)) return;
      final fetchedIds = result.notifications.map((item) => item.id).toSet();
      final newestFetchedAt = result.notifications.isEmpty
          ? null
          : result.notifications.first.createdAt;
      // Preserve Realtime inserts that arrived after the server snapshot was
      // read. Older entries remain governed by the paginated server result.
      final realtimeOnly = state.notifications.where((item) =>
          _realtimeNotificationIds.contains(item.id) &&
          !fetchedIds.contains(item.id) &&
          (newestFetchedAt == null ||
              !item.createdAt.isBefore(newestFetchedAt)));
      final merged = <String, NotificationItemModel>{
        for (final item in result.notifications) item.id: item,
        for (final item in realtimeOnly) item.id: item,
      }.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _realtimeNotificationIds.removeAll(fetchedIds);
      state = state.copyWith(
        notifications: merged,
        unreadCount: result.unreadCount,
        hasNextPage: result.hasNext,
        page: result.page,
        isLoading: false,
      );
      if (realtimeOnly.isNotEmpty) {
        // The separate count query may have raced the insert as well.
        await fetchUnreadCount();
      }
    } catch (e) {
      if (!_isCurrentUser(userId)) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> fetchNextPage() async {
    if (!mounted) return;
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return;

    state = state.copyWith(isLoadingMore: true, error: null);
    try {
      final nextPage = state.page + 1;
      final result = await _service.getNotifications(
        unreadOnly: state.unreadOnly,
        page: nextPage,
      );
      if (!_isCurrentUser(userId)) return;

      final merged = <String, NotificationItemModel>{
        for (final item in state.notifications) item.id: item,
        for (final item in result.notifications) item.id: item,
      }.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(
        notifications: merged,
        unreadCount: result.unreadCount,
        hasNextPage: result.hasNext,
        page: result.page,
        isLoadingMore: false,
      );
    } catch (e) {
      if (!_isCurrentUser(userId)) return;
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> refreshNotifications() async {
    await fetchNotifications();
  }

  Future<void> fetchUnreadCount() async {
    if (!mounted) return;
    try {
      final userId = _ref.read(authServiceProvider).user?.id;
      if (userId == null) return;
      final count = await _service.getUnreadCount();
      if (!_isCurrentUser(userId)) return;
      state = state.copyWith(unreadCount: count);
    } catch (_) {}
  }

  Future<void> fetchPreferences() async {
    if (!mounted) return;
    try {
      final userId = _ref.read(authServiceProvider).user?.id;
      if (userId == null) return;
      final preferences = await _service.getPreferences();
      if (!_isCurrentUser(userId)) return;
      state = state.copyWith(preferences: preferences);
    } catch (_) {}
  }

  Future<void> markAsRead(String id) async {
    if (!mounted) return;
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return;
    try {
      final wasMarkedUnread = await _service.markAsRead(id);
      if (!_isCurrentUser(userId)) return;
      final updatedList = state.notifications.map((n) {
        if (n.id == id) {
          return n.copyWith(isRead: true, readAt: DateTime.now());
        }
        return n;
      }).toList();
      state = state.copyWith(
        notifications: updatedList,
        unreadCount: wasMarkedUnread
            ? (state.unreadCount - 1).clamp(0, 999999)
            : state.unreadCount,
      );
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return;
    try {
      await _service.markAllAsRead();
      if (!_isCurrentUser(userId)) return;
      final updatedList = state.notifications.map((n) {
        return n.copyWith(isRead: true, readAt: DateTime.now());
      }).toList();
      state = state.copyWith(
        notifications: updatedList,
        unreadCount: 0,
      );
    } catch (_) {}
  }

  Future<void> deleteNotification(String id) async {
    if (!mounted) return;
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return;
    try {
      await _service.deleteNotification(id);
      if (!_isCurrentUser(userId)) return;
      final updatedList = state.notifications.where((n) => n.id != id).toList();
      state = state.copyWith(notifications: updatedList);
      await fetchUnreadCount();
    } catch (_) {}
  }

  Future<void> syncPushTokenForAuthenticatedUser() async {
    if (!mounted) return;
    try {
      final user = _ref.read(authServiceProvider).user;
      if (user == null || Supabase.instance.client.auth.currentUser?.id != user.id) return;
      await ProductNotificationHelper.init();
      if (!_isCurrentUser(user.id)) return;
      final preferences = await _service.getPreferences();
      if (!_isCurrentUser(user.id) ||
          Supabase.instance.client.auth.currentUser?.id != user.id) return;
      if (!preferences.allowPushNotifications || preferences.pauseAll) return;
      await FcmPushService.instance.registerCurrentDevice();
    } catch (e) {
      AppLogger.error('Push token registration failed: $e');
    }
  }

  Future<void> unregisterCurrentDeviceToken() async {
    if (!mounted) return;
    try {
      await FcmPushService.instance.unregisterCurrentDevice();
      if (!mounted) return;
      _service.unsubscribeFromNotifications();
      _currentUserId = null;
      state = const NotificationState();
    } catch (_) {}
  }

  @override
  void dispose() {
    _service.unsubscribeFromNotifications();
    super.dispose();
  }

  Future<void> toggleUnreadOnly(bool unreadOnly) async {
    if (!mounted) return;
    state = state.copyWith(unreadOnly: unreadOnly, page: 1, hasNextPage: false);
    await fetchNotifications();
  }

  Future<bool> updatePreferences(NotificationPreferencesModel preferences) async {
    if (!mounted) return false;
    final userId = _ref.read(authServiceProvider).user?.id;
    if (userId == null) return false;
    state = state.copyWith(isUpdatingPreferences: true);
    try {
      final updated = await _service.updatePreferences(preferences);
      if (!_isCurrentUser(userId)) return false;
      if (!updated.allowPushNotifications || updated.pauseAll) {
        await FcmPushService.instance.unregisterCurrentDevice();
      } else {
        await FcmPushService.instance.registerCurrentDevice();
      }
      if (!_isCurrentUser(userId)) return false;
      state = state.copyWith(
        preferences: updated,
        isUpdatingPreferences: false,
      );
      return true;
    } catch (e) {
      if (!_isCurrentUser(userId)) return false;
      state = state.copyWith(
        isUpdatingPreferences: false,
        error: 'Failed to update preferences',
      );
      return false;
    }
  }
}
