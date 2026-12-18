import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Cache expiration configuration
class CacheConfig {
  final Duration productTtl;
  final Duration profileTtl;
  final Duration searchTtl;
  final Duration ordersTtl;
  final Duration cartTtl;

  const CacheConfig({
    this.productTtl = const Duration(hours: 24),
    this.profileTtl = const Duration(hours: 1),
    this.searchTtl = const Duration(minutes: 30),
    this.ordersTtl = const Duration(hours: 2),
    this.cartTtl = const Duration(minutes: 5),
  });
}

/// Cached item metadata
class CacheEntry<T> {
  final String key;
  final T data;
  final DateTime expiresAt;
  final String dataType;

  CacheEntry({
    required this.key,
    required this.data,
    required this.expiresAt,
    required this.dataType,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  int get remainingSeconds =>
      expiresAt.difference(DateTime.now()).inSeconds;
}

/// Local persistence manager with multi-layer caching
/// 
/// Features:
/// - SQLite local database storage
/// - TTL-based cache invalidation
/// - Automatic cleanup of expired entries
/// - Transaction support for data consistency
/// - Cache statistics (hit rate, etc.)
class LocalPersistenceManager {
  static final LocalPersistenceManager _instance =
      LocalPersistenceManager._internal();
  static LocalPersistenceManager get instance => _instance;

  final ModuleLogger _logger =
      AppLogger.getModuleLogger('LocalPersistenceManager');
  final AppDatabase _database = AppDatabase.instance;

  int _cacheHits = 0;
  int _cacheMisses = 0;

  LocalPersistenceManager._internal();

  /// Initialize persistence manager
  void initialize({CacheConfig config = const CacheConfig()}) {
    // Kept for future per-entity default TTL routing.
    _logger.d('LocalPersistenceManager initialized');
  }

  /// Save data with cache metadata
  Future<void> saveWithCache<T>({
    required String key,
    required T data,
    required String dataType,
    required Duration ttl,
    String Function(T value)? toJsonString,
  }) async {
    try {
      final db = await _database.database;
      final now = DateTime.now();
      final expiresAt = now.add(ttl);

      await db.insert(
        'cache_metadata',
        {
          'key': key,
          'dataType': dataType,
          'expiresAt': expiresAt.millisecondsSinceEpoch,
          'createdAt': now.millisecondsSinceEpoch,
          'metadata': jsonEncode({
            'size': data.toString().length,
            'ttl': ttl.inSeconds,
            if (toJsonString != null) 'payload': toJsonString(data),
          }),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _logger.d('Saved $key to cache (expires in ${ttl.inMinutes}m)');
    } catch (e) {
      _logger.e('Error saving cache entry', error: e);
      rethrow;
    }
  }

  /// Get cached data if not expired
  Future<CacheEntry<T>?> getFromCache<T>({
    required String key,
    required T Function(String) fromJson,
    required String dataType,
  }) async {
    try {
      final db = await _database.database;

      final results = await db.query(
        'cache_metadata',
        where: 'key = ? AND dataType = ?',
        whereArgs: [key, dataType],
        limit: 1,
      );

      if (results.isEmpty) {
        _cacheMisses++;
        return null;
      }

      final entry = results.first;
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        entry['expiresAt'] as int,
      );

      // Check if expired
      if (DateTime.now().isAfter(expiresAt)) {
        _cacheMisses++;
        // Delete expired entry asynchronously
        await db.delete(
          'cache_metadata',
          where: 'key = ?',
          whereArgs: [key],
        );
        return null;
      }

      _cacheHits++;
      _logger.d('Cache hit for $key');

      return CacheEntry(
        key: key,
        data: fromJson(
          ((jsonDecode(entry['metadata'] as String)
                      as Map<String, dynamic>)['payload'] ??
                  '')
              .toString(),
        ),
        expiresAt: expiresAt,
        dataType: dataType,
      );
    } catch (e) {
      _logger.e('Error retrieving from cache', error: e);
      _cacheMisses++;
      return null;
    }
  }

  /// Invalidate specific cache entry
  Future<void> invalidateCache({required String key}) async {
    try {
      final db = await _database.database;
      await db.delete('cache_metadata', where: 'key = ?', whereArgs: [key]);
      _logger.d('Invalidated cache: $key');
    } catch (e) {
      _logger.e('Error invalidating cache', error: e);
    }
  }

  /// Invalidate all cache of a specific type
  Future<void> invalidateCacheByType({required String dataType}) async {
    try {
      final db = await _database.database;
      final count = await db.delete(
        'cache_metadata',
        where: 'dataType = ?',
        whereArgs: [dataType],
      );
      _logger.d('Invalidated $count cache entries of type $dataType');
    } catch (e) {
      _logger.e('Error invalidating cache by type', error: e);
    }
  }

  /// Clear all cache
  Future<void> clearAllCache() async {
    try {
      final db = await _database.database;
      await db.delete('cache_metadata');
      _logger.d('Cleared all cache entries');
    } catch (e) {
      _logger.e('Error clearing cache', error: e);
    }
  }

  /// Clean up expired entries
  Future<int> cleanupExpiredCache() async {
    try {
      final db = await _database.database;
      final now = DateTime.now().millisecondsSinceEpoch;
      final count = await db.delete(
        'cache_metadata',
        where: 'expiresAt <= ?',
        whereArgs: [now],
      );
      if (count > 0) {
        _logger.d('Cleaned up $count expired cache entries');
      }
      return count;
    } catch (e) {
      _logger.e('Error cleaning up expired cache', error: e);
      return 0;
    }
  }

  /// Get cache hit rate
  double getCacheHitRate() {
    final total = _cacheHits + _cacheMisses;
    if (total == 0) return 0.0;
    return _cacheHits / total;
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final db = await _database.database;

      // Get total cache entries
      final totalResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM cache_metadata',
      );
      final totalEntries =
          totalResult.isNotEmpty
              ? (totalResult.first['count'] as int)
              : 0;

      // Get expired entries
      final now = DateTime.now().millisecondsSinceEpoch;
      final expiredResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM cache_metadata WHERE expiresAt <= ?',
        [now],
      );
      final expiredEntries =
          expiredResult.isNotEmpty
              ? (expiredResult.first['count'] as int)
              : 0;

      // Get by type
      final typesResult = await db.rawQuery(
        'SELECT dataType, COUNT(*) as count FROM cache_metadata GROUP BY dataType',
      );
      final typeMap = <String, int>{};
      for (final row in typesResult) {
        typeMap[row['dataType'] as String] = row['count'] as int;
      }

      // Get total size
      final sizeResult = await db.rawQuery(
        "SELECT SUM(CAST(json_extract(metadata, '\$.size') AS INTEGER)) as totalSize FROM cache_metadata WHERE metadata IS NOT NULL",
      );
      final totalSize =
          sizeResult.isNotEmpty
              ? (sizeResult.first['totalSize'] as int?) ?? 0
              : 0;

      return {
        'totalEntries': totalEntries,
        'expiredEntries': expiredEntries,
        'cacheByType': typeMap,
        'totalSizeBytes': totalSize,
        'hitRate': getCacheHitRate(),
        'totalHits': _cacheHits,
        'totalMisses': _cacheMisses,
      };
    } catch (e) {
      _logger.e('Error getting cache stats', error: e);
      return {};
    }
  }

  /// Reset cache statistics
  void resetCacheStats() {
    _cacheHits = 0;
    _cacheMisses = 0;
  }
}
