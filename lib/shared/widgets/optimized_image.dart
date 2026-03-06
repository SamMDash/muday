import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

final logger = AppLogger.getModuleLogger('OptimizedImage');

/// A widget that displays images with optimization and lazy loading
class OptimizedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool useShimmerEffect;
  final Widget? errorWidget;
  final bool blurThumbnail;
  final int? cacheWidth;
  final int? cacheHeight;
  final Map<String, String>? httpHeaders;
  final double? aspectRatio;
  final int memCacheWidth;
  final int memCacheHeight;

  const OptimizedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.useShimmerEffect = true,
    this.errorWidget,
    this.blurThumbnail = false,
    this.cacheWidth,
    this.cacheHeight,
    this.httpHeaders,
    this.aspectRatio,
    this.memCacheWidth = 400,
    this.memCacheHeight = 400,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      logger.w('Empty image URL provided');
      return _buildErrorWidget('Empty image URL');
    }

    final resolvedImageUrl = normalizeImageUrlForDisplay(imageUrl);
    final isS3Url =
        resolvedImageUrl.contains('amazonaws.com') ||
        resolvedImageUrl.contains('idrivee2.com');

    logger.i('Loading image: $resolvedImageUrl (object-storage: $isS3Url)');

    Widget imageWidget = CachedNetworkImage(
      imageUrl: resolvedImageUrl,
      width: width,
      height: height,
      fit: fit,
      fadeOutDuration: const Duration(milliseconds: 300),
      fadeInDuration: const Duration(milliseconds: 300),
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      httpHeaders: httpHeaders ?? _getDefaultHeaders(),
      progressIndicatorBuilder: (context, url, progress) {
        if (useShimmerEffect) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(width: width, height: height, color: Colors.white),
          );
        } else {
          return Center(
            child: CircularProgressIndicator(
              value:
                  progress.totalSize != null
                      ? progress.downloaded / progress.totalSize!
                      : null,
            ),
          );
        }
      },
      errorWidget: (context, url, error) {
        logger.e('Image load failed: $url');
        logger.e('Error type: ${error.runtimeType}');
        logger.e('Error details: $error');

        // Enhanced error logging for S3 URLs
        if (isS3Url) {
          if (error.toString().contains('certificate') ||
              error.toString().contains('ssl') ||
              error.toString().contains('tls')) {
            logger.e('SSL/TLS certificate error for S3 URL');
          } else if (error.toString().contains('timeout')) {
            logger.e('Request timeout for S3 URL');
          } else if (error.toString().contains('cors') ||
              error.toString().contains('cross-origin')) {
            logger.e('CORS error for S3 URL');
          } else if (error.toString().contains('403')) {
            logger.e(
              'Access denied (403) for S3 URL - check bucket permissions',
            );
          } else if (error.toString().contains('404')) {
            logger.e('S3 object not found (404)');
          } else if (error.toString().contains('SocketException')) {
            logger.e('Network error - check internet connection');
          }
        }

        return errorWidget ??
            _buildErrorWidget('Failed to load image: ${error.toString()}');
      },
    );

    // Apply blur effect for thumbnail if requested
    if (blurThumbnail) {
      imageWidget = ImageFiltered(
        imageFilter: const ColorFilter.matrix(<double>[
          0.08,
          0.17,
          0.08,
          0,
          0,
          0.08,
          0.08,
          0.17,
          0,
          0,
          0.08,
          0.08,
          0.08,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: imageWidget,
      );
    }

    // Apply aspect ratio if provided
    if (aspectRatio != null) {
      imageWidget = AspectRatio(aspectRatio: aspectRatio!, child: imageWidget);
    }

    // Apply border radius if provided
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imageWidget);
    }

    return imageWidget;
  }

  /// Get default HTTP headers for image requests
  Map<String, String> _getDefaultHeaders() {
    return {
      'User-Agent': 'ZemenApp/1.0.0 Flutter',
      'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
      'Accept-Encoding': 'gzip, deflate, br',
      'Cache-Control': 'no-cache',
    };
  }

  /// Build error widget for failed image loads
  Widget _buildErrorWidget(String message) {
    return Container(
      width: width,
      height: height,
      color: Colors.red.shade50,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade400, size: 48),
            const SizedBox(height: 8),
            Text(
              'Image Error',
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (message.isNotEmpty) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A widget that displays a list of images with lazy loading
class LazyLoadImageGrid extends StatelessWidget {
  final List<String> imageUrls;
  final int crossAxisCount;
  final double aspectRatio;
  final EdgeInsetsGeometry padding;
  final void Function(int index)? onTap;

  const LazyLoadImageGrid({
    super.key,
    required this.imageUrls,
    this.crossAxisCount = 2,
    this.aspectRatio = 1.0,
    this.padding = const EdgeInsets.all(8.0),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: aspectRatio,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        // We check if the widget is visible in viewport before loading
        return VisibilityDetector(
          key: Key('image_$index'),
          onVisibilityChanged: (VisibilityInfo info) {
            // Prefetch image if it's visible more than 10%
            if (info.visibleFraction > 0.1) {
              precacheImage(
                CachedNetworkImageProvider(imageUrls[index]),
                context,
              );
            }
          },
          child: GestureDetector(
            onTap: onTap != null ? () => onTap!(index) : null,
            child: Hero(
              tag: 'image_${imageUrls[index].hashCode}',
              child: OptimizedImage(
                imageUrl: imageUrls[index],
                borderRadius: BorderRadius.circular(8),
                cacheWidth: 300, // Limit cache size
                aspectRatio: aspectRatio,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A visibility detector widget to optimize image loading
class VisibilityDetector extends StatefulWidget {
  final Widget child;
  final Function(VisibilityInfo) onVisibilityChanged;

  const VisibilityDetector({
    required super.key,
    required this.child,
    required this.onVisibilityChanged,
  });

  @override
  State<VisibilityDetector> createState() => _VisibilityDetectorState();
}

class _VisibilityDetectorState extends State<VisibilityDetector>
    with WidgetsBindingObserver {
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    _checkVisibility();
  }

  void _checkVisibility() {
    if (!mounted) return;

    final renderObject = context.findRenderObject();
    if (renderObject == null || !renderObject.attached) return;

    final RenderBox box = renderObject as RenderBox;
    final Offset position = box.localToGlobal(Offset.zero);

    final Size size = box.size;
    final Rect objectRect = Rect.fromLTWH(
      position.dx,
      position.dy,
      size.width,
      size.height,
    );

    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final Size screenSize = mediaQuery.size;
    final Rect screenRect = Rect.fromLTWH(
      0,
      0,
      screenSize.width,
      screenSize.height,
    );

    final Rect intersection = objectRect.intersect(screenRect);
    final double visibleArea = intersection.width * intersection.height;
    final double totalArea = size.width * size.height;

    final double visibleFraction = totalArea > 0 ? visibleArea / totalArea : 0;

    final bool isCurrentlyVisible = visibleFraction > 0;

    if (isCurrentlyVisible != _isVisible) {
      _isVisible = isCurrentlyVisible;
      widget.onVisibilityChanged(
        VisibilityInfo(visibleFraction: visibleFraction),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class VisibilityInfo {
  final double visibleFraction;

  VisibilityInfo({required this.visibleFraction});
}
