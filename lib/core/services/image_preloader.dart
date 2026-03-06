import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:zemen/core/services/cache/cache_service.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

/// Service for preloading images based on viewport and user interaction patterns
class ImagePreloader {
  static const String _preloadedImagesKey = 'preloaded_images';
  static final Set<String> _preloadedImages = {};
  static final Set<String> _currentlyPreloading = {};

  /// Preload images for immediate viewport visibility
  static Future<void> preloadViewportImages(
    BuildContext context,
    List<String> imageUrls, {
    int maxConcurrent = 3,
  }) async {
    if (imageUrls.isEmpty) return;

    // Filter out already preloaded images
    final imagesToPreload =
        imageUrls
            .where(
              (url) =>
                  !_preloadedImages.contains(url) &&
                  !_currentlyPreloading.contains(url),
            )
            .toList();

    if (imagesToPreload.isEmpty) return;

    log('Preloading ${imagesToPreload.length} viewport images');

    // Limit concurrent preloading to avoid overwhelming the network
    final chunks = _chunkList(imagesToPreload, maxConcurrent);

    for (final chunk in chunks) {
      final futures = chunk.map((url) => _preloadSingleImage(context, url));
      await Future.wait(futures);
    }
  }

  /// Preload images for upcoming content (predictive loading)
  static Future<void> preloadPredictiveImages(
    List<String> imageUrls, {
    int priority = 1, // Lower number = higher priority
  }) async {
    if (imageUrls.isEmpty) return;

    final imagesToPreload =
        imageUrls
            .where(
              (url) =>
                  !_preloadedImages.contains(url) &&
                  !_currentlyPreloading.contains(url),
            )
            .toList();

    if (imagesToPreload.isEmpty) return;

    log(
      'Preloading ${imagesToPreload.length} predictive images (priority: $priority)',
    );

    // For predictive loading, just mark as preloaded without actually loading
    // The images will be loaded when they become visible
    _preloadedImages.addAll(imagesToPreload);
    await _updatePreloadedImagesCache();
  }

  /// Preload a single image with size constraints
  static Future<void> _preloadSingleImage(
    BuildContext? context,
    String imageUrl, {
    bool isPredictive = false,
  }) async {
    if (_preloadedImages.contains(imageUrl) ||
        _currentlyPreloading.contains(imageUrl)) {
      return;
    }

    _currentlyPreloading.add(imageUrl);

    try {
      if (context != null && context.mounted) {
        // Use precacheImage with ResizeImage for memory efficiency
        final imageProvider = ResizeImage(
          NetworkImage(normalizeImageUrlForDisplay(imageUrl)),
          width: 800,  // Limit width to reduce memory usage
          height: 1000, // Limit height to reduce memory usage
        );
        await precacheImage(imageProvider, context);
      }
      // For predictive loading, we don't actually load the image here
      // It will be loaded when it becomes visible

      _preloadedImages.add(imageUrl);

      // Cache the preloaded status
      await _updatePreloadedImagesCache();

      if (!isPredictive) {
        log('Successfully preloaded image: $imageUrl');
      }
    } catch (e) {
      log('Failed to preload image: $imageUrl - $e');
    } finally {
      _currentlyPreloading.remove(imageUrl);
    }
  }

  /// Update the cache with preloaded images list
  static Future<void> _updatePreloadedImagesCache() async {
    final preloadedList = _preloadedImages.toList();
    await CacheService.set(
      _preloadedImagesKey,
      preloadedList,
      options: CacheOptions(
        expiration: Duration(hours: 24),
      ), // Keep for 24 hours
    );
  }

  /// Load preloaded images from cache on app start
  static Future<void> loadPreloadedImagesFromCache() async {
    try {
      final cachedImages = await CacheService.get<List<String>>(
        _preloadedImagesKey,
      );
      if (cachedImages != null) {
        _preloadedImages.addAll(cachedImages);
        log('Loaded ${_preloadedImages.length} preloaded images from cache');
      }
    } catch (e) {
      log('Failed to load preloaded images from cache: $e');
    }
  }

  /// Check if an image is already preloaded
  static bool isImagePreloaded(String imageUrl) {
    return _preloadedImages.contains(imageUrl);
  }

  /// Clear non-visible images from memory (call when scrolling)
  static void clearNonVisibleImages() {
    // For now, just log - in a more advanced implementation,
    // we could track which images are visible and clear others
    log('Non-visible image clearing not implemented yet');
  }

  /// Clear all preloaded images (useful for memory management)
  static Future<void> clearAllPreloadedImages() async {
    _preloadedImages.clear();
    _currentlyPreloading.clear();

    await CacheService.remove(_preloadedImagesKey);
    log('Cleared all preloaded images');
  }

  /// Get preloading statistics
  static Map<String, dynamic> getPreloadingStats() {
    return {
      'preloadedCount': _preloadedImages.length,
      'currentlyPreloadingCount': _currentlyPreloading.length,
      'preloadedImages': _preloadedImages.toList(),
    };
  }

  /// Utility function to chunk a list into smaller lists
  static List<List<T>> _chunkList<T>(List<T> list, int chunkSize) {
    final chunks = <List<T>>[];
    for (var i = 0; i < list.length; i += chunkSize) {
      final end = (i + chunkSize < list.length) ? i + chunkSize : list.length;
      chunks.add(list.sublist(i, end));
    }
    return chunks;
  }
}
