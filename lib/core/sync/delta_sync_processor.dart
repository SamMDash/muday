import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Pulls durable, RLS-protected server changes into the account's SQLite store.
/// Realtime is not required for correctness: each run resumes from its durable
/// per-entity cursor and applies each page together with its cursor transaction.
class DeltaSyncProcessor {
  DeltaSyncProcessor._();

  static final DeltaSyncProcessor instance = DeltaSyncProcessor._();
  static final LocalEntityStore _store = LocalEntityStore();
  static final ModuleLogger _logger =
      AppLogger.getModuleLogger('DeltaSyncProcessor');

  static const int _pageSize = 100;
  static const int _maxPagesPerEntity = 5;
  bool _isPulling = false;

  Future<int> pullPendingChanges() async {
    final client = Supabase.instance.client;
    final owner = client.auth.currentUser?.id;
    if (owner == null || client.auth.currentSession == null || _isPulling) {
      return 0;
    }

    _isPulling = true;
    var applied = 0;
    try {
      for (final entityType in const [
        'cart_snapshot',
        'wishlist_snapshot',
        'chat_message',
        'chat_conversation',
        'chat_unread_count',
        'order',
        'profile',
        'seller_profile',
        'profile_address',
      ]) {
        for (var page = 0; page < _maxPagesPerEntity; page++) {
          if (client.auth.currentUser?.id != owner ||
              client.auth.currentSession == null) {
            return applied;
          }

          final cursor = await _store.getCursor(entityType);
          if (client.auth.currentUser?.id != owner) return applied;

          final response = await client
              .from('user_sync_changes')
              .select('sequence,entity_type,entity_id,payload,deleted_at')
              .eq('user_id', owner)
              .eq('entity_type', entityType)
              .gt('sequence', cursor)
              .order('sequence', ascending: true)
              .limit(_pageSize);

          if (client.auth.currentUser?.id != owner) return applied;
          final rows = List<Map<String, dynamic>>.from(
            (response as List).map(
              (row) => Map<String, dynamic>.from(row as Map),
            ),
          );
          if (rows.isEmpty) break;

          final changes = <Map<String, dynamic>>[];
          for (final row in rows) {
            final sequence = int.tryParse(row['sequence'].toString());
            final id = row['entity_id']?.toString();
            if (sequence == null || id == null || id.isEmpty ||
                row['entity_type'] != entityType) {
              throw FormatException('Invalid $entityType change-feed row.');
            }
            changes.add({
              'sequence': sequence,
              'entity_id': id,
              'payload': row['payload'] is Map
                  ? Map<String, dynamic>.from(row['payload'] as Map)
                  : <String, dynamic>{},
              'deleted_at': row['deleted_at'] == null
                  ? null
                  : int.tryParse(row['deleted_at'].toString()),
            });
          }

          final nextSequence = changes.last['sequence'] as int;
          await _store.applyServerPage(
            entityType: entityType,
            changes: changes,
            nextSequence: nextSequence,
          );
          applied += changes.length;

          // A short page means the feed is caught up for this entity type.
          if (rows.length < _pageSize) break;
        }
      }
    } catch (error, stackTrace) {
      _logger.e(
        'Delta synchronization paused; the committed cursor is safe to retry.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _isPulling = false;
    }
    return applied;
  }
}
