import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Image cache information
class CachedImage {
  final String id;
  final String url;
  final String localPath;
  final int size;
  final DateTime createdAt;
  final DateTime lastAccessed;

  CachedImage({
    required this.id,
    required this.url,
    required this.localPath,
    required this.size,
    required this.createdAt,
    required this.lastAccessed,
  });

}

/// Manages image downloads and local caching
/// 
/// Features:
/// - Download images for offline access
/// - Local file system storage
/// - Automatic LRU cleanup
/// - Duplicate detection
/// - Progress callbacks
class ImageCacheManager {
  static final ImageCacheManager _instance = ImageCacheManager._internal();
  static ImageCacheManager get instance => _instance;

  final ModuleLogger _logger = AppLogger.getModuleLogger('ImageCacheManager');
  final AppDatabase _database = AppDatabase.instance;
  final Dio _httpClient = Dio();

  Directory? _cacheDir;
  late final Future<void> _ready;
  bool _isEnforcingMaxSize = false;
  Timer? _cleanupTimer;
  static const int _maxCacheSizeMB = 500; // Maximum cache directory size
  static const int _oldImageThresholdDays = 30; // Delete images older than 30 days

  ImageCacheManager._internal() {
    _ready = _initializeCacheDir();
  }

  /// Wait for the cache directory to be ready.
  Future<void> initialize() => _ready;

  /// Initialize cache directory
  Future<void> _initializeCacheDir() async {
    try {
      final appDir = await getApplicationCacheDirectory();
      _cacheDir = Directory('${appDir.path}/image_cache');

      if (!await _cacheDir!.exists()) {
        await _cacheDir!.create(recursive: true);
        _logger.d('Created image cache directory: ${_cacheDir!.path}');
      }

      // Start background cleanup
      _scheduleCleanup();
    } catch (e) {
      _logger.e('Error initializing cache directory', error: e);
    }
  }

  /// Download and cache image
  Future<String?> downloadAndCacheImage(
    String url, {
    ProgressCallback? onProgress,
    bool force = false,
  }) async {
    await _ready;
    if (_cacheDir == null) {
      _logger.w('Cache directory not initialized');
      return null;
    }

    try {
      // Check if already cached
      final cached = await _getCachedImage(url);
      if (cached != null && await File(cached.localPath).exists() && !force) {
        _logger.d('Image already cached: $url');
        return cached.localPath;
      }

      _logger.d('Downloading image: $url');

      // Generate cache filename
      final filename = _generateFilename(url);
      final filepath = '${_cacheDir!.path}/$filename';

      // Download with progress
      await _httpClient.download(
        url,
        filepath,
        onReceiveProgress: onProgress,
        options: Options(
          responseType: ResponseType.bytes,
        ),
      );

      // Get file size
      final file = File(filepath);
      final size = await file.length();
      final now = DateTime.now();

      // Save to database
      final db = await _database.database;
      await db.insert(
        'image_cache',
        {
          'id': _generateId(url),
          'url': url,
          'localPath': filepath,
          'size': size,
          'createdAt': now.millisecondsSinceEpoch,
          'lastAccessed': now.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _logger.d('Image cached successfully: $url ($size bytes)');
      unawaited(enforceMaxCacheSize());
      return filepath;
    } catch (e) {
      _logger.e('Error downloading image', error: e);
      return null;
    }
  }

  /// Get cached image info
  Future<CachedImage?> _getCachedImage(String url) async {
    try {
      final db = await _database.database;
      final results = await db.query(
        'image_cache',
        where: 'url = ?',
        whereArgs: [url],
        limit: 1,
      );

      if (results.isEmpty) return null;

      final row = results.first;
      return CachedImage(
        id: row['id'] as String,
        url: row['url'] as String,
        localPath: row['localPath'] as String,
        size: row['size'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['createdAt'] as int),
        lastAccessed:
            DateTime.fromMillisecondsSinceEpoch(row['lastAccessed'] as int),
      );
    } catch (e) {
      _logger.e('Error fetching cached image', error: e);
      return null;
    }
  }

  /// Get local path for image (if cached)
  Future<String?> getCachedImagePath(String url) async {
    await _ready;
    final cached = await _getCachedImage(url);
    if (cached != null && await File(cached.localPath).exists()) {
      // Update last accessed time
      await _updateLastAccessed(cached.id);
      return cached.localPath;
    }
    return null;
  }

  /// Update last accessed time
  Future<void> _updateLastAccessed(String imageId) async {
    try {
      final db = await _database.database;
      await db.update(
        'image_cache',
        {'lastAccessed': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [imageId],
      );
    } catch (e) {
      _logger.e('Error updating last accessed', error: e);
    }
  }

  /// Pre-cache multiple images
  Future<int> precacheImages(
    List<String> urls, {
    ProgressCallback? onProgress,
    bool skipExisting = true,
  }) async {
    int cached = 0;

    for (final url in urls) {
      try {
        final existing = await getCachedImagePath(url);
        if (existing != null && skipExisting) continue;

        final result = await downloadAndCacheImage(
          url,
          onProgress: onProgress,
        );
        if (result != null) cached++;
      } catch (e) {
        _logger.w('Failed to precache image: $url');
      }
    }

    return cached;
  }

  /// Clean up old images (older than threshold)
  Future<int> cleanupOldImages() async {
    try {
      if (_cacheDir == null) return 0;

      final db = await _database.database;
      final cutoffTime = DateTime.now()
          .subtract(Duration(days: _oldImageThresholdDays))
          .millisecondsSinceEpoch;

      // Get old images
      final oldImages = await db.query(
        'image_cache',
        where: 'lastAccessed < ?',
        whereArgs: [cutoffTime],
      );

      int deleted = 0;
      for (final image in oldImages) {
        try {
          final file = File(image['localPath'] as String);
          if (await file.exists()) {
            await file.delete();
          }
          await db.delete('image_cache', where: 'id = ?', whereArgs: [image['id']]);
          deleted++;
        } catch (e) {
          _logger.w('Error deleting old image');
        }
      }

      if (deleted > 0) {
        _logger.d('Cleaned up $deleted old images');
      }
      return deleted;
    } catch (e) {
      _logger.e('Error cleaning up old images', error: e);
      return 0;
    }
  }

  /// Clear entire image cache
  Future<void> clearCache() async {
    try {
      if (_cacheDir == null) return;

      // Delete all files
      if (_cacheDir!.existsSync()) {
        _cacheDir!.deleteSync(recursive: true);
        await _cacheDir!.create(recursive: true);
      }

      // Clear database
      final db = await _database.database;
      await db.delete('image_cache');

      _logger.d('Cleared entire image cache');
    } catch (e) {
      _logger.e('Error clearing cache', error: e);
    }
  }

  /// Get cache size in MB
  Future<double> getCacheSizeInMB() async {
    try {
      final db = await _database.database;
      final result = await db.rawQuery(
        'SELECT SUM(size) as totalSize FROM image_cache',
      );
      final totalBytes =
          result.isNotEmpty
              ? (result.first['totalSize'] as int?) ?? 0
              : 0;
      return totalBytes / (1024 * 1024);
    } catch (e) {
      _logger.e('Error calculating cache size', error: e);
      return 0;
    }
  }

  /// Enforce max cache size by removing least recently used
  Future<void> enforceMaxCacheSize() async {
    if (_isEnforcingMaxSize) return;
    _isEnforcingMaxSize = true;
    try {
      await _ready;
      if (_cacheDir == null) return;
      final currentSize = await getCacheSizeInMB();
      if (currentSize <= _maxCacheSizeMB) return;

      _logger.d('Cache size ($currentSize MB) exceeds max ($_maxCacheSizeMB MB), cleaning up');

      final db = await _database.database;
      final bytesToFree =
          ((currentSize - (_maxCacheSizeMB * 0.8)) * 1024 * 1024).toInt();

      // Get least recently used images
      final lruImages = await db.query(
        'image_cache',
        orderBy: 'lastAccessed ASC',
      );

      int freedBytes = 0;
      for (final image in lruImages) {
        if (freedBytes >= bytesToFree) break;

        try {
          final file = File(image['localPath'] as String);
          if (file.existsSync()) {
            final size = await file.length();
            await file.delete();
            freedBytes += size;
          }
          await db.delete('image_cache', where: 'id = ?', whereArgs: [image['id']]);
        } catch (e) {
          _logger.w('Error removing LRU image');
        }
      }

      _logger.d('Freed $freedBytes bytes from cache');
    } catch (e) {
      _logger.e('Error enforcing max cache size', error: e);
    } finally {
      _isEnforcingMaxSize = false;
    }
  }

  /// Schedule periodic cleanup
  void _scheduleCleanup() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer(const Duration(hours: 24), () {
      unawaited(cleanupOldImages());
      unawaited(enforceMaxCacheSize());
      _scheduleCleanup();
    });
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
  }

  /// Generate filename from URL
  String _generateFilename(String url) {
    final id = _generateId(url);
    final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
    final filename = segments.isEmpty ? '' : segments.last;
    final dot = filename.lastIndexOf('.');
    final candidate = dot < 0 ? '' : filename.substring(dot + 1);
    final validExtension = candidate.length >= 2 &&
        candidate.length <= 5 &&
        candidate.runes.every((rune) =>
            (rune >= 48 && rune <= 57) ||
            (rune >= 65 && rune <= 90) ||
            (rune >= 97 && rune <= 122));
    final extension = validExtension ? candidate.toLowerCase() : 'img';
    return '$id.$extension';
  }

  /// Generate unique ID for URL
  String _generateId(String url) {
    return sha256.convert(utf8.encode(url)).toString();
  }
}
