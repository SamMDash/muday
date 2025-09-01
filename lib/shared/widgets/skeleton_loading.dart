import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/design/app_design_system.dart';

/// A widget that displays skeleton loaders for various components
class SkeletonLoading {
  /// Product card skeleton for loading state
  static Widget productCard({
    double? width,
    double? height,
    double borderRadius = 8.0,
  }) {    return Shimmer.fromColors(
      baseColor: AppAppDesignSystem.outline,
      highlightColor: AppAppDesignSystem.surfaceVariant,
      child: Container(
        width: width ?? double.infinity,
        height: height ?? 220,
        decoration: BoxDecoration(
          color: AppAppDesignSystem.surface,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image placeholder
            Expanded(
              flex: 3,              child: Container(
                decoration: BoxDecoration(
                  color: AppAppDesignSystem.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(borderRadius),
                    topRight: Radius.circular(borderRadius),
                  ),
                ),
              ),
            ),
            // Content placeholder
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title placeholder
                    Container(
                      width: double.infinity,
                      height: 14,
                      color: AppAppDesignSystem.surface,
                    ),
                    const SizedBox(height: 8),
                    // Subtitle placeholder
                    Container(
                      width: double.infinity * 0.7,
                      height: 12,
                      color: AppAppDesignSystem.surface,
                    ),
                    const SizedBox(height: 8),
                    // Price and rating row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Price placeholder
                        Container(
                          width: 60,
                          height: 14,
                          color: AppAppDesignSystem.surface,
                        ),
                        // Rating placeholder
                        Container(
                          width: 50,
                          height: 14,
                          color: AppAppDesignSystem.surface,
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

  /// Product grid skeleton
  static Widget productGrid({
    int crossAxisCount = 2,
    int itemCount = 6,
    double aspectRatio = 0.8,
    EdgeInsetsGeometry padding = const EdgeInsets.all(8.0),
  }) {
    return SizedBox(
      height: 400, // Set a fixed height to constrain the GridView
      child: GridView.builder(
        padding: padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: aspectRatio,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return productCard();
        },
      ),
    );
  }
  
  /// Horizontal list skeleton
  static Widget horizontalList({
    int itemCount = 6,
    double height = 220,
    double width = 160,
  }) {
    return SizedBox(
      height: height,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: productCard(width: width, height: height),
          );
        },
      ),
    );
  }
  
  /// Product detail skeleton
  static Widget productDetail(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image slider placeholder
          Shimmer.fromColors(
            baseColor: AppAppDesignSystem.outline,
            highlightColor: AppAppDesignSystem.surfaceVariant,
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: 300,
              color: AppAppDesignSystem.surface,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title placeholder
                Shimmer.fromColors(
                  baseColor: AppAppDesignSystem.outline,
                  highlightColor: AppAppDesignSystem.surfaceVariant,
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.9,
                    height: 24,
                    color: AppAppDesignSystem.surface,
                  ),
                ),
                const SizedBox(height: 12),
                // Price placeholder
                Shimmer.fromColors(
                  baseColor: AppAppDesignSystem.outline,
                  highlightColor: AppAppDesignSystem.surfaceVariant,
                  child: Container(
                    width: 100,
                    height: 22,
                    color: AppAppDesignSystem.surface,
                  ),
                ),
                const SizedBox(height: 16),
                // Rating placeholder
                Row(
                  children: List.generate(
                    5,
                    (index) => Padding(
                      padding: const EdgeInsets.only(right: 4.0),
                      child: Shimmer.fromColors(
                        baseColor: AppAppDesignSystem.outline,
                        highlightColor: AppAppDesignSystem.surfaceVariant,
                        child: Container(
                          width: 20,
                          height: 20,
                          color: AppAppDesignSystem.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Color options placeholder
                Row(
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: Shimmer.fromColors(
                        baseColor: AppAppDesignSystem.outline,
                        highlightColor: AppAppDesignSystem.surfaceVariant,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppAppDesignSystem.surface,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Description title placeholder
                Shimmer.fromColors(
                  baseColor: AppAppDesignSystem.outline,
                  highlightColor: AppAppDesignSystem.surfaceVariant,
                  child: Container(
                    width: 120,
                    height: 18,
                    color: AppAppDesignSystem.surface,
                  ),
                ),
                const SizedBox(height: 8),
                // Description lines
                Column(
                  children: List.generate(
                    5,
                    (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Shimmer.fromColors(
                        baseColor: AppAppDesignSystem.outline,
                        highlightColor: AppAppDesignSystem.surfaceVariant,
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          height: 14,
                          color: AppAppDesignSystem.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Action buttons placeholder
                Row(
                  children: [
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: AppAppDesignSystem.outline,
                        highlightColor: AppAppDesignSystem.surfaceVariant,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppAppDesignSystem.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Shimmer.fromColors(
                      baseColor: AppAppDesignSystem.outline,
                      highlightColor: AppAppDesignSystem.surfaceVariant,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppAppDesignSystem.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


