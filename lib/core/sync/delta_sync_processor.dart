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
          var previousSequence = cursor;
          for (final row in rows) {
            final sequence = int.tryParse(row['sequence'].toString());
            final id = row['entity_id']?.toString();
            final rawDeletedAt = row['deleted_at'];
            final deletedAt = rawDeletedAt == null
                ? null
                : int.tryParse(rawDeletedAt.toString());
            if (sequence == null ||
                sequence <= previousSequence ||
                id == null ||
                id.isEmpty ||
                row['entity_type'] != entityType ||
                (rawDeletedAt != null && deletedAt == null) ||
                row['payload'] is! Map) {
              throw FormatException('Invalid $entityType change-feed row.');
            }
            previousSequence = sequence;
            final payload = Map<String, dynamic>.from(row['payload'] as Map);
            if (deletedAt == null) {
              if (entityType == 'profile' &&
                  (id != owner || payload['id']?.toString() != owner ||
                      !payload.keys.toSet().difference({
                        'id', 'name', 'display_name', 'role', 'phone_number',
                        'photo_url', 'notification_preferences',
                        'created_at', 'updated_at',
                      }).isEmpty)) {
                throw const FormatException('Profile feed projection is invalid.');
              }
              if (entityType == 'seller_profile') {
                final seller = payload['seller_profile'];
                if (id != owner ||
                    payload['id']?.toString() != owner ||
                    seller is! Map ||
                    !payload.keys.toSet().difference({
                      'id', 'name', 'display_name', 'role', 'photo_url',
                      'created_at', 'seller_profile',
                    }).isEmpty ||
                    !Map<String, dynamic>.from(seller).keys.toSet().difference({
                      'id', 'shop_name', 'business_name', 'logo_url',
                      'business_category', 'business_images', 'specialties',
                      'approval_status', 'is_verified', 'registration_type',
                      'business_description', 'business_type',
                      'business_address', 'website', 'social_media',
                      'established_year', 'rating', 'total_sales',
                      'followers_count', 'updated_at',
                    }).isEmpty) {
                  throw const FormatException('Seller profile feed projection is invalid.');
                }
              }
              if (entityType == 'profile_address' &&
                  (payload['id']?.toString() != id ||
                      payload['user_id']?.toString() != owner ||
                      !payload.keys.toSet().difference({
                        'id', 'user_id', 'full_name', 'phone_number',
                        'address_line1', 'address_line2', 'city', 'state',
                        'postal_code', 'country', 'is_default',
                        'created_at', 'updated_at',
                      }).isEmpty)) {
                throw const FormatException('Address feed projection is invalid.');
              }
            }
            changes.add({
              'sequence': sequence,
              'entity_id': id,
              'payload': payload,
              'deleted_at': deletedAt,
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
