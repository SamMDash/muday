import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Represents a pending sync operation
class SyncOperation {
  final int id;
  final String? userId;
  final String endpoint;
  final String method;
  final Map<String, dynamic>? data;
  final Map<String, String>? headers;
  final String? entityType;
  final String? entityId;
  final int priority;
  final int retries;
  final int maxRetries;
  final DateTime createdAt;
  final DateTime? lastRetryTime;
  final String? error;

  SyncOperation({
    required this.id,
    this.userId,
    required this.endpoint,
    required this.method,
    this.data,
    this.headers,
    this.entityType,
    this.entityId,
    this.priority = 0,
    this.retries = 0,
    this.maxRetries = 3,
    required this.createdAt,
    this.lastRetryTime,
    this.error,
  });

  factory SyncOperation.fromMap(Map<String, dynamic> map) {
    return SyncOperation(
      id: map['id'] as int,
      userId: map['userId'] as String?,
      endpoint: map['endpoint'] as String,
      method: map['method'] as String,
      data: map['data'] != null ? jsonDecode(map['data'] as String) : null,
      headers:
          map['headers'] != null
              ? Map<String, String>.from(jsonDecode(map['headers'] as String))
              : null,
      entityType: map['entityType'] as String?,
      entityId: map['entityId'] as String?,
      priority: map['priority'] as int? ?? 0,
      retries: map['retries'] as int? ?? 0,
      maxRetries: map['maxRetries'] as int? ?? 3,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      lastRetryTime:
          map['lastRetryTime'] != null
              ? DateTime.fromMillisecondsSinceEpoch(map['lastRetryTime'] as int)
              : null,
      error: map['error'] as String?,
    );
  }

  bool get canRetry => retries < maxRetries;

  bool get isReadyForRetry {
    if (lastRetryTime == null || retries == 0) return true;
    final exponent = (retries - 1).clamp(0, 5).toInt();
    final delaySeconds = (10 * (1 << exponent)).clamp(10, 300).toInt();
    return DateTime.now().difference(lastRetryTime!) >=
        Duration(seconds: delaySeconds);
  }

  bool get isExpired =>
      DateTime.now().difference(createdAt).inHours > 24;
}

/// Callback for sync operation success
typedef SyncSuccessCallback = Future<void> Function(SyncOperation op);

/// Callback for sync operation failure
typedef SyncFailureCallback = Future<void> Function(
  SyncOperation op,
  Object error,
  StackTrace stackTrace,
);
typedef SyncOperationHandler = Future<void> Function(SyncOperation operation);

/// Signals that an operation belongs to another account or is temporarily
/// ineligible. It remains queued without consuming a retry attempt.
class SyncOperationDeferred implements Exception {
  final String reason;
  const SyncOperationDeferred(this.reason);

  @override
  String toString() => reason;
}

/// Manages offline sync queue and background synchronization
/// 
/// Features:
/// - Queue write operations when offline
/// - Automatic retry with exponential backoff
/// - Priority-based operation processing
/// - Conflict resolution (server-wins)
/// - Success/failure callbacks for UI updates
/// - Transaction logging
class SyncManager {
  static final SyncManager _instance = SyncManager._internal();
  static SyncManager get instance => _instance;

  final ModuleLogger _logger = AppLogger.getModuleLogger('SyncManager');
  final AppDatabase _database = AppDatabase.instance;

  // Callbacks for UI updates
  SyncSuccessCallback? _onSyncSuccess;
  SyncFailureCallback? _onSyncFailure;

  // Sync configuration
  // Removed unused constants
  // static const Duration _initialRetryDelay = Duration(seconds: 5);
  // static const Duration _maxRetryDelay = Duration(minutes: 5);

  // Domain handlers process operations that cannot be represented as raw HTTP.
  final Map<String, SyncOperationHandler> _operationHandlers = {};
  final Set<int> _activeSyncIds = {};

  void registerOperationHandler(
    String entityType,
    SyncOperationHandler handler,
  ) {
    _operationHandlers[entityType] = handler;
  }

  void unregisterOperationHandler(String entityType) {
    _operationHandlers.remove(entityType);
  }

  SyncManager._internal();

  /// Register callbacks for sync events
  void setCallbacks({
    SyncSuccessCallback? onSuccess,
    SyncFailureCallback? onFailure,
  }) {
    _onSyncSuccess = onSuccess;
    _onSyncFailure = onFailure;
  }

  /// Queue an operation for sync
  Future<void> queueOperation({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    String? entityType,
    String? entityId,
    int priority = 0,
  }) async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null || userId.isEmpty) {
        throw StateError('Offline mutations require an authenticated user.');
      }
      final db = await _database.database;
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.insert(
        'sync_queue',
        {
          'userId': userId,
          'endpoint': endpoint,
          'method': method,
          'data': data != null ? jsonEncode(data) : null,
          'headers': headers != null ? jsonEncode(headers) : null,
          'entityType': entityType,
          'entityId': entityId,
          'priority': priority,
          'retries': 0,
          'maxRetries': 3,
          'createdAt': now,
        },
          conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _logger.d('Queued operation: $method $endpoint (priority: $priority)');
    } catch (e) {
      _logger.e('Error queuing operation', error: e);
      rethrow;
    }
  }

  /// Get all pending sync operations
  Future<List<SyncOperation>> getPendingOperations({
    bool readyOnly = false,
  }) async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null || userId.isEmpty) return [];
      final db = await _database.database;
      final results = await db.query(
        'sync_queue',
        where: 'userId = ? AND retries < maxRetries',
        whereArgs: [userId],
        orderBy: 'priority DESC, createdAt ASC, id ASC',
      );

      final operations =
          results.map((map) => SyncOperation.fromMap(map)).toList();
      return readyOnly
          ? operations.where((operation) => operation.isReadyForRetry).toList()
          : operations;
    } catch (e) {
      _logger.e('Error fetching pending operations', error: e);
      return [];
    }
  }

  /// Process all pending sync operations
  /// Returns number of successfully synced operations
  Future<int> processPendingOperations(Dio client) async {
    try {
      final operations = await getPendingOperations(readyOnly: true);

      if (operations.isEmpty) {
        _logger.d('No pending operations to sync');
        return 0;
      }

      _logger.d('Processing ${operations.length} pending operations');

      int successCount = 0;

      for (final op in operations) {
        if (_activeSyncIds.contains(op.id)) {
          continue; // Skip if already being processed
        }

        final success = await _processSingleOperation(op, client);
        if (success) successCount++;
      }

      _logger.d('Sync completed: $successCount/${operations.length} successful');
      return successCount;
    } catch (e) {
      _logger.e('Error processing pending operations', error: e);
      return 0;
    }
  }

  /// Drain queued operations for one account before reconciling its cart.
  /// Returns false while any matching operation is deferred or still retrying.
  Future<bool> processPendingOperationsForEntity({
    required String entityType,
    required String entityIdPrefix,
  }) async {
    bool belongsToAccount(SyncOperation operation) {
      final id = operation.entityId;
      return id == entityIdPrefix || (id?.startsWith('$entityIdPrefix|') ?? false);
    }

    // This is an explicit login reconciliation, so retry this account's
    // queued writes once even if their scheduled backoff has not elapsed.
    final ready = await getPendingOperations();
    final matching = ready.where(
      (operation) =>
          operation.entityType == entityType && belongsToAccount(operation),
    );
    final client = Dio();
    var allSucceeded = true;
    try {
      for (final operation in matching) {
        if (_activeSyncIds.contains(operation.id)) {
          allSucceeded = false;
          continue;
        }
        final succeeded = await _processSingleOperation(operation, client);
        if (!succeeded) allSucceeded = false;
      }
    } finally {
      client.close(force: true);
    }

    if (!allSucceeded) return false;
    final remaining = await getPendingOperations();
    return !remaining.any(
      (operation) =>
          operation.entityType == entityType && belongsToAccount(operation),
    );
  }

  /// Process a single sync operation
  Future<bool> _processSingleOperation(SyncOperation op, Dio client) async {
    final activeUserId = Supabase.instance.client.auth.currentUser?.id;
    if (activeUserId == null || op.userId != activeUserId) {
      _logger.w('Skipping outbox item not owned by the active account');
      return false;
    }
    _activeSyncIds.add(op.id);

    try {
      _logger.d('Processing sync operation: ${op.method} ${op.endpoint}');

      final handler = op.entityType == null
          ? null
          : _operationHandlers[op.entityType];
      if (handler != null) {
        await handler(op);
      } else if (op.entityType == 'cart' || op.entityType == 'wishlist') {
        throw SyncOperationDeferred(
          '${op.entityType} synchronization handler is not initialized yet.',
        );
      } else {
        await _executeRequest(op, client);
      }

      // Mark as synced
      await _database.markSyncItemAsProcessed(op.id);
      _logger.d('Operation synced successfully: ${op.endpoint}');

      // A UI callback must not turn a successfully committed sync into a retry.
      if (_onSyncSuccess != null) {
        try {
          await _onSyncSuccess!(op);
        } catch (callbackError, callbackStack) {
          _logger.e(
            'Sync success callback failed',
            error: callbackError,
            stackTrace: callbackStack,
          );
        }
      }

      _activeSyncIds.remove(op.id);
      return true;
    } on SyncOperationDeferred catch (deferred) {
      _logger.d('Sync operation deferred: ${deferred.reason}');
      _activeSyncIds.remove(op.id);
      return false;
    } catch (e, st) {
      _activeSyncIds.remove(op.id);
      return await _handleSyncFailure(op, e, st, client);
    }
  }

  /// Execute the HTTP request for a sync operation
  Future<Response> _executeRequest(SyncOperation op, Dio client) async {
    final method = op.method.toUpperCase();

    switch (method) {
      case 'GET':
        return await client.get(op.endpoint);
      case 'POST':
        return await client.post(
          op.endpoint,
          data: op.data,
          options: Options(headers: op.headers),
        );
      case 'PUT':
        return await client.put(
          op.endpoint,
          data: op.data,
          options: Options(headers: op.headers),
        );
      case 'PATCH':
        return await client.patch(
          op.endpoint,
          data: op.data,
          options: Options(headers: op.headers),
        );
      case 'DELETE':
        return await client.delete(op.endpoint);
      default:
        throw UnsupportedError('Unsupported HTTP method: $method');
    }
  }

  /// Handle sync operation failure
  Future<bool> _handleSyncFailure(
    SyncOperation op,
    Object error,
    StackTrace st,
    Dio client,
  ) async {
    _logger.w('Sync operation failed: ${op.endpoint}');

    // Check if we should retry
    if (!op.canRetry) {
      _logger.e('Max retries reached for: ${op.endpoint}');
      await _database.updateSyncItemRetries(
        op.id,
        op.retries,
        error: 'Retry limit reached: ${error.toString()}',
      );

      // Keep the exhausted operation durable for explicit recovery.
      // Call failure callback
      if (_onSyncFailure != null) {
        try {
          await _onSyncFailure!(op, error, st);
        } catch (callbackError, callbackStack) {
          _logger.e(
            'Sync failure callback failed',
            error: callbackError,
            stackTrace: callbackStack,
          );
        }
      }
      return false;
    }

    // Update retry count and schedule retry
    await _database.updateSyncItemRetries(
      op.id,
      op.retries + 1,
      error: error.toString(),
    );

    _logger.d('Will retry operation after exponential backoff');
    return false;
  }

  /// Failed legacy operations are intentionally retained until the
  /// owning account explicitly retries them or logs out.
  Future<void> clearExpiredOperations() async {
    // No automatic deletion: an exhausted mutation may represent user intent
    // and must remain inspectable/recoverable rather than silently disappearing.
  }

  /// Explicitly requeue one failed legacy operation for the active account.
  Future<void> retryFailedOperation(int operationId) async {
    final owner = Supabase.instance.client.auth.currentUser?.id;
    if (owner == null || Supabase.instance.client.auth.currentSession == null) {
      throw StateError('An authenticated session is required to retry sync.');
    }
    final db = await _database.database;
    await db.update(
      'sync_queue',
      {'retries': 0, 'error': null, 'lastRetryTime': null},
      where: 'id = ? AND userId = ? AND retries >= maxRetries',
      whereArgs: [operationId, owner],
    );
    if (Supabase.instance.client.auth.currentUser?.id != owner ||
        Supabase.instance.client.auth.currentSession == null) {
      throw StateError('Account changed while retrying sync operation.');
    }
  }

  /// Get sync statistics
  Future<Map<String, dynamic>> getSyncStats() async {
    try {
      final operations = await getPendingOperations();
      final db = await _database.database;

      // Count by entity type
      final entityTypeCounts = <String, int>{};

      for (final op in operations) {
        if (op.entityType != null) {
          entityTypeCounts[op.entityType!] =
              (entityTypeCounts[op.entityType!] ?? 0) + 1;
        }
      }

      // Count by method
      final methodCounts = <String, int>{};
      for (final op in operations) {
        methodCounts[op.method] = (methodCounts[op.method] ?? 0) + 1;
      }

      // Count failed operations
      final owner = Supabase.instance.client.auth.currentUser?.id;
      if (owner == null || Supabase.instance.client.auth.currentSession == null) {
        return {
          'totalPending': 0,
          'totalFailed': 0,
          'byEntityType': <String, int>{},
          'byMethod': <String, int>{},
          'oldestOperation': null,
        };
      }
      final failedResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM sync_queue '
        'WHERE userId = ? AND retries >= maxRetries',
        [owner],
      );
      final failedCount =
          failedResult.isNotEmpty
              ? (failedResult.first['count'] as int)
              : 0;

      return {
        'totalPending': operations.length,
        'totalFailed': failedCount,
        'byEntityType': entityTypeCounts,
        'byMethod': methodCounts,
        'oldestOperation':
            operations.isEmpty
                ? null
                : operations
                    .reduce(
                      (a, b) =>
                          a.createdAt.isBefore(b.createdAt) ? a : b,
                    )
                    .createdAt
                    .toIso8601String(),
      };
    } catch (e) {
      _logger.e('Error getting sync stats', error: e);
      return {};
    }
  }
}
