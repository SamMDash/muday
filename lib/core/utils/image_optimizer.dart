import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// Utility class for optimizing images in the app
class ImageOptimizer {
  /// Default cache manager for remote images
  static final DefaultCacheManager _cacheManager = DefaultCacheManager();
  
  /// Cache duration for optimized images
  static const Duration cacheDuration = Duration(days: 7);

  /// Get an optimized network image with caching and error handling
  static ImageProvider getOptimizedNetworkImage(
    String url, {
    int? width,
    int? height,
  }) {
    return NetworkImage(getOptimizedUrl(url, width: width, height: height));
  }

  /// Transform a URL to fetch an optimized version of the image if possible
  static String getOptimizedUrl(
    String url, {
    int? width,
    int? height,
    int quality = 85,
  }) {
    // Check if the URL is from a CDN that supports image optimization
    if (url.contains('cloudinary.com')) {
      // Cloudinary optimization
      return _getCloudinaryOptimizedUrl(url, width: width, height: height, quality: quality);
    } else if (url.contains('imgix.net')) {
      // ImgIX optimization
      return _getImgixOptimizedUrl(url, width: width, height: height, quality: quality);
    } else if (url.contains('images.unsplash.com')) {
      // Unsplash optimization
      return _getUnsplashOptimizedUrl(url, width: width, height: height, quality: quality);
    }
    
    // Return original URL if no optimization is available
    return url;
  }

  /// Pre-cache a list of image URLs for better user experience
  static Future<void> precacheImages(List<String> urls, BuildContext context) async {
    for (final url in urls) {
      await precacheImage(getOptimizedNetworkImage(url), context);
    }
  }

  /// Compress an image file to reduce size while maintaining quality
  static Future<File?> compressImageFile(
    File file, {
    int quality = 85,
    int? targetWidth,
    int? targetHeight,
  }) async {
    final dir = await getTemporaryDirectory();
    final targetPath = path.join(dir.path, 'compressed_${path.basename(file.path)}');
    
    final extension = path.extension(file.path).toLowerCase();
    
    try {
      File? result;
      
      if (extension == '.jpg' || extension == '.jpeg') {
        final compressedFile = await FlutterImageCompress.compressAndGetFile(
          file.path,
          targetPath,
          quality: quality,
          minWidth: targetWidth ?? 1080, // Default to 1080px if not specified
          minHeight: targetHeight ?? 0, // Keep aspect ratio if height not specified
        );
        result = compressedFile != null ? File(compressedFile.path) : null;
      } else if (extension == '.png') {
        final compressedFile = await FlutterImageCompress.compressAndGetFile(
          file.path,
          targetPath,
          quality: quality,
          format: CompressFormat.png,
          minWidth: targetWidth ?? 1080,
          minHeight: targetHeight ?? 0,
        );
        result = compressedFile != null ? File(compressedFile.path) : null;
      }
      
      return result;
    } catch (e) {
      // Return original file if compression fails
      return file;
    }
  }

  /// Compress image bytes to reduce size
  static Future<Uint8List?> compressImageBytes(
    Uint8List bytes, {
    int quality = 85,
    int? targetWidth,
    int? targetHeight,
  }) async {
    try {
      return await FlutterImageCompress.compressWithList(
        bytes,
        quality: quality,
        minWidth: targetWidth ?? 1080,
        minHeight: targetHeight ?? 0,
      );
    } catch (e) {
      // Return original bytes if compression fails
      return bytes;
    }
  }

  /// Clear the image cache
  static Future<void> clearImageCache() async {
    _cacheManager.emptyCache();
    PaintingBinding.instance.imageCache.clear();
    imageCache.clear();
  }
  
  /// Get file from network with caching
  static Future<File> getFileFromNetwork(String url) async {
    final fileInfo = await _cacheManager.getFileFromCache(url);
    
    if (fileInfo != null && fileInfo.file.existsSync()) {
      return fileInfo.file;
    }
    
    // If not in cache, download and cache
    return await _cacheManager.getSingleFile(url);
  }

  // Private helper methods for different CDN optimizations
  
  /// Get optimized Cloudinary URL
  static String _getCloudinaryOptimizedUrl(
    String url, {
    int? width,
    int? height,
    int quality = 85,
  }) {
    // Check if the URL already has transformation parameters
    if (url.contains('/upload/')) {
      // Extract the base URL and path
      final uploadIndex = url.indexOf('/upload/');
      final baseUrl = url.substring(0, uploadIndex + 8); // +8 to include '/upload/'
      final remainingPath = url.substring(uploadIndex + 8);
      
      // Build transformation parameters
      String transformParams = 'q_$quality,f_auto';
      if (width != null) transformParams += ',w_$width';
      if (height != null) transformParams += ',h_$height';
      
      return '$baseUrl$transformParams/$remainingPath';
    }
    
    return url;
  }
  
  /// Get optimized ImgIX URL
  static String _getImgixOptimizedUrl(
    String url, {
    int? width,
    int? height,
    int quality = 85,
  }) {
    final separator = url.contains('?') ? '&' : '?';
    
    String params = '${separator}auto=compress,format&q=$quality';
    if (width != null) params += '&w=$width';
    if (height != null) params += '&h=$height';
    
    return url + params;
  }
  
  /// Get optimized Unsplash URL
  static String _getUnsplashOptimizedUrl(
    String url, {
    int? width,
    int? height,
    int quality = 85,
  }) {
    final separator = url.contains('?') ? '&' : '?';
    
    String params = '${separator}q=$quality';
    if (width != null) params += '&w=$width';
    if (height != null) params += '&h=$height&fit=crop';
    
    return url + params;
  }
}