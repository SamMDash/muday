import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Configuration options for cache operations
class CacheOptions {
  final Duration expiration;
  final bool ignoreExpiration;
  final bool useMemoryCache;

  const CacheOptions({
    this.expiration = const Duration(hours: 1),
    this.ignoreExpiration = false,
    this.useMemoryCache = true,
  });
}

/// Configuration options for cache retrieval operations
class CacheRetrievalOptions {
  final bool ignoreExpiration;
  final bool logExpiration;
  final bool useMemoryCache;

  const CacheRetrievalOptions({
    this.ignoreExpiration = false,
    this.logExpiration = true,
    this.useMemoryCache = true,
  });
}

/// A unified caching service that provides:
/// - Type-safe caching for any data type
/// - Cache expiration management
/// - Consistent interface across the app
/// - Automatic serialization/deserialization
/// - Performance optimization with memory cache
/// - Cache statistics and monitoring
class CacheService {
  static const String _timestampKey = 'timestamp';
  static const String _dataKey = 'data';

  /// Default cache expiration duration (1 hour)
  static const Duration defaultExpiration = Duration(hours: 1);

  // Memory cache for frequently accessed data
  static final Map<String, _MemoryCacheEntry> _memoryCache = {};
  static const int _maxMemoryCacheSize = 100;

  // Cache statistics
  static int _memoryCacheHits = 0;
  static int _memoryCacheMisses = 0;
  static int _diskCacheHits = 0;
  static int _diskCacheMisses = 0;
  static const int _memoryCacheTtl = 300000; // 5 minutes in milliseconds

  /// Store data in the cache with the specified key and optional configuration
  static Future<bool> set<T>(
    String key,
    T data, {
    CacheOptions? options,
  }) async {
    final config = options ?? const CacheOptions();

    try {
      final now = DateTime.now();
      final expiresAt = now.add(config.expiration);
      final expirationTimestamp =
          config.ignoreExpiration ? 0 : expiresAt.millisecondsSinceEpoch;

      // Store in memory cache first if enabled
      if (config.useMemoryCache) {
        _setMemoryCache(
          key,
          data,
          expiresAt: config.ignoreExpiration ? null : expiresAt,
        );
      }

      // Store in persistent storage
      final prefs = await SharedPreferences.getInstance();

      // Create the cache entry with timestamp and data
      final cacheEntry = {
        _timestampKey: expirationTimestamp,
        _dataKey: _convertToStorageType(data),
      };

      // Convert to JSON and store in SharedPreferences
      final encodedData = json.encode(cacheEntry);
      final result = await prefs.setString(key, encodedData);

      if (kDebugMode && result) {
        AppLogger.debug('[CacheService] Stored cache entry: $key');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        AppLogger.error('[CacheService] Error storing cache entry $key', e);
      }
      return false;
    }
  }

  /// Retrieve data from the cache, returning null if expired or not found
  static Future<T?> get<T>(
    String key, {
    T Function(Map<String, dynamic>)? fromJson,
    CacheRetrievalOptions? options,
  }) async {
    final config = options ?? const CacheRetrievalOptions();

    try {
      // Check memory cache first if enabled
      if (config.useMemoryCache) {
        final memoryCached = _getMemoryCache(
          key,
          ignoreExpiration: config.ignoreExpiration,
        );
        if (memoryCached != null) {
          _memoryCacheHits++;
          if (kDebugMode) {
            AppLogger.debug('[CacheService] Memory cache hit: $key');
          }
          final converted = _convertFromStorageType<T>(memoryCached, fromJson);
          if (converted != null) {
            return converted;
          }

          // Stale or incompatible entry for the requested type.
          _memoryCache.remove(key);
        }
        _memoryCacheMisses++;
      }

      // Check persistent storage
      final prefs = await SharedPreferences.getInstance();
      final encodedData = prefs.getString(key);

      if (encodedData == null) {
        _diskCacheMisses++;
        return null;
      }

      final cacheEntry = json.decode(encodedData);
      final timestamp = cacheEntry[_timestampKey];
      final data = cacheEntry[_dataKey];

      // Check if cache is expired (if not ignoring expiration)
      if (!config.ignoreExpiration && timestamp != 0) {
        final expiresAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
        final now = DateTime.now();
        if (now.isAfter(expiresAt)) {
          if (config.logExpiration && kDebugMode) {
            AppLogger.debug('[CacheService] Cache expired: $key');
          }
          // Remove expired entry
          await prefs.remove(key);
          _diskCacheMisses++;
          return null;
        }
      }

      _diskCacheHits++;

      // Convert data based on the requested type
      final result = _convertFromStorageType<T>(data, fromJson);

      // Store in memory cache for future access
      if (config.useMemoryCache && result != null) {
        _setMemoryCache(
          key,
          result,
          expiresAt: timestamp == 0
              ? null
              : DateTime.fromMillisecondsSinceEpoch(timestamp as int),
        );
      }

      if (kDebugMode) {
        AppLogger.debug('[CacheService] Disk cache hit: $key');
      }

      return result;
    } catch (e) {
      // Remove malformed entries so repeated reads do not keep failing.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(key);
      } catch (_) {}

      _memoryCache.remove(key);

      if (kDebugMode) {
        AppLogger.error('[CacheService] Error retrieving cache entry $key', e);
      }
      _diskCacheMisses++;
      return null;
    }
  }

  /// Remove a specific item from the cache
  static Future<bool> remove(String key) async {
    try {
      // Remove from memory cache
      _memoryCache.remove(key);

      final prefs = await SharedPreferences.getInstance();
      final result = await prefs.remove(key);

      if (kDebugMode && result) {
        AppLogger.debug('[CacheService] Removed cache entry: $key');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        AppLogger.error('[CacheService] Error removing cache entry $key', e);
      }
      return false;
    }
  }

  /// Clear all cached items with the given prefix
  static Future<bool> clearWithPrefix(String prefix) async {
    try {
      // Clear from memory cache
      final keysToRemove =
          _memoryCache.keys.where((key) => key.startsWith(prefix)).toList();
      for (final key in keysToRemove) {
        _memoryCache.remove(key);
      }

      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();

      for (final key in keys) {
        if (key.startsWith(prefix)) {
          await prefs.remove(key);
        }
      }

      if (kDebugMode) {
        AppLogger.debug('[CacheService] Cleared cache with prefix: $prefix');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        AppLogger.error(
          '[CacheService] Error clearing cache with prefix $prefix',
          e,
        );
      }
      return false;
    }
  }

  /// Clear all cached items
  static Future<bool> clearAll() async {
    try {
      // Clear memory cache
      _memoryCache.clear();
      _resetStatistics();

      final prefs = await SharedPreferences.getInstance();
      // SharedPreferences also contains user settings, locale, theme and
      // consent flags. Remove only entries written in CacheService's envelope;
      // prefs.clear() would silently reset unrelated account preferences.
      final cacheKeys = <String>[];
      for (final key in prefs.getKeys()) {
        // Preferences can be strings, booleans, numbers or string lists.
        // Read the raw value first; getString() throws for non-string keys.
        final rawValue = prefs.get(key);
        if (rawValue is! String) continue;

        try {
          final entry = json.decode(rawValue);
          if (entry is Map<String, dynamic> &&
              entry.containsKey(_timestampKey) &&
              entry.containsKey(_dataKey)) {
            cacheKeys.add(key);
          }
        } catch (_) {
          // Non-cache preference values are intentionally preserved.
        }
      }
      for (final key in cacheKeys) {
        await prefs.remove(key);
      }

      if (kDebugMode) {
        AppLogger.debug('[CacheService] Cleared ${cacheKeys.length} cache entries');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        AppLogger.error('[CacheService] Error clearing all cache', e);
      }
      return false;
    }
  }

  /// Check if a cache key exists and is not expired
  static Future<bool> exists(
    String key, {
    bool ignoreExpiration = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encodedData = prefs.getString(key);

      if (encodedData == null) {
        return false;
      }

      if (ignoreExpiration) {
        return true;
      }

      final cacheEntry = json.decode(encodedData);
      final timestamp = cacheEntry[_timestampKey];

      // If timestamp is 0, it never expires
      if (timestamp == 0) {
        return true;
      }

      final expiresAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      return now.isBefore(expiresAt);
    } catch (e) {
      return false;
    }
  }

  /// Helper method to convert data to a storage type
  static dynamic _convertToStorageType<T>(T data) {
    if (data is String || data is num || data is bool) {
      return data;
    } else if (data is List) {
      return data;
    } else if (data is Map) {
      return data;
    } else if (data == null) {
      return null;
    } else {
      // Assume it's a class with toJson method
      try {
        // Using dynamic invocation to call toJson if it exists
        final dynamic dynamicData = data;
        return dynamicData.toJson();
      } catch (e) {
        throw ArgumentError(
          'Unsupported type for caching: ${data.runtimeType}',
        );
      }
    }
  }

  /// Helper method to convert storage data back to the requested type
  static T? _convertFromStorageType<T>(
    dynamic data,
    T Function(Map<String, dynamic>)? fromJson,
  ) {
    if (data == null) {
      return null;
    }

    if (T == String && data is String) {
      return data as T;
    } else if ((T == int || T == num) && data is num) {
      return data as T;
    } else if (T == bool && data is bool) {
      return data as T;
    } else if (T == List || T == List<dynamic>) {
      return data as T;
    } else if (T == Map || T == Map<String, dynamic>) {
      return data as T;
    } else if (fromJson != null && data is Map<String, dynamic>) {
      // Use the provided fromJson function to convert the data
      return fromJson(data);
    } else if (data is T) {
      return data;
    } else {
      return null;
    }
  }

  /// Memory cache helper methods
  static void _setMemoryCache(
    String key,
    dynamic data, {
    DateTime? expiresAt,
  }) {
    _memoryCache[key] = _MemoryCacheEntry(
      data,
      createdAt: DateTime.now(),
      expiresAt: expiresAt,
    );

    // Remove expired entries and enforce LRU limit
    _cleanupMemoryCache();

    if (_memoryCache.length > _maxMemoryCacheSize) {
      // Remove oldest entries to maintain size limit
      final oldestKeys =
          _memoryCache.keys.toList()..sort(
            (a, b) => _memoryCache[a]!.lastAccessedAt.compareTo(
              _memoryCache[b]!.lastAccessedAt,
            ),
          );
      for (int i = 0; i < oldestKeys.length - _maxMemoryCacheSize; i++) {
        _memoryCache.remove(oldestKeys[i]);
      }
    }
  }

  static dynamic _getMemoryCache(
    String key, {
    bool ignoreExpiration = false,
  }) {
    final entry = _memoryCache[key];
    if (entry == null) return null;

    final now = DateTime.now();
    final exceededMemoryTtl =
        now.difference(entry.lastAccessedAt).inMilliseconds > _memoryCacheTtl;
    final exceededEntryTtl = !ignoreExpiration &&
        entry.expiresAt != null &&
        now.isAfter(entry.expiresAt!);
    if (exceededMemoryTtl || exceededEntryTtl) {
      _memoryCache.remove(key);
      return null;
    }

    // Refresh access time so eviction is least-recently-used, not FIFO.
    entry.lastAccessedAt = now;
    return entry.data;
  }

  static void _cleanupMemoryCache() {
    final now = DateTime.now();
    final expiredKeys = <String>[];

    for (final entry in _memoryCache.entries) {
      if (now.difference(entry.value.lastAccessedAt).inMilliseconds >
              _memoryCacheTtl ||
          (entry.value.expiresAt != null &&
              now.isAfter(entry.value.expiresAt!))) {
        expiredKeys.add(entry.key);
      }
    }

    for (final key in expiredKeys) {
      _memoryCache.remove(key);
    }
  }

  /// Get cache performance statistics
  static Map<String, int> getCacheStatistics() {
    return {
      'memoryCacheHits': _memoryCacheHits,
      'memoryCacheMisses': _memoryCacheMisses,
      'diskCacheHits': _diskCacheHits,
      'diskCacheMisses': _diskCacheMisses,
    };
  }

  static void _resetStatistics() {
    _memoryCacheHits = 0;
    _memoryCacheMisses = 0;
    _diskCacheHits = 0;
    _diskCacheMisses = 0;
  }
}

/// Memory cache entry with timestamp
class _MemoryCacheEntry {
  final dynamic data;
  final DateTime createdAt;
  final DateTime? expiresAt;
  DateTime lastAccessedAt;

  _MemoryCacheEntry(
    this.data, {
    required this.createdAt,
    required this.expiresAt,
  }) : lastAccessedAt = createdAt;
}
