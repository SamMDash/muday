import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';

final moderationServiceProvider = Provider<ModerationService>((ref) {
  return ModerationService();
});

class ModerationService {
  static const String _blockedUsersKey = 'user_blocked_ids';
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Submit a content report to Supabase for moderator review
  Future<bool> submitReport(ContentReport report) async {
    try {
      AppLogger.info('Submitting content report for ${report.contentType.name}:${report.targetId}');
      
      await _supabase.from('content_reports').insert(report.toJson());
      return true;
    } catch (e, st) {
      AppLogger.error('Failed to submit content report to database: $e', e, st);
      // Fallback: Store locally so no report is dropped
      try {
        final prefs = await SharedPreferences.getInstance();
        final localReports = prefs.getStringList('local_pending_reports') ?? [];
        localReports.add(jsonEncode(report.toJson()));
        await prefs.setStringList('local_pending_reports', localReports);
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  /// Block a user / seller to filter out their content and messages
  Future<void> blockUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final blocked = prefs.getStringList(_blockedUsersKey) ?? [];
      if (!blocked.contains(userId)) {
        blocked.add(userId);
        await prefs.setStringList(_blockedUsersKey, blocked);
      }

      // Sync block to database if user is logged in
      final currentUser = _supabase.auth.currentUser;
      if (currentUser != null) {
        await _supabase.from('user_blocks').upsert({
          'blocker_id': currentUser.id,
          'blocked_id': userId,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      AppLogger.warning('Failed to sync user block to backend: $e');
    }
  }

  /// Unblock a previously blocked user
  Future<void> unblockUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final blocked = prefs.getStringList(_blockedUsersKey) ?? [];
      blocked.remove(userId);
      await prefs.setStringList(_blockedUsersKey, blocked);

      final currentUser = _supabase.auth.currentUser;
      if (currentUser != null) {
        await _supabase
            .from('user_blocks')
            .delete()
            .match({'blocker_id': currentUser.id, 'blocked_id': userId});
      }
    } catch (e) {
      AppLogger.warning('Failed to unblock user on backend: $e');
    }
  }

  /// Check if a user is blocked
  Future<bool> isUserBlocked(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final blocked = prefs.getStringList(_blockedUsersKey) ?? [];
    return blocked.contains(userId);
  }

  /// Get list of all blocked user IDs
  Future<Set<String>> getBlockedUserIds() async {
    final prefs = await SharedPreferences.getInstance();
    final blocked = prefs.getStringList(_blockedUsersKey) ?? [];
    return blocked.toSet();
  }
}
