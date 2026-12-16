import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';

final moderationServiceProvider = Provider<ModerationService>((ref) {
  return ModerationService();
});

class ModerationService {
  static const String _blockedUsersKeyPrefix = 'user_blocked_ids_';
  final SupabaseClient _supabase = Supabase.instance.client;

  String _blockedUsersKey(String userId) => '$_blockedUsersKeyPrefix$userId';

  /// Submit a report to the moderation queue. Repeated reports for the same
  /// target and content type are treated as an idempotent success.
  Future<bool> submitReport(ContentReport report) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return false;

    try {
      final payload = report.toJson();
      payload['reporter_id'] = user.id;
      payload['details'] = report.details?.trim().isEmpty == true
          ? null
          : report.details?.trim();
      await _supabase.from('content_reports').insert(payload);
      return true;
    } on PostgrestException catch (e, st) {
      // The database unique index prevents one account from repeatedly
      // submitting the same target/type. Do not show a misleading failure.
      if (e.code == '23505') {
        AppLogger.warning('Duplicate content report ignored: ${e.message}');
        return true;
      }
      AppLogger.error('Failed to submit content report to database: $e', e, st);
      return false;
    } catch (e, st) {
      AppLogger.error('Failed to submit content report to database: $e', e, st);
      return false;
    }
  }

  /// Persist a block server-side before confirming it locally.
  Future<void> blockUser(String userId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw StateError('Sign in to block a user.');
    if (user.id == userId) throw ArgumentError('You cannot block your own account.');

    await _supabase.from('user_blocks').upsert({
      'blocker_id': user.id,
      'blocked_id': userId,
    }, onConflict: 'blocker_id,blocked_id', ignoreDuplicates: true);

    final prefs = await SharedPreferences.getInstance();
    final key = _blockedUsersKey(user.id);
    final blocked = prefs.getStringList(key) ?? [];
    if (!blocked.contains(userId)) {
      blocked.add(userId);
      await prefs.setStringList(key, blocked);
    }
  }

  /// Remove a block on the authenticated account only.
  Future<void> unblockUser(String userId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw StateError('Sign in to manage blocked users.');

    await _supabase
        .from('user_blocks')
        .delete()
        .match({'blocker_id': user.id, 'blocked_id': userId});

    final prefs = await SharedPreferences.getInstance();
    final key = _blockedUsersKey(user.id);
    final blocked = prefs.getStringList(key) ?? [];
    blocked.remove(userId);
    await prefs.setStringList(key, blocked);
  }

  /// Fetch the server's authoritative block list and cache it per account.
  Future<Set<String>> getBlockedUserIds() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return <String>{};

    final prefs = await SharedPreferences.getInstance();
    final key = _blockedUsersKey(user.id);
    try {
      final rows = await _supabase
          .from('user_blocks')
          .select('blocked_id')
          .eq('blocker_id', user.id);
      final blocked = rows
          .map((row) => row['blocked_id'].toString())
          .toSet();
      await prefs.setStringList(key, blocked.toList());
      return blocked;
    } catch (e) {
      AppLogger.warning('Using this account\'s cached block list: $e');
      return (prefs.getStringList(key) ?? []).toSet();
    }
  }

  Future<bool> isUserBlocked(String userId) async {
    final blocked = await getBlockedUserIds();
    return blocked.contains(userId);
  }
}
