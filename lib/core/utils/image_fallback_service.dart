import 'package:flutter/material.dart';

/// Service to handle image fallbacks and provide placeholder images
/// Now focuses purely on server-side image URLs and reliable fallbacks
class ImageFallbackService {
  // Reliable placeholder image services for fallbacks only
  static const List<String> fallbackImageUrls = [
    'https://picsum.photos/400/500?random=1',
    'https://picsum.photos/400/500?random=2', 
    'https://picsum.photos/400/500?random=3',
    'https://picsum.photos/400/500?random=4',
    'https://picsum.photos/400/500?random=5',
  ];

  /// Check if a URL is from a known unreliable source
  static bool isUnreliableUrl(String url) {
    return url.contains('pexels.com') || 
           url.contains('pexels') ||
           url.isEmpty ||
           !url.startsWith('http');
  }

  /// Get fallback image URL based on product ID
  static String getFallbackImageUrl(String? productId) {
    final hash = productId?.hashCode ?? 0;
    return fallbackImageUrls[hash.abs() % fallbackImageUrls.length];
  }

  /// Provide a reliable image URL - only use fallback if server URL is invalid
  static String getReliableImageUrl(String originalUrl, {String? productId}) {
    // If original URL is from server and looks valid, use it
    if (!isUnreliableUrl(originalUrl)) {
      return originalUrl;
    }
    
    // Only use fallback for truly broken URLs
    return getFallbackImageUrl(productId);
  }

  /// Get asset-based fallback for complete failures
  static Widget getAssetFallback({
    required String category,
    double? size,
    Color? color,
  }) {
    IconData icon;
    switch (category.toLowerCase()) {
      case 'clothing':
        icon = Icons.checkroom;
        break;
      case 'accessories':
        icon = Icons.watch;
        break;
      case 'footwear':
        icon = Icons.hiking;
        break;
      case 'jewellery':
        icon = Icons.face_retouching_natural;
        break;
      default:
        icon = Icons.shopping_bag;
    }

    return Icon(
      icon,
      size: size ?? 64,
      color: color ?? Colors.grey[400],
    );
  }
}