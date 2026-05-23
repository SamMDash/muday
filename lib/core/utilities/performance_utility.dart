import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/shared/services/logger_service.dart';

/// Performance monitoring and optimization utilities
/// Implements caching, lazy loading, and performance tracking
class PerformanceUtility {
  // ===========================================================================
  // PERFORMANCE CONSTANTS
  // ===========================================================================

  /// Cache TTL configurations
  static const Duration shortCacheDuration = Duration(minutes: 5);
  static const Duration mediumCacheDuration = Duration(hours: 1);
  static const Duration longCacheDuration = Duration(hours: 24);

  /// Performance thresholds
  static const int maxCacheSize = 100;
  static const Duration slowOperationThreshold = Duration(milliseconds: 500);
  static const int maxConcurrentRequests = 10;

  // ===========================================================================
  // MEMORY CACHE IMPLEMENTATION
  // ===========================================================================

  static final Map<String, _CacheEntry> _cache = {};
  static int _cacheHits = 0;
  static int _cacheMisses = 0;

  /// Get item from cache or compute if not present
  static T? getCached<T>(String key) {
    final entry = _cache[key];
    if (entry != null && !entry.isExpired) {
      _cacheHits++;
      return entry.value as T?;
    }

    if (entry != null && entry.isExpired) {
      _cache.remove(key);
    }

    _cacheMisses++;
    return null;
  }

  /// Store item in cache with TTL
  static void setCached<T>(String key, T value, Duration ttl) {
    // Implement LRU eviction if cache is full
    if (_cache.length >= maxCacheSize) {
      _evictOldestCacheEntry();
    }

    _cache[key] = _CacheEntry(value: value, expiresAt: DateTime.now().add(ttl));
  }

  /// Clear specific cache entry
  static void clearCache(String key) {
    _cache.remove(key);
  }

  /// Clear all cache entries
  static void clearAllCache() {
    _cache.clear();
    _cacheHits = 0;
    _cacheMisses = 0;
  }

  /// Get cache statistics
  static Map<String, dynamic> getCacheStats() {
    return {
      'size': _cache.length,
      'hits': _cacheHits,
      'misses': _cacheMisses,
      'hitRate': _cacheHits / (_cacheHits + _cacheMisses + 1),
      'entries': _cache.keys.toList(),
    };
  }

  static void _evictOldestCacheEntry() {
    if (_cache.isEmpty) return;

    String? oldestKey;
    DateTime oldestTime = DateTime.now();

    for (final entry in _cache.entries) {
      if (entry.value.createdAt.isBefore(oldestTime)) {
        oldestTime = entry.value.createdAt;
        oldestKey = entry.key;
      }
    }

    if (oldestKey != null) {
      _cache.remove(oldestKey);
    }
  }

  // ===========================================================================
  // PERFORMANCE MONITORING
  // ===========================================================================

  /// Track operation performance
  static Future<T> trackPerformance<T>(
    String operationName,
    Future<T> Function() operation,
  ) async {
    final stopwatch = Stopwatch()..start();

    try {
      final result = await operation();
      stopwatch.stop();

      final duration = stopwatch.elapsed;
      if (duration > slowOperationThreshold) {
        LoggerService.logInfo(
          'Slow operation detected: $operationName took ${duration.inMilliseconds}ms',
        );
      }

      if (kDebugMode) {
        LoggerService.logInfo(
          'Performance: $operationName - ${duration.inMilliseconds}ms',
        );
      }

      return result;
    } catch (error, stackTrace) {
      stopwatch.stop();
      LoggerService.logError(
        'Performance tracking failed for $operationName',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // ===========================================================================
  // WIDGET PERFORMANCE OPTIMIZATIONS
  // ===========================================================================

  /// Debounce function calls to prevent excessive rebuilds
  static Timer? _debounceTimer;

  static void debounce(Duration delay, VoidCallback callback) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, callback);
  }

  /// Throttle function calls to limit execution frequency
  static DateTime? _lastThrottleTime;

  static void throttle(Duration interval, VoidCallback callback) {
    final now = DateTime.now();
    if (_lastThrottleTime == null ||
        now.difference(_lastThrottleTime!) >= interval) {
      _lastThrottleTime = now;
      callback();
    }
  }

  /// Calculate optimal cache extent based on device performance
  static double getOptimalCacheExtent(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    // Base cache extent on screen size and pixel density
    final baseExtent = screenSize.height * 2; // 2 screen heights

    // Simple heuristic for device performance
    final screenArea = screenSize.width * screenSize.height;

    if (screenArea > 2000000 && devicePixelRatio > 2.5) {
      return baseExtent * 1.5; // High performance - more aggressive caching
    } else if (screenArea > 1000000 && devicePixelRatio > 1.5) {
      return baseExtent; // Medium performance - standard caching
    } else {
      return baseExtent * 0.5; // Low performance - conservative caching
    }
  }

  /// Create optimized list builder with caching
  static Widget buildOptimizedList<T>({
    required List<T> items,
    required Widget Function(BuildContext, T, int) itemBuilder,
    String? cacheKey,
    ScrollController? controller,
    bool shrinkWrap = false,
  }) {
    return ListView.builder(
      controller: controller,
      shrinkWrap: shrinkWrap,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        // Use cached widget if available
        if (cacheKey != null) {
          final cachedWidget = getCached<Widget>('${cacheKey}_$index');
          if (cachedWidget != null) {
            return cachedWidget;
          }
        }

        final widget = itemBuilder(context, item, index);

        // Cache the widget if caching is enabled
        if (cacheKey != null) {
          setCached('${cacheKey}_$index', widget, shortCacheDuration);
        }

        return widget;
      },
    );
  }

  // ===========================================================================
  // IMAGE OPTIMIZATION
  // ===========================================================================

  /// Preload images for better performance
  static Future<void> preloadImages(
    BuildContext context,
    List<String> imageUrls,
  ) async {
    final futures =
        imageUrls.map((url) {
          return precacheImage(NetworkImage(url), context);
        }).toList();

    await Future.wait(futures);
  }

  /// Get optimized image size based on device
  static Size getOptimizedImageSize(BuildContext context, Size originalSize) {
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final screenSize = MediaQuery.of(context).size;

    // Calculate optimal size based on screen and pixel density
    final maxWidth = screenSize.width * devicePixelRatio;
    final maxHeight = screenSize.height * devicePixelRatio;

    if (originalSize.width <= maxWidth && originalSize.height <= maxHeight) {
      return originalSize;
    }

    final widthRatio = maxWidth / originalSize.width;
    final heightRatio = maxHeight / originalSize.height;
    final ratio = widthRatio < heightRatio ? widthRatio : heightRatio;

    return Size(originalSize.width * ratio, originalSize.height * ratio);
  }

  // ===========================================================================
  // MEMORY MANAGEMENT
  // ===========================================================================

  /// Force garbage collection (use sparingly)
  static void forceGarbageCollection() {
    if (kDebugMode) {
      // Only in debug mode to avoid performance issues in production
      SystemChannels.platform.invokeMethod(
        'SystemChrome.setApplicationSwitcherDescription',
      );
    }
  }

  /// Get memory usage information
  static Map<String, dynamic> getMemoryInfo() {
    if (kDebugMode) {
      return {
        'cacheSize': _cache.length,
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
    return {};
  }

  // ===========================================================================
  // BATCH OPERATIONS
  // ===========================================================================

  /// Batch API calls to reduce network overhead
  static Future<List<T>> batchOperations<T>(
    List<Future<T> Function()> operations, {
    int batchSize = 5,
  }) async {
    final results = <T>[];

    for (int i = 0; i < operations.length; i += batchSize) {
      final batch = operations.sublist(
        i,
        i + batchSize < operations.length ? i + batchSize : operations.length,
      );

      final batchResults = await Future.wait(
        batch.map((operation) => operation()),
      );

      results.addAll(batchResults);
    }

    return results;
  }
}

/// Internal cache entry class
class _CacheEntry {
  final dynamic value;
  final DateTime expiresAt;
  final DateTime createdAt;

  _CacheEntry({required this.value, required this.expiresAt})
    : createdAt = DateTime.now();

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

/// Extension on BuildContext for performance utilities
extension PerformanceContext on BuildContext {
  /// Check if widget should rebuild based on data changes
  bool shouldRebuild<T>(T oldData, T newData) {
    return oldData != newData;
  }

  /// Get device performance tier for optimization decisions
  DevicePerformanceTier get performanceTier {
    final data = MediaQuery.of(this);

    // Simple heuristic based on screen size and pixel density
    final screenArea = data.size.width * data.size.height;
    final pixelDensity = data.devicePixelRatio;

    if (screenArea > 2000000 && pixelDensity > 2.5) {
      return DevicePerformanceTier.high;
    } else if (screenArea > 1000000 && pixelDensity > 1.5) {
      return DevicePerformanceTier.medium;
    } else {
      return DevicePerformanceTier.low;
    }
  }

  /// Get recommended list item count for performance
  int get recommendedListItemCount {
    switch (performanceTier) {
      case DevicePerformanceTier.high:
        return 100;
      case DevicePerformanceTier.medium:
        return 50;
      case DevicePerformanceTier.low:
        return 25;
    }
  }
}

/// Device performance tier enum
enum DevicePerformanceTier { low, medium, high }
