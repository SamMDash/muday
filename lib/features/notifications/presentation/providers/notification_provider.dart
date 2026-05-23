import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

class NotificationService {
  final SupabaseClient _client;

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
      query = query.eq('is_read', false);
    }

    final from = (page - 1) * limit;
    final to = from + limit - 1;

    final response = await query
        .order('created_at', ascending: false)
        .range(from, to);

    final List<dynamic> data = response;
    final list = data.map((e) => NotificationItemModel.fromJson(e)).toList();

    return NotificationPageResult(
      notifications: list,
      unreadCount: list.where((n) => !n.isRead).length,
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
        .eq('is_read', false)
        .count(CountOption.exact);
    
    return response.count;
  }

  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
        .eq('id', notificationId);
  }

  Future<void> markAllAsRead() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
        .eq('user_id', user.id)
        .eq('is_read', false);
  }

  Future<void> deleteNotification(String notificationId) async {
    await _client.from('notifications').delete().eq('id', notificationId);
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

  Future<void> initialize() async {
    final authState = _ref.read(authServiceProvider);
    if (!authState.isAuthenticated) return;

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
    await fetchNotifications();
  }

  Future<void> fetchUnreadCount() async {
    try {
      final count = await _service.getUnreadCount();
      state = state.copyWith(unreadCount: count);
    } catch (_) {}
  }

  Future<void> fetchPreferences() async {
    try {
      final preferences = await _service.getPreferences();
      state = state.copyWith(preferences: preferences);
    } catch (_) {}
  }

  Future<void> markAsRead(String id) async {
    try {
      await _service.markAsRead(id);
      final updatedList = state.notifications.map((n) {
        if (n.id == id) {
          return n.copyWith(isRead: true, readAt: DateTime.now());
        }
        return n;
      }).toList();
      state = state.copyWith(
        notifications: updatedList,
        unreadCount: (state.unreadCount - 1).clamp(0, 999999),
      );
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await _service.markAllAsRead();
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
    try {
      await _service.deleteNotification(id);
      final updatedList = state.notifications.where((n) => n.id != id).toList();
      state = state.copyWith(notifications: updatedList);
      await fetchUnreadCount();
    } catch (_) {}
  }

  Future<void> syncPushTokenForAuthenticatedUser() async {
    // Placeholder for push token sync logic
    // In a real app, we would get the FCM token and save it to Supabase
    try {
      final user = _ref.read(authServiceProvider).user;
      if (user == null) return;
      
      // We could store this in public.users.push_token
      // For now just log it or do a no-op to satisfy the shell_screen requirement
    } catch (_) {}
  }

  Future<void> unregisterCurrentDeviceToken() async {
    // Placeholder for unregistering push token
    try {
      // Logic to remove token from server on logout
    } catch (_) {}
  }

  Future<void> toggleUnreadOnly(bool unreadOnly) async {
    state = state.copyWith(unreadOnly: unreadOnly, page: 1, hasNextPage: false);
    await fetchNotifications();
  }

  Future<bool> updatePreferences(NotificationPreferencesModel preferences) async {
    state = state.copyWith(isUpdatingPreferences: true);
    try {
      final updated = await _service.updatePreferences(preferences);
      state = state.copyWith(
        preferences: updated,
        isUpdatingPreferences: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isUpdatingPreferences: false,
        error: 'Failed to update preferences',
      );
      return false;
    }
  }
}
