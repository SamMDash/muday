import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
// For SystemMouseCursors

class ShopByCatalogSection extends StatefulWidget {
  final List<Map<String, String>> categories;
  final Function(String categoryName, String imageUrl)? onCategoryTap;

  const ShopByCatalogSection({
    super.key,
    required this.categories,
    this.onCategoryTap,
  });

  @override
  State<ShopByCatalogSection> createState() => _ShopByCatalogSectionState();
}

class _ShopByCatalogSectionState extends State<ShopByCatalogSection> {
  // Define a constant for standardized spacing
  final double standardSpacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet =
        screenWidth > 768 &&
        screenWidth <= 1024; // Adjust heights based on orientation
    // Base height values
    final double baseHeightFeatured =
        isPortrait
            ? (isDesktop
                ? 450
                : isTablet
                ? 380
                : 260)
            : (isDesktop
                ? 520
                : isTablet
                ? 420
                : 300);
    final double baseSmallHeight =
        isPortrait
            ? (isDesktop
                ? 220
                : isTablet
                ? 180
                : 125)
            : (isDesktop
                ? 254
                : isTablet
                ? 206
                : 145);
    final double baseBottomHeight =
        isPortrait
            ? (isDesktop
                ? 220
                : isTablet
                ? 180
                : 115)
            : (isDesktop
                ? 254
                : isTablet
                ? 206
                : 135);
    // Calculate adjusted heights to ensure perfect alignment

    // For the desktop layout, ensure featured image height equals 2 small images + spacing between them
    final double smallImageHeight = baseSmallHeight;
    final double featuredImageHeight =
        isDesktop
            ? (smallImageHeight * 2) +
                (standardSpacing) // Two small images plus spacing
            : baseHeightFeatured;

    // For the mobile/tablet layout
    final double rightColumnItemHeight =
        (featuredImageHeight - standardSpacing) / 2;

    // Bottom row height
    final double bottomImageHeight = baseBottomHeight;

    return Padding(
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shop By Category',
            style: AppDesignSystem.headlineSmall.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: standardSpacing),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;

              return isDesktop
                  ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // First image taking the left 1/3
                      Expanded(
                        flex: 1,
                        child: _buildCategoryImage(
                          widget.categories[0],
                          height: featuredImageHeight,
                        ),
                      ),
                      SizedBox(
                        width: standardSpacing,
                      ), // Remaining images taking the right 2/3
                      Expanded(
                        flex: 2,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: List.generate(3, (index) {
                                final isFirst = index == 0;
                                final isLast = index == 2;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: isFirst ? 0 : standardSpacing / 2,
                                      right: isLast ? 0 : standardSpacing / 2,
                                    ),
                                    child: _buildCategoryImage(
                                      widget.categories[index + 1],
                                      height: smallImageHeight,
                                    ),
                                  ),
                                );
                              }),
                            ),
                            SizedBox(height: standardSpacing),
                            Row(
                              children: List.generate(3, (index) {
                                final isFirst = index == 0;
                                final isLast = index == 2;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: isFirst ? 0 : standardSpacing / 2,
                                      right: isLast ? 0 : standardSpacing / 2,
                                    ),
                                    child: _buildCategoryImage(
                                      widget.categories[index + 4],
                                      height: smallImageHeight,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                  : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 1,
                              child: _buildCategoryImage(
                                widget.categories[0],
                                height: featuredImageHeight,
                              ),
                            ),
                            SizedBox(width: standardSpacing),
                            Expanded(
                              flex: 1,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(2, (index) {
                                  final isFirst = index == 0;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: isFirst ? standardSpacing : 0,
                                    ),
                                    child: _buildCategoryImage(
                                      widget.categories[index + 1],
                                      height: rightColumnItemHeight,
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                        // Consistent spacing for small screens
                        SizedBox(height: standardSpacing),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(4, (index) {
                              final isLast = index == 3;
                              return Container(
                                margin: EdgeInsets.only(
                                  right: isLast ? 0 : standardSpacing,
                                ),
                                width: (maxWidth - (3 * standardSpacing)) / 4,
                                child: _buildCategoryImage(
                                  widget.categories[index + 3],
                                  height: bottomImageHeight,
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryImage(
    Map<String, String> category, {
    required double height,
  }) {
    // Use the height directly as we've already calculated it properly
    final adjustedHeight = height;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          try {
            if (widget.onCategoryTap != null) {
              widget.onCategoryTap!(category['name']!, category['imageUrl']!);
            }
          } catch (e, stack) {
            LoggerService.logError(
              'ShopByCatalogSection: Error on category tap',
              error: e,
              stackTrace: stack,
            );
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          child: Container(
            height: adjustedHeight,
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.overlay,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Builder(
                  builder: (context) {
                    final imageUrl = category['imageUrl'] ?? '';

                    if (imageUrl.isEmpty) {
                      return Shimmer.fromColors(
                        baseColor: AppDesignSystem.surfaceVariant,
                        highlightColor: AppDesignSystem.outline.withValues(
                          alpha: 0.2,
                        ),
                        child: Container(color: AppDesignSystem.surfaceVariant),
                      );
                    }

                    // Local asset handling: follow the same web-safe approach used in ShopByBrandSection
                    if (imageUrl.startsWith('assets/')) {
                      final assetKey =
                          (kIsWeb && imageUrl.startsWith('assets/'))
                              ? imageUrl.substring('assets/'.length)
                              : imageUrl;

                      return Image.asset(
                        assetKey,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          LoggerService.logError(
                            'ShopByCatalogSection: Failed to load asset',
                            error: error,
                            stackTrace: stackTrace,
                          );
                          return Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(
                              Icons.broken_image,
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                          );
                        },
                      );
                    }

                    return CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Shimmer.fromColors(
                            baseColor: AppDesignSystem.surfaceVariant,
                            highlightColor: AppDesignSystem.outline.withValues(
                              alpha: 0.2,
                            ),
                            child: Container(
                              color: AppDesignSystem.surfaceVariant,
                            ),
                          ),
                      errorWidget:
                          (context, url, error) => Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(
                              Icons.broken_image,
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                          ),
                    );
                  },
                ),
                // Gradient overlay for better text visibility
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppDesignSystem.overlay.withValues(alpha: 0.6),
                      ],
                      stops: const [0.6, 1.0],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                    child: Text(
                      category['name']!,
                      style: AppDesignSystem.titleMedium.copyWith(
                        color: AppDesignSystem.onSurface,
                        fontWeight: FontWeight.w800,
                        shadows: [
                          const Shadow(color: Colors.black26, blurRadius: 4.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
