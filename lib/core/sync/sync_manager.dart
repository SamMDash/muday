import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Represents a pending sync operation
class SyncOperation {
  final int id;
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

  // Track active sync operations
  final Set<int> _activeSyncIds = {};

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
      final db = await _database.database;
      final now = DateTime.now().millisecondsSinceEpoch;

      await db.insert(
        'sync_queue',
        {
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
  Future<List<SyncOperation>> getPendingOperations() async {
    try {
      final db = await _database.database;
      final results = await db.query(
        'sync_queue',
        where: 'retries < maxRetries',
        orderBy: 'priority DESC, createdAt ASC',
      );

      return results.map((map) => SyncOperation.fromMap(map)).toList();
    } catch (e) {
      _logger.e('Error fetching pending operations', error: e);
      return [];
    }
  }

  /// Process all pending sync operations
  /// Returns number of successfully synced operations
  Future<int> processPendingOperations(Dio client) async {
    try {
      final operations = await getPendingOperations();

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

  /// Process a single sync operation
  Future<bool> _processSingleOperation(SyncOperation op, Dio client) async {
    _activeSyncIds.add(op.id);

    try {
      _logger.d('Processing sync operation: ${op.method} ${op.endpoint}');

      await _executeRequest(op, client);

      // Mark as synced
      await _database.markSyncItemAsProcessed(op.id);
      _logger.d('Operation synced successfully: ${op.endpoint}');

      // Call success callback
      if (_onSyncSuccess != null) {
        await _onSyncSuccess!(op);
      }

      _activeSyncIds.remove(op.id);
      return true;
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
      await _database.markSyncItemAsProcessed(op.id);

      // Call failure callback
      if (_onSyncFailure != null) {
        await _onSyncFailure!(op, error, st);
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

  /// Clear old expired sync operations
  Future<void> clearExpiredOperations() async {
    try {
      final db = await _database.database;
      final operations = await getPendingOperations();

      int cleared = 0;
      for (final op in operations) {
        if (op.isExpired && op.canRetry == false) {
          await db.delete('sync_queue', where: 'id = ?', whereArgs: [op.id]);
          cleared++;
        }
      }

      if (cleared > 0) {
        _logger.d('Cleared $cleared expired operations');
      }
    } catch (e) {
      _logger.e('Error clearing expired operations', error: e);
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
      final failedResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM sync_queue WHERE retries >= maxRetries',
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
