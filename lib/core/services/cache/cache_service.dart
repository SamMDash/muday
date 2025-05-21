import 'dart:convert';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A unified caching service that provides:
/// - Type-safe caching for any data type
/// - Cache expiration management
/// - Consistent interface across the app
/// - Automatic serialization/deserialization
class CacheService {
  static final Logger _logger = Logger();
  static const String _timestampKey = 'timestamp';
  static const String _dataKey = 'data';

  /// Default cache expiration duration (1 hour)
  static const Duration defaultExpiration = Duration(hours: 1);

  /// Store data in the cache with the specified key and optional expiration duration
  static Future<bool> set<T>(
    String key,
    T data, {
    Duration expiration = defaultExpiration,
    bool ignoreExpiration = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final expiresAt = now.add(expiration);

      // Create the cache entry with timestamp and data
      final cacheEntry = {
        _timestampKey: ignoreExpiration ? 0 : expiresAt.millisecondsSinceEpoch,
        _dataKey: _convertToStorageType(data),
      };

      // Convert to JSON and store in SharedPreferences
      final encodedData = json.encode(cacheEntry);
      final result = await prefs.setString(key, encodedData);

      _logger.d('Cached data with key: $key, expires: ${ignoreExpiration ? 'never' : expiresAt}');
      return result;
    } catch (e) {
      _logger.e('Error caching data with key $key: $e');
      return false;
    }
  }

  /// Retrieve data from the cache, returning null if expired or not found
  static Future<T?> get<T>(
    String key, {
    T Function(Map<String, dynamic>)? fromJson,
    bool ignoreExpiration = false,
    bool logExpiration = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encodedData = prefs.getString(key);

      if (encodedData == null) {
        _logger.d('Cache miss for key: $key');
        return null;
      }

      final cacheEntry = json.decode(encodedData);
      final timestamp = cacheEntry[_timestampKey];
      final data = cacheEntry[_dataKey];

      // Check if cache is expired (if not ignoring expiration)
      if (!ignoreExpiration && timestamp != 0) {
        final expiresAt = DateTime.fromMillisecondsSinceEpoch(timestamp);
        final now = DateTime.now();
        if (now.isAfter(expiresAt)) {
          // Only log if logExpiration is true (helps reduce console noise)
          if (logExpiration) {
            _logger.d('Cache expired for key: $key');
          }
          return null;
        }
      }

      // Convert data based on the requested type
      final result = _convertFromStorageType<T>(data, fromJson);
      _logger.d('Cache hit for key: $key');
      return result;
    } catch (e) {
      _logger.e('Error retrieving cached data for key $key: $e');
      return null;
    }
  }

  /// Remove a specific item from the cache
  static Future<bool> remove(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final result = await prefs.remove(key);
      _logger.d('Removed cache for key: $key');
      return result;
    } catch (e) {
      _logger.e('Error removing cache for key $key: $e');
      return false;
    }
  }

  /// Clear all cached items with the given prefix
  static Future<bool> clearWithPrefix(String prefix) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      int count = 0;
      for (final key in keys) {
        if (key.startsWith(prefix)) {
          await prefs.remove(key);
          count++;
        }
      }
      
      _logger.d('Cleared $count cache entries with prefix: $prefix');
      return true;
    } catch (e) {
      _logger.e('Error clearing cache with prefix $prefix: $e');
      return false;
    }
  }

  /// Clear all cached items
  static Future<bool> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final result = await prefs.clear();
      _logger.d('Cleared all cache entries');
      return result;
    } catch (e) {
      _logger.e('Error clearing all cache: $e');
      return false;
    }
  }

  /// Check if a cache key exists and is not expired
  static Future<bool> exists(String key, {bool ignoreExpiration = false}) async {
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
      _logger.e('Error checking existence of cache key $key: $e');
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
        _logger.e('Error converting data to storage type: $e');
        throw ArgumentError('Unsupported type for caching: ${data.runtimeType}');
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
      _logger.e('Error converting from storage type: Cannot convert $data to $T');
      return null;
    }
  }
}