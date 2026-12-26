import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:zemen/core/database/app_database.dart';

class LocalEntity {
  const LocalEntity({
    required this.ownerUserId,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.updatedAt,
    required this.syncState,
    this.serverVersion,
    this.deletedAt,
  });

  final String ownerUserId;
  final String entityType;
  final String entityId;
  final Map<String, dynamic> payload;
  final int updatedAt;
  final String syncState;
  final int? serverVersion;
  final int? deletedAt;

  factory LocalEntity.fromMap(Map<String, Object?> row) => LocalEntity(
        ownerUserId: row['owner_user_id']! as String,
        entityType: row['entity_type']! as String,
        entityId: row['entity_id']! as String,
        payload: Map<String, dynamic>.from(
          jsonDecode(row['payload']! as String) as Map,
        ),
        updatedAt: row['updated_at']! as int,
        syncState: row['sync_state']! as String,
        serverVersion: row['server_version'] as int?,
        deletedAt: row['deleted_at'] as int?,
      );
}

/// SQLite read/write boundary for private, account-scoped application data.
/// A local record is never treated as proof of authentication.
class LocalEntityStore {
  LocalEntityStore({
    AppDatabase? database,
    SupabaseClient? supabase,
  })  : _database = database ?? AppDatabase.instance,
        _supabase = supabase ?? Supabase.instance.client;

  final AppDatabase _database;
  final SupabaseClient _supabase;
  final Uuid _uuid = Uuid();
  static final StreamController<String> _changes =
      StreamController<String>.broadcast();

  String get _activeUserId {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId.isEmpty ||
        _supabase.auth.currentSession == null) {
      throw StateError('A valid authenticated session is required.');
    }
    return userId;
  }

  Future<List<LocalEntity>> getAll(
    String entityType, {
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return const [];
    final db = await _database.database;
    if (_activeUserId != owner) return const [];
    final rows = await db.query(
      'local_entities',
      where: 'owner_user_id = ? AND entity_type = ? AND deleted_at IS NULL',
      whereArgs: [owner, entityType],
      orderBy: 'updated_at DESC',
    );
    if (_activeUserId != owner) return const [];
    return rows.map(LocalEntity.fromMap).toList(growable: false);
  }

  /// Reads cached entities whose type is namespaced by a stable prefix.
  /// Chat message pages use conversation-specific entity types, so read-receipt
  /// reconciliation must include those pages as well as the canonical delta feed.
  Future<List<LocalEntity>> getAllByEntityTypePrefix(
    String prefix, {
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return const [];
    final db = await _database.database;
    if (_activeUserId != owner) return const [];
    final rows = await db.query(
      'local_entities',
      where: 'owner_user_id = ? AND substr(entity_type, 1, ?) = ? AND deleted_at IS NULL',
      whereArgs: [owner, prefix.length, prefix],
      orderBy: 'updated_at DESC',
    );
    if (_activeUserId != owner) return const [];
    return rows.map(LocalEntity.fromMap).toList(growable: false);
  }

  Future<LocalEntity?> getById(
    String entityType,
    String entityId, {
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return null;
    final db = await _database.database;
    final rows = await db.query(
      'local_entities',
      where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ? '
          'AND deleted_at IS NULL',
      whereArgs: [owner, entityType, entityId],
      limit: 1,
    );
    if (_activeUserId != owner || rows.isEmpty) return null;
    return LocalEntity.fromMap(rows.first);
  }

  Stream<List<LocalEntity>> watch(String entityType) {
    late final StreamController<List<LocalEntity>> controller;
    StreamSubscription<String>? subscription;
    StreamSubscription<AuthState>? authSubscription;
    var activeOwner = '';
    Future<void> emitSnapshot() async {
      try {
        final owner = _activeUserId;
        activeOwner = owner;
        controller.add(await getAll(entityType));
      } catch (_) {
        activeOwner = '';
        controller.add(const []);
      }
    }

    controller = StreamController<List<LocalEntity>>(
      onListen: () async {
        try {
          activeOwner = _activeUserId;
        } catch (_) {
          activeOwner = '';
        }
        subscription = _changes.stream.listen((key) {
          if (key == '$activeOwner:$entityType' ||
              key == '$activeOwner:*') {
            unawaited(emitSnapshot());
          }
        });
        // Auth changes invalidate the previous account's visible snapshot
        // before loading any data belonging to the newly active account.
        authSubscription = _supabase.auth.onAuthStateChange.listen((_) {
          activeOwner = '';
          controller.add(const []);
          unawaited(emitSnapshot());
        });
        await emitSnapshot();
      },
      onCancel: () async {
        await subscription?.cancel();
        await authSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  /// Optimistic entity write + durable outbox insertion in one transaction.
  /// A caller may pass a stable mutationId to make its own retry idempotent.
  Future<String> save({
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required String mutationType,
    String? mutationId,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Local write owner does not match the active account.');
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final idempotencyKey = mutationId ?? _uuid.v4();
    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed before local write committed.');
      }
      await txn.insert(
        'local_entities',
        {
          'owner_user_id': owner,
          'entity_type': entityType,
          'entity_id': entityId,
          'payload': jsonEncode(payload),
          'updated_at': now,
          'sync_state': 'pending',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'sync_outbox',
        {
          'mutation_id': idempotencyKey,
          'owner_user_id': owner,
          'entity_type': entityType,
          'entity_id': entityId,
          'mutation_type': mutationType,
          'payload': jsonEncode(payload),
          'created_at': now,
          'status': 'pending',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });
    if (_activeUserId == owner) _changes.add('$owner:$entityType');
    return idempotencyKey;
  }

  /// Offline deletion is represented by a tombstone until server acknowledgement.
  Future<String> delete({
    required String entityType,
    required String entityId,
    String? mutationId,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Local delete owner does not match the active account.');
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final idempotencyKey = mutationId ?? _uuid.v4();
    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed before local delete committed.');
      }
      final rows = await txn.query(
        'local_entities',
        columns: ['payload'],
        where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [owner, entityType, entityId],
        limit: 1,
      );
      final payload = rows.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(
              jsonDecode(rows.first['payload']! as String) as Map,
            );
      await txn.update(
        'local_entities',
        {
          'deleted_at': now,
          'updated_at': now,
          'sync_state': 'pending',
        },
        where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [owner, entityType, entityId],
      );
      await txn.insert(
        'sync_outbox',
        {
          'mutation_id': idempotencyKey,
          'owner_user_id': owner,
          'entity_type': entityType,
          'entity_id': entityId,
          'mutation_type': 'delete',
          'payload': jsonEncode(payload),
          'created_at': now,
          'status': 'pending',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });
    if (_activeUserId == owner) _changes.add('$owner:$entityType');
    return idempotencyKey;
  }

  /// Upserts a page of entities without deleting records from other pages.
  Future<void> upsertRecords({
    required String entityType,
    required Map<String, Map<String, dynamic>> records,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Account changed before entity page write.');
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed before entity page commit.');
      }
      for (final entry in records.entries) {
        final existing = await txn.query(
          'local_entities',
          columns: ['sync_state', 'deleted_at', 'payload'],
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [owner, entityType, entry.key],
          limit: 1,
        );
        final queued = await txn.query(
          'sync_outbox',
          columns: ['mutation_id'],
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ? '
              "AND status IN ('pending', 'failed')",
          whereArgs: [owner, entityType, entry.key],
          limit: 1,
        );
        // Server pages may refresh clean entities, but cannot overwrite a
        // locally pending write or resurrect a pending tombstone.
        if (queued.isNotEmpty ||
            (existing.isNotEmpty &&
                (existing.first['sync_state'] == 'pending' ||
                    existing.first['deleted_at'] != null))) {
          continue;
        }
        await txn.insert(
          'local_entities',
          {
            'owner_user_id': owner,
            'entity_type': entityType,
            'entity_id': entry.key,
            'payload': jsonEncode(entry.value),
            'updated_at': now,
            'sync_state': 'synced',
            'deleted_at': null,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    if (_activeUserId == owner) _changes.add('$owner:$entityType');
  }

  /// Replaces one account-owned collection snapshot in a single SQLite
  /// transaction. This adapter is used while legacy domain-specific remote
  /// mutation handlers remain responsible for pushing changes.
  Future<void> replaceSnapshot({
    required String entityType,
    required Map<String, Map<String, dynamic>> records,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Account changed before snapshot write.');
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed before snapshot commit.');
      }
      final existing = await txn.query(
        'local_entities',
        columns: ['entity_id', 'sync_state', 'deleted_at'],
        where: 'owner_user_id = ? AND entity_type = ?',
        whereArgs: [owner, entityType],
      );
      final queued = await txn.query(
        'sync_outbox',
        columns: ['entity_id', 'mutation_type', 'payload'],
        where: 'owner_user_id = ? AND entity_type = ? '
            "AND status IN ('pending', 'failed')",
        whereArgs: [owner, entityType],
      );
      // A remote snapshot must never overwrite or erase a local intent that
      // has not been acknowledged, including terminally failed user retries.
      // Default-address RPCs change multiple rows atomically, so preserve the
      // complete local collection until that collection-level intent commits.
      final protectsAddressDefaults = entityType == 'profile_address' &&
          queued.any((row) {
            if (row['mutation_type'] == 'address_set_default') return true;
            if (row['mutation_type'] != 'address_update') return false;
            try {
              final payload =
                  jsonDecode(row['payload']! as String) as Map<String, dynamic>;
              return payload['is_default'] == true;
            } catch (_) {
              return false;
            }
          });
      final protectedIds = <String>{
        if (protectsAddressDefaults)
          for (final row in existing) row['entity_id']! as String,
        if (!protectsAddressDefaults)
          for (final row in queued) row['entity_id']! as String,
        if (!protectsAddressDefaults)
          for (final row in existing)
            if (row['sync_state'] == 'pending' || row['deleted_at'] != null)
              row['entity_id']! as String,
      };
      final keepIds = {...records.keys, ...protectedIds};
      for (final row in existing) {
        final id = row['entity_id']! as String;
        if (!keepIds.contains(id)) {
          await txn.delete(
            'local_entities',
            where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
            whereArgs: [owner, entityType, id],
          );
        }
      }
      for (final entry in records.entries) {
        if (protectsAddressDefaults || protectedIds.contains(entry.key)) continue;
        await txn.insert(
          'local_entities',
          {
            'owner_user_id': owner,
            'entity_type': entityType,
            'entity_id': entry.key,
            'payload': jsonEncode(entry.value),
            'updated_at': now,
            'sync_state': 'synced',
            'deleted_at': null,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    if (_activeUserId == owner) _changes.add('$owner:$entityType');
  }

  /// Replaces a local collection and enqueues its remote snapshot mutation
  /// atomically. A process crash cannot leave the optimistic snapshot committed
  /// without its corresponding durable outbox row.
  Future<String> replaceSnapshotAndEnqueueMutation({
    required String entityType,
    required Map<String, Map<String, dynamic>> records,
    required String mutationEntityType,
    required String mutationEntityId,
    required Map<String, dynamic> mutationPayload,
    required String mutationType,
    String? mutationId,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Account changed before snapshot mutation.');
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final idempotencyKey = mutationId ?? _uuid.v4();

    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed before snapshot mutation commit.');
      }
      final existing = await txn.query(
        'local_entities',
        columns: ['entity_id'],
        where: 'owner_user_id = ? AND entity_type = ?',
        whereArgs: [owner, entityType],
      );
      final keepIds = records.keys.toSet();
      for (final row in existing) {
        final id = row['entity_id']! as String;
        if (!keepIds.contains(id)) {
          await txn.delete(
            'local_entities',
            where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
            whereArgs: [owner, entityType, id],
          );
        }
      }
      for (final entry in records.entries) {
        await txn.insert(
          'local_entities',
          {
            'owner_user_id': owner,
            'entity_type': entityType,
            'entity_id': entry.key,
            'payload': jsonEncode(entry.value),
            'updated_at': now,
            'sync_state': 'synced',
            'deleted_at': null,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert(
        'local_entities',
        {
          'owner_user_id': owner,
          'entity_type': mutationEntityType,
          'entity_id': mutationEntityId,
          'payload': jsonEncode(mutationPayload),
          'updated_at': now,
          'sync_state': 'pending',
          'deleted_at': null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      // A complete snapshot supersedes older unsent snapshots for the
      // same entity. Coalescing prevents unbounded queue growth while keeping
      // the newest desired state durable in this same transaction.
      await txn.delete(
        'sync_outbox',
        where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ? '
            'AND mutation_type = ? AND status IN (?, ?)',
        whereArgs: [
          owner,
          mutationEntityType,
          mutationEntityId,
          mutationType,
          'pending',
          'failed',
        ],
      );
      await txn.insert(
        'sync_outbox',
        {
          'mutation_id': idempotencyKey,
          'owner_user_id': owner,
          'entity_type': mutationEntityType,
          'entity_id': mutationEntityId,
          'mutation_type': mutationType,
          'payload': jsonEncode(mutationPayload),
          'created_at': now,
          'status': 'pending',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });

    if (_activeUserId == owner) {
      _changes.add('$owner:$entityType');
      _changes.add('$owner:$mutationEntityType');
    }
    return idempotencyKey;
  }

  Future<int> getCursor(String entityType) async {
    final owner = _activeUserId;
    final db = await _database.database;
    final rows = await db.query(
      'sync_cursors',
      columns: ['last_sequence'],
      where: 'owner_user_id = ? AND entity_type = ?',
      whereArgs: [owner, entityType],
      limit: 1,
    );
    if (_activeUserId != owner || rows.isEmpty) return 0;
    return rows.first['last_sequence']! as int;
  }

  /// Apply a bounded server delta page and advance its sequence cursor atomically.
  /// Snapshot feed events are expanded into the feature's existing local rows,
  /// while the cursor remains scoped to the feed entity type.
  Future<void> applyServerPage({
    required String entityType,
    required List<Map<String, dynamic>> changes,
    required int nextSequence,
  }) async {
    final owner = _activeUserId;
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final snapshotTarget = switch (entityType) {
      'cart_snapshot' => 'cart_item',
      'wishlist_snapshot' => 'wishlist_item',
      _ => null,
    };
    final pendingMarker = switch (entityType) {
      'cart_snapshot' => 'cart_sync',
      'wishlist_snapshot' => 'wishlist_sync',
      _ => null,
    };

    await db.transaction((txn) async {
      if (_activeUserId != owner) {
        throw StateError('Account changed during delta synchronization.');
      }
      final cursorRows = await txn.query(
        'sync_cursors',
        columns: ['last_sequence'],
        where: 'owner_user_id = ? AND entity_type = ?',
        whereArgs: [owner, entityType],
        limit: 1,
      );
      final currentCursor = cursorRows.isEmpty
          ? 0
          : cursorRows.first['last_sequence']! as int;
      if (nextSequence < currentCursor) {
        throw StateError('Delta cursor cannot move backwards.');
      }

      if (entityType == 'profile_address') {
        final queuedAddressMutations = await txn.query(
          'sync_outbox',
          columns: ['mutation_type', 'payload'],
          where: 'owner_user_id = ? AND entity_type = ? '
              "AND status IN ('pending', 'failed')",
          whereArgs: [owner, 'profile_address'],
        );
        final protectsDefaultInvariant = queuedAddressMutations.any((row) {
          if (row['mutation_type'] == 'address_set_default') return true;
          if (row['mutation_type'] != 'address_update') return false;
          try {
            final payload =
                jsonDecode(row['payload']! as String) as Map<String, dynamic>;
            return payload['is_default'] == true;
          } catch (_) {
            return true;
          }
        });
        if (protectsDefaultInvariant) {
          throw StateError(
            'Pending local default-address mutation blocks the address delta page.',
          );
        }
      }

      for (final change in changes) {
        final entityId = change['entity_id'] as String;
        final sequence = change['sequence'] as int;
        if (sequence > nextSequence) {
          throw FormatException('Delta page exceeds its cursor boundary.');
        }
        if (sequence <= currentCursor) continue;

        if (snapshotTarget != null && pendingMarker != null) {
          final pendingRows = await txn.query(
            'local_entities',
            columns: ['sync_state'],
            where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
            whereArgs: [owner, pendingMarker, owner],
            limit: 1,
          );
          if (pendingRows.isNotEmpty &&
              pendingRows.first['sync_state'] == 'pending') {
            throw StateError(
              'Pending local snapshot blocks delta for $entityType.',
            );
          }

          final payload = Map<String, dynamic>.from(
            (change['payload'] as Map?)?.cast<String, dynamic>() ??
                const <String, dynamic>{},
          );
          final rawItems = change['deleted_at'] == null
              ? payload['items']
              : const <dynamic>[];
          if (rawItems is! List) {
            throw FormatException('Invalid $entityType snapshot payload.');
          }

          await txn.delete(
            'local_entities',
            where: 'owner_user_id = ? AND entity_type = ?',
            whereArgs: [owner, snapshotTarget],
          );
          for (final rawItem in rawItems) {
            if (rawItem is! Map) {
              throw FormatException('Invalid item in $entityType snapshot.');
            }
            final item = Map<String, dynamic>.from(rawItem);
            final productId = (item['product_id'] ??
                    item['productId'] ??
                    item['product'] ??
                    item['id'])
                ?.toString();
            if (productId == null || productId.isEmpty) {
              throw FormatException('Snapshot item is missing its product ID.');
            }
            await txn.insert(
              'local_entities',
              {
                'owner_user_id': owner,
                'entity_type': snapshotTarget,
                'entity_id': productId,
                'payload': jsonEncode(item),
                'server_version': sequence,
                'updated_at': now,
                'sync_state': 'synced',
                'deleted_at': null,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
          // Keep a durable snapshot version even when the collection is empty.
          await txn.insert(
            'local_entities',
            {
              'owner_user_id': owner,
              'entity_type': entityType,
              'entity_id': entityId,
              'payload': jsonEncode(payload),
              'server_version': sequence,
              'updated_at': now,
              'sync_state': 'synced',
              'deleted_at': change['deleted_at'] as int?,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          continue;
        }

        final localRows = await txn.query(
          'local_entities',
          columns: ['sync_state', 'deleted_at', 'payload'],
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [owner, entityType, entityId],
          limit: 1,
        );
        if (localRows.isNotEmpty &&
            (localRows.first['sync_state'] == 'pending' ||
                localRows.first['sync_state'] == 'failed')) {
          // A local optimistic write or terminally failed write is unresolved.
          // Keep the complete feed page and its cursor uncommitted so the
          // server cannot silently overwrite the user's pending intent.
          throw StateError(
            'Unresolved local mutation blocks delta for $entityType/$entityId.',
          );
        }
        final payload = Map<String, dynamic>.from(
          (change['payload'] as Map?)?.cast<String, dynamic>() ??
              const <String, dynamic>{},
        );
        var resolvedPayload = payload;
        if (entityType == 'seller_profile' && change['deleted_at'] == null) {
          // SellerService stores the public seller projection together with
          // its approved product snapshot. A profile delta must refresh the
          // seller projection without erasing products cached independently.
          Map<String, dynamic> existingPayload = const {};
          if (localRows.isNotEmpty) {
            try {
              existingPayload = Map<String, dynamic>.from(
                jsonDecode(localRows.first['payload']! as String) as Map,
              );
            } catch (_) {
              existingPayload = const {};
            }
          }
          resolvedPayload = {
            'seller': payload,
            'products': existingPayload['products'] is List
                ? existingPayload['products']
                : const <dynamic>[],
          };
        }
        await txn.insert(
          'local_entities',
          {
            'owner_user_id': owner,
            'entity_type': entityType,
            'entity_id': entityId,
            'payload': jsonEncode(resolvedPayload),
            'server_version': sequence,
            'updated_at': now,
            'sync_state': 'synced',
            'deleted_at': change['deleted_at'] as int?,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (_activeUserId != owner) {
        throw StateError('Account changed before delta cursor commit.');
      }
      await txn.insert(
        'sync_cursors',
        {
          'owner_user_id': owner,
          'entity_type': entityType,
          'last_sequence': nextSequence,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    if (_activeUserId == owner) {
      _changes.add('$owner:$entityType');
      if (snapshotTarget != null) _changes.add('$owner:$snapshotTarget');
    }
  }

  Future<List<Map<String, Object?>>> getPendingMutations({
    int limit = 100,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return const [];
    final db = await _database.database;
    final rows = await db.query(
      'sync_outbox',
      where: "owner_user_id = ? AND status = 'pending' "
          'AND (retry_after IS NULL OR retry_after <= ?)',
      whereArgs: [owner, DateTime.now().millisecondsSinceEpoch],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    if (_activeUserId != owner) return const [];
    return rows;
  }

  Future<void> acknowledgeMutation(
    String mutationId, {
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return;
    final db = await _database.database;
    String? entityType;
    String? entityId;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'sync_outbox',
        columns: ['entity_type', 'entity_id'],
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
        limit: 1,
      );
      if (rows.isEmpty) return;
      entityType = rows.first['entity_type']! as String;
      entityId = rows.first['entity_id']! as String;
      await txn.delete(
        'sync_outbox',
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
      );
      final remaining = await txn.query(
        'sync_outbox',
        columns: ['mutation_id'],
        where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [owner, entityType, entityId],
        limit: 1,
      );
      if (remaining.isEmpty) {
        await txn.delete(
          'local_entities',
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ? '
              'AND deleted_at IS NOT NULL',
          whereArgs: [owner, entityType, entityId],
        );
        await txn.update(
          'local_entities',
          {'sync_state': 'synced'},
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ? '
              'AND deleted_at IS NULL',
          whereArgs: [owner, entityType, entityId],
        );
      }
    });
    if (_activeUserId == owner && entityType != null) {
      _changes.add('$owner:$entityType');
    }
  }

  Future<void> recordMutationFailure({
    required String mutationId,
    required int attempts,
    required String error,
    required Duration delay,
    bool terminal = false,
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) return;
    final db = await _database.database;
    String? entityType;
    String? entityId;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'sync_outbox',
        columns: ['entity_type', 'entity_id'],
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
        limit: 1,
      );
      if (rows.isEmpty) return;
      entityType = rows.first['entity_type']! as String;
      entityId = rows.first['entity_id']! as String;
      await txn.update(
        'sync_outbox',
        {
          'attempts': attempts,
          'retry_after': DateTime.now().add(delay).millisecondsSinceEpoch,
          'last_error': error,
          'status': terminal ? 'failed' : 'pending',
        },
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
      );
      if (terminal) {
        await txn.update(
          'local_entities',
          {'sync_state': 'failed'},
          where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [owner, entityType, entityId],
        );
      }
    });
    if (_activeUserId == owner && entityType != null) {
      _changes.add('$owner:$entityType');
    }
  }

  /// Requeues a terminal mutation after an explicit user retry.
  Future<void> retryMutation(
    String mutationId, {
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && owner != expectedUserId) {
      throw StateError('Cannot retry a mutation for another account.');
    }
    final db = await _database.database;
    String? entityType;
    String? entityId;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'sync_outbox',
        columns: ['entity_type', 'entity_id'],
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
        limit: 1,
      );
      if (rows.isEmpty) return;
      entityType = rows.first['entity_type']! as String;
      entityId = rows.first['entity_id']! as String;
      await txn.update(
        'sync_outbox',
        {
          'status': 'pending',
          'attempts': 0,
          'retry_after': null,
          'last_error': null,
        },
        where: 'mutation_id = ? AND owner_user_id = ?',
        whereArgs: [mutationId, owner],
      );
      await txn.update(
        'local_entities',
        {'sync_state': 'pending'},
        where: 'owner_user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [owner, entityType, entityId],
      );
    });
    if (_activeUserId == owner && entityType != null) {
      _changes.add('$owner:$entityType');
    }
  }

  /// Returns account-scoped operational counts without exposing mutation
  /// payloads or user content to diagnostics/UI.
  Future<Map<String, dynamic>> getMutationHealth({
    String? expectedUserId,
  }) async {
    final owner = _activeUserId;
    if (expectedUserId != null && expectedUserId != owner) {
      return const {
        'pending': 0,
        'failed': 0,
        'total': 0,
        'oldestPendingAt': null,
      };
    }
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT status, COUNT(*) AS count, MIN(created_at) AS oldest_created_at
      FROM sync_outbox
      WHERE owner_user_id = ?
      GROUP BY status
      ''',
      [owner],
    );
    if (_activeUserId != owner) {
      return const {
        'pending': 0,
        'failed': 0,
        'total': 0,
        'oldestPendingAt': null,
      };
    }
    var pending = 0;
    var failed = 0;
    int? oldestPending;
    for (final row in rows) {
      final count = row['count'] as int? ?? 0;
      if (row['status'] == 'pending') {
        pending = count;
        oldestPending = row['oldest_created_at'] as int?;
      } else if (row['status'] == 'failed') {
        failed = count;
      }
    }
    return {
      'pending': pending,
      'failed': failed,
      'total': pending + failed,
      'oldestPendingAt': oldestPending == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(oldestPending).toUtc().toIso8601String(),
    };
  }

  Future<void> clearAccount(String userId) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('local_entities',
          where: 'owner_user_id = ?', whereArgs: [userId]);
      await txn.delete('sync_cursors',
          where: 'owner_user_id = ?', whereArgs: [userId]);
      await txn.delete('sync_outbox',
          where: 'owner_user_id = ?', whereArgs: [userId]);
    });
    _changes.add('$userId:*');
  }

  /// The notification bus is shared across repository instances and lives
  /// for the application lifetime; disposing one repository must not close it.
  Future<void> dispose() async {}
}
