import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Widget that wraps an image with error handling and fallback UI.
/// Gracefully handles image loading failures without breaking the layout.
class ErrorBoundaryImage extends StatefulWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final VoidCallback? onRetry;
  final bool cacheImage;

  const ErrorBoundaryImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.onRetry,
    this.cacheImage = true,
  });

  @override
  State<ErrorBoundaryImage> createState() => _ErrorBoundaryImageState();
}

class _ErrorBoundaryImageState extends State<ErrorBoundaryImage> {
  bool _hasError = false;

  void _resetError() {
    if (_hasError) {
      setState(() => _hasError = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // If URL is empty or null, show placeholder
    if (widget.imageUrl.isEmpty) {
      return _buildFallback(context, showRetry: false);
    }

    // If previous load failed, show fallback with retry
    if (_hasError) {
      return _buildFallback(context, showRetry: true);
    }

    // Try to load the image
    try {
      if (widget.cacheImage) {
        return CachedNetworkImage(
          imageUrl: widget.imageUrl,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          placeholder: (context, url) => _buildPlaceholder(context),
          errorWidget: (context, url, error) {
            _hasError = true;
            return _buildFallback(context, showRetry: true);
          },
          fadeInDuration: const Duration(milliseconds: 200),
        );
      } else {
        return Image.network(
          widget.imageUrl,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildPlaceholder(context);
          },
          errorBuilder: (context, error, stackTrace) {
            _hasError = true;
            return _buildFallback(context, showRetry: true);
          },
        );
      }
    } catch (e) {
      _hasError = true;
      return _buildFallback(context, showRetry: true);
    }
  }

  /// Build placeholder while loading
  Widget _buildPlaceholder(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant,
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              AppDesignSystem.warmGold,
            ),
          ),
        ),
      ),
    );
  }

  /// Build fallback UI when image fails to load
  Widget _buildFallback(BuildContext context, {required bool showRetry}) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant,
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 40,
              color: AppDesignSystem.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            if (showRetry) ...[
              SizedBox(height: AppDesignSystem.spaceMD),
              GestureDetector(
                onTap: () {
                  _resetError();
                  widget.onRetry?.call();
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceMD,
                    vertical: AppDesignSystem.spaceSM,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                    borderRadius:
                        BorderRadius.circular(AppDesignSystem.radiusLG),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.refresh,
                        size: 16,
                        color: AppDesignSystem.warmGold,
                      ),
                      SizedBox(width: AppDesignSystem.spaceSM),
                      Text(
                        'Retry',
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: AppDesignSystem.warmGold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
