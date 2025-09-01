import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/design/app_design_system.dart';

/// Enhanced loading states with animations and contextual messages
class EnhancedLoadingStates {
  
  /// Animated loading indicator with context
  static Widget contextualLoader({
    required String message,
    String? subtitle,
    Color? color,
    double size = 50.0,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated loading spinner
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  color ?? AppDesignSystem.primary,
                  (color ?? AppDesignSystem.primary).withValues(alpha: 0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.white,
                ),
              ),
            ),
          ),
          
          const SizedBox(height: AppDesignSystem.spaceMD),
          
          Text(
            message,
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          
          if (subtitle != null) ...[
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              subtitle,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  /// Skeleton loading for product cards with better animation
  static Widget enhancedProductCardSkeleton({
    double? width,
    double? height,
    double borderRadius = AppDesignSystem.radiusMD,
  }) {
    return Shimmer.fromColors(
      baseColor: AppDesignSystem.surfaceVariant,
      highlightColor: AppDesignSystem.surface,
      period: const Duration(milliseconds: 1200), // Slower, more elegant animation
      child: Container(
        width: width ?? double.infinity,
        height: height ?? 240,
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.outline.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image placeholder with subtle gradient
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppDesignSystem.surfaceVariant,
                      AppDesignSystem.surface,
                    ],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(borderRadius),
                    topRight: Radius.circular(borderRadius),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.image_outlined,
                    size: 32,
                    color: AppDesignSystem.outline,
                  ),
                ),
              ),
            ),
            
            // Content placeholder
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title placeholder with rounded ends
                    Container(
                      width: double.infinity,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Subtitle placeholder
                    Container(
                      width: double.infinity * 0.7,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Price and action row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Price placeholder
                        Container(
                          width: 60,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppDesignSystem.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        // Action button placeholder
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppDesignSystem.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Enhanced grid skeleton with staggered animation
  static Widget enhancedProductGrid({
    int crossAxisCount = 2,
    int itemCount = 6,
    double aspectRatio = 0.75,
    EdgeInsetsGeometry padding = const EdgeInsets.all(AppDesignSystem.spaceMD),
  }) {
    return GridView.builder(
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: aspectRatio,
        crossAxisSpacing: AppDesignSystem.spaceMD,
        mainAxisSpacing: AppDesignSystem.spaceMD,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        // Staggered animation delay
        return AnimatedOpacity(
          duration: Duration(milliseconds: 200 + (index * 100)),
          opacity: 1.0,
          child: enhancedProductCardSkeleton(),
        );
      },
    );
  }

  /// Horizontal list skeleton with smooth animation
  static Widget enhancedHorizontalList({
    int itemCount = 5,
    double height = 240,
    double width = 180,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
  }) {
    return SizedBox(
      height: height,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.only(right: AppDesignSystem.spaceMD),
            child: AnimatedOpacity(
              duration: Duration(milliseconds: 300 + (index * 150)),
              opacity: 1.0,
              child: enhancedProductCardSkeleton(
                width: width,
                height: height,
              ),
            ),
          );
        },
      ),
    );
  }

  /// Loading state for image gallery
  static Widget imageGalleryLoader({
    double height = 300,
    int indicatorCount = 3,
  }) {
    return Container(
      height: height,
      child: Stack(
        children: [
          // Main image placeholder
          Shimmer.fromColors(
            baseColor: AppDesignSystem.surfaceVariant,
            highlightColor: AppDesignSystem.surface,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppDesignSystem.surface,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 48,
                      color: AppDesignSystem.outline,
                    ),
                    const SizedBox(height: AppDesignSystem.spaceSM),
                    Text(
                      'Loading images...',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Page indicators
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(indicatorCount, (index) {
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  /// Loading overlay for buttons
  static Widget buttonLoader({
    required Widget child,
    required bool isLoading,
    Color? loadingColor,
  }) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Button content (hidden when loading)
        AnimatedOpacity(
          opacity: isLoading ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: child,
        ),
        
        // Loading indicator
        if (isLoading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                loadingColor ?? Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  /// Fancy page transition loader
  static Widget pageTransitionLoader({
    required String message,
    Color? backgroundColor,
  }) {
    return Container(
      color: backgroundColor ?? AppDesignSystem.surface,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing circle animation
            TweenAnimationBuilder(
              duration: const Duration(seconds: 1),
              tween: Tween<double>(begin: 0.8, end: 1.2),
              builder: (context, double scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppDesignSystem.primary,
                          AppDesignSystem.primary.withValues(alpha: 0.3),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                );
              },
              onEnd: () {
                // Restart animation
              },
            ),
            
            const SizedBox(height: AppDesignSystem.spaceLG),
            
            Text(
              message,
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: AppDesignSystem.spaceSM),
            
            // Animated dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                return AnimatedContainer(
                  duration: Duration(milliseconds: 300 + (index * 100)),
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary,
                    shape: BoxShape.circle,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// Success state animation
  static Widget successState({
    required String message,
    String? subtitle,
    VoidCallback? onContinue,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Success animation
          TweenAnimationBuilder(
            duration: const Duration(milliseconds: 500),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppDesignSystem.success,
                    boxShadow: [
                      BoxShadow(
                        color: AppDesignSystem.success.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: AppDesignSystem.spaceLG),
          
          Text(
            message,
            style: AppDesignSystem.titleLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          
          if (subtitle != null) ...[
            const SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              subtitle,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          
          if (onContinue != null) ...[
            const SizedBox(height: AppDesignSystem.spaceLG),
            FilledButton(
              onPressed: onContinue,
              child: const Text('Continue'),
            ),
          ],
        ],
      ),
    );
  }
}