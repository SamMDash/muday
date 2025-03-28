import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:shimmer/shimmer.dart';
import '../utils/image_optimizer.dart';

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
    Key? key,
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
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget imageWidget = CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      fadeOutDuration: const Duration(milliseconds: 300),
      fadeInDuration: const Duration(milliseconds: 300),
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      httpHeaders: httpHeaders,
      progressIndicatorBuilder: (context, url, progress) {
        if (useShimmerEffect) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              width: width,
              height: height,
              color: Colors.white,
            ),
          );
        } else {
          return Center(
            child: CircularProgressIndicator(
              value: progress.totalSize != null
                  ? progress.downloaded / progress.totalSize!
                  : null,
            ),
          );
        }
      },
      errorWidget: (context, url, error) => errorWidget ?? 
        Container(
          width: width,
          height: height,
          color: Colors.grey[300],
          child: const Icon(Icons.error_outline, color: Colors.red),
        ),
    );

    // Apply blur effect for thumbnail if requested
    if (blurThumbnail) {
      imageWidget = ImageFiltered(
        imageFilter: const ColorFilter.matrix(<double>[
          0.08, 0.17, 0.08, 0, 0,
          0.08, 0.08, 0.17, 0, 0,
          0.08, 0.08, 0.08, 0, 0,
          0, 0, 0, 1, 0,
        ]),
        child: imageWidget,
      );
    }

    // Apply aspect ratio if provided
    if (aspectRatio != null) {
      imageWidget = AspectRatio(
        aspectRatio: aspectRatio!,
        child: imageWidget,
      );
    }

    // Apply border radius if provided
    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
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
    Key? key,
    required this.imageUrls,
    this.crossAxisCount = 2,
    this.aspectRatio = 1.0,
    this.padding = const EdgeInsets.all(8.0),
    this.onTap,
  }) : super(key: key);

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
              tag: 'image_${imageUrls[index]}',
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
  final Key key;

  const VisibilityDetector({
    required this.key,
    required this.child,
    required this.onVisibilityChanged,
  }) : super(key: key);

  @override
  State<VisibilityDetector> createState() => _VisibilityDetectorState();
}

class _VisibilityDetectorState extends State<VisibilityDetector> with WidgetsBindingObserver {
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
    final Rect screenRect = Rect.fromLTWH(0, 0, screenSize.width, screenSize.height);
    
    final Rect intersection = objectRect.intersect(screenRect);
    final double visibleArea = intersection.width * intersection.height;
    final double totalArea = size.width * size.height;
    
    final double visibleFraction = totalArea > 0 ? visibleArea / totalArea : 0;
    
    final bool isCurrentlyVisible = visibleFraction > 0;
    
    if (isCurrentlyVisible != _isVisible) {
      _isVisible = isCurrentlyVisible;
      widget.onVisibilityChanged(VisibilityInfo(visibleFraction: visibleFraction));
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