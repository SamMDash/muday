import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/notifications/data/models/notification_item_model.dart';
import 'package:zemen/features/notifications/data/models/notification_preferences_model.dart';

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

class NotificationService {
  static String get _notificationsEndpoint =>
      ApiConfig.getUrl('/notifications');
  final Logger _logger = Logger();

  Future<Map<String, String>> _authHeaders() async {
    final token = await TokenStorage.getToken();
    if (token == null) {
      throw ApiException('Not authenticated');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<NotificationPageResult> getNotifications({
    bool unreadOnly = false,
    int page = 1,
    int limit = 30,
  }) async {
    try {
      final headers = await _authHeaders();
      final query = <String, String>{
        'page': '$page',
        'limit': '$limit',
        if (unreadOnly) 'isRead': 'false',
      };

      final uri = Uri.parse(
        _notificationsEndpoint,
      ).replace(queryParameters: query);
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list =
            (data['notifications'] as List<dynamic>? ?? [])
                .map(
                  (e) => NotificationItemModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList();

        final pagination = Map<String, dynamic>.from(data['pagination'] ?? {});

        return NotificationPageResult(
          notifications: list,
          unreadCount: data['unreadCount'] ?? 0,
          hasNext: pagination['hasNext'] == true,
          page: pagination['page'] ?? page,
        );
      }

      _handleErrorResponse(response);
      throw ApiException('Failed to fetch notifications');
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching notifications: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final headers = await _authHeaders();
      final response = await http.get(
        Uri.parse('$_notificationsEndpoint/unread-count'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['unreadCount'] ?? 0;
      }

      _handleErrorResponse(response);
      throw ApiException('Failed to fetch unread count');
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching unread count: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      final headers = await _authHeaders();
      final response = await http.put(
        Uri.parse('$_notificationsEndpoint/$notificationId/read'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        _handleErrorResponse(response);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error marking notification as read: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final headers = await _authHeaders();
      final response = await http.put(
        Uri.parse('$_notificationsEndpoint/read-all'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        _handleErrorResponse(response);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error marking all notifications as read: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      final headers = await _authHeaders();
      final response = await http.delete(
        Uri.parse('$_notificationsEndpoint/$notificationId'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        _handleErrorResponse(response);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error deleting notification: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<NotificationPreferencesModel> getPreferences() async {
    try {
      final headers = await _authHeaders();
      final response = await http.get(
        Uri.parse('$_notificationsEndpoint/preferences'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return NotificationPreferencesModel.fromJson(
          Map<String, dynamic>.from(data['notificationPreferences'] ?? {}),
        );
      }

      _handleErrorResponse(response);
      throw ApiException('Failed to fetch notification preferences');
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error fetching notification preferences: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<NotificationPreferencesModel> updatePreferences(
    NotificationPreferencesModel preferences,
  ) async {
    try {
      final headers = await _authHeaders();
      final response = await http.put(
        Uri.parse('$_notificationsEndpoint/preferences'),
        headers: headers,
        body: jsonEncode(preferences.toJson()),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return NotificationPreferencesModel.fromJson(
          Map<String, dynamic>.from(data['notificationPreferences'] ?? {}),
        );
      }

      _handleErrorResponse(response);
      throw ApiException('Failed to update notification preferences');
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error updating notification preferences: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    try {
      final headers = await _authHeaders();
      final response = await http.post(
        Uri.parse('$_notificationsEndpoint/device-token'),
        headers: headers,
        body: jsonEncode({'token': token, 'platform': platform}),
      );

      if (response.statusCode != 200) {
        _handleErrorResponse(response);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error registering device token: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  Future<void> removeDeviceToken(String token) async {
    try {
      final headers = await _authHeaders();
      final response = await http.delete(
        Uri.parse('$_notificationsEndpoint/device-token'),
        headers: headers,
        body: jsonEncode({'token': token}),
      );

      if (response.statusCode != 200) {
        _handleErrorResponse(response);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      _logger.e('Error removing device token: $e');
      throw ApiException('Network error: ${e.toString()}');
    }
  }

  void _handleErrorResponse(http.Response response) {
    try {
      final errorData = jsonDecode(response.body);
      final message = errorData['message'] ?? 'Unknown error occurred';
      throw ApiException(message);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Request failed with status ${response.statusCode}');
    }
  }
}
