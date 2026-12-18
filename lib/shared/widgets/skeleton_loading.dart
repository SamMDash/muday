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
  }) {
    return Shimmer.fromColors(
      baseColor: AppDesignSystem.outline,
      highlightColor: AppDesignSystem.surfaceVariant,
      child: Container(
        width: width ?? double.infinity,
        height: height ?? 220,
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image placeholder
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: AppDesignSystem.surface,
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
                      color: AppDesignSystem.surface,
                    ),
                    const SizedBox(height: 8),
                    // Subtitle placeholder
                    Container(
                      width: double.infinity * 0.7,
                      height: 12,
                      color: AppDesignSystem.surface,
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
                          color: AppDesignSystem.surface,
                        ),
                        // Rating placeholder
                        Container(
                          width: 50,
                          height: 14,
                          color: AppDesignSystem.surface,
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
    // Use a non-scrollable GridView so the parent (home screen) controls scrolling.
    // `shrinkWrap: true` lets the GridView size itself to its children and
    // `NeverScrollableScrollPhysics` prevents inner scrolling.
    return GridView.builder(
      padding: padding,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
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
            baseColor: AppDesignSystem.outline,
            highlightColor: AppDesignSystem.surfaceVariant,
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: 300,
              color: AppDesignSystem.surface,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title placeholder
                Shimmer.fromColors(
                  baseColor: AppDesignSystem.outline,
                  highlightColor: AppDesignSystem.surfaceVariant,
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.9,
                    height: 24,
                    color: AppDesignSystem.surface,
                  ),
                ),
                const SizedBox(height: 12),
                // Price placeholder
                Shimmer.fromColors(
                  baseColor: AppDesignSystem.outline,
                  highlightColor: AppDesignSystem.surfaceVariant,
                  child: Container(
                    width: 100,
                    height: 22,
                    color: AppDesignSystem.surface,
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
                        baseColor: AppDesignSystem.outline,
                        highlightColor: AppDesignSystem.surfaceVariant,
                        child: Container(
                          width: 20,
                          height: 20,
                          color: AppDesignSystem.surface,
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
                        baseColor: AppDesignSystem.outline,
                        highlightColor: AppDesignSystem.surfaceVariant,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppDesignSystem.surface,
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
                  baseColor: AppDesignSystem.outline,
                  highlightColor: AppDesignSystem.surfaceVariant,
                  child: Container(
                    width: 120,
                    height: 18,
                    color: AppDesignSystem.surface,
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
                        baseColor: AppDesignSystem.outline,
                        highlightColor: AppDesignSystem.surfaceVariant,
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          height: 14,
                          color: AppDesignSystem.surface,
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
                        baseColor: AppDesignSystem.outline,
                        highlightColor: AppDesignSystem.surfaceVariant,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppDesignSystem.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Shimmer.fromColors(
                      baseColor: AppDesignSystem.outline,
                      highlightColor: AppDesignSystem.surfaceVariant,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppDesignSystem.surface,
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

  /// Home screen banner skeleton
  static Widget homeBanner({double height = 200, double borderRadius = 12.0}) {
    return Shimmer.fromColors(
      baseColor: AppDesignSystem.outline,
      highlightColor: AppDesignSystem.surfaceVariant,
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              // Image placeholder
              Expanded(
                flex: 2,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceVariant,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Content placeholder
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Title placeholder
                    Container(
                      width: double.infinity,
                      height: 20,
                      color: AppDesignSystem.surfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    // Subtitle placeholder
                    Container(
                      width: double.infinity * 0.8,
                      height: 16,
                      color: AppDesignSystem.surfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    // Button placeholder
                    Container(
                      width: 100,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surfaceVariant,
                        borderRadius: BorderRadius.circular(18.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Home screen section skeleton (with title and grid)
  static Widget homeSection({
    int itemCount = 4,
    String? title,
    double height = 280,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title placeholder
        if (title != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Shimmer.fromColors(
              baseColor: AppDesignSystem.outline,
              highlightColor: AppDesignSystem.surfaceVariant,
              child: Container(
                width: 150,
                height: 24,
                color: AppDesignSystem.surface,
              ),
            ),
          ),
        // Products grid
        SizedBox(
          height: height,
          child: horizontalList(itemCount: itemCount, height: height - 20),
        ),
      ],
    );
  }

  /// Category navigation skeleton
  static Widget categoryNavigation({int itemCount = 6}) {
    return Shimmer.fromColors(
      baseColor: AppDesignSystem.outline,
      highlightColor: AppDesignSystem.surfaceVariant,
      child: SizedBox(
        height: 50,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: Container(
                width: 80,
                decoration: BoxDecoration(
                  color: AppDesignSystem.surface,
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Center(
                  child: Container(
                    width: 60,
                    height: 16,
                    color: AppDesignSystem.surfaceVariant,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Complete home screen skeleton
  static Widget homeScreen() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // App bar placeholder
          Shimmer.fromColors(
            baseColor: AppDesignSystem.outline,
            highlightColor: AppDesignSystem.surfaceVariant,
            child: Container(
              height: 56,
              margin: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: AppDesignSystem.surface,
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Search bar placeholder
          Shimmer.fromColors(
            baseColor: AppDesignSystem.outline,
            highlightColor: AppDesignSystem.surfaceVariant,
            child: Container(
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: AppDesignSystem.surface,
                borderRadius: BorderRadius.circular(24.0),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Category navigation
          categoryNavigation(),
          const SizedBox(height: 16),
          // Featured banner
          homeBanner(),
          const SizedBox(height: 24),
          // Shop the latest section
          homeSection(title: 'Shop the Latest', itemCount: 4),
          const SizedBox(height: 24),
          // Trend report section
          homeSection(title: 'Trending Now', itemCount: 3),
          const SizedBox(height: 24),
          // Category spotlight
          homeSection(title: 'Category Spotlight', itemCount: 4),
          const SizedBox(height: 24),
          // Shop by brand section
          homeSection(title: 'Shop by Brand', itemCount: 6),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
