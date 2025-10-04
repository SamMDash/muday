import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
// For SystemMouseCursors

class ShopByCatalogSection extends StatefulWidget {
  /// Category image configuration data organized by primary brand/tab
  static Map<String, List<Map<String, String>>> get categoryGroups => {
    'Habesha Kemis': [
      {
        'name': 'Habesha Kemis',
        'imageUrl': 'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
      },
      {
        'name': 'Traditional Accessories',
        'imageUrl': 'assets/images/habesha_kemis/queens_closet/queens_closet_1.jpg',
      },
      {
        'name': 'Ceremonial Colors',
        'imageUrl': 'assets/images/habesha_kemis/selam_design/selam_design_1.jpg',
      },
    ],
    'Chiffon': [
      {
        'name': 'Chiffon Dresses',
        'imageUrl': 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_2.jpg',
      },
      {
        'name': 'Soft Drapes',
        'imageUrl': 'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
      },
      {
        'name': 'Evening Chiffon',
        'imageUrl': 'assets/images/chiffon/aniye_chiffon/aniye_chiffon_1.jpg',
      },
    ],
    'Leather': [
      {
        'name': 'Leather Bags',
        'imageUrl': 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
      },
      {
        'name': 'Leather Shoes',
        'imageUrl': 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
      },
    ],
  };

  /// Get image for a category name (fallback utility)
  static String getImageForCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('habesha')) {
      return 'assets/images/habesha_kemis/weg_design/weg_design_2.jpg';
    }
    if (n.contains('chiffon')) {
      return 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg';
    }
    if (n.contains('leather') || n.contains('lether')) {
      return 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg';
    }
    return '';
  }

  /// Generate categories for a specific brand with proper image mappings
  static List<Map<String, String>> generateCategoriesForBrand(
    String brandName,
    List<dynamic> fallbackCategories,
  ) {
    final brandNameLower = brandName.toLowerCase().trim();

    // Find matching curated group
    String? matchedKey;
    for (final key in categoryGroups.keys) {
      final keyLower = key.toLowerCase();
      if (brandNameLower == keyLower ||
          brandNameLower.contains(keyLower) ||
          keyLower.contains(brandNameLower)) {
        matchedKey = key;
        break;
      }
    }

    // Try aliases if no direct match
    if (matchedKey == null) {
      final Map<String, List<String>> aliases = {
        'Habesha Kemis': ['habesha', 'habesha kemis', 'traditional'],
        'Chiffon': ['chiffon', 'chiffon dresses'],
        'Leather': ['leather', 'lether'],
      };
      for (final entry in aliases.entries) {
        for (final alias in entry.value) {
          final a = alias.toLowerCase();
          if (brandNameLower.contains(a) || a.contains(brandNameLower)) {
            matchedKey = entry.key;
            break;
          }
        }
        if (matchedKey != null) break;
      }
    }

    // Helper to ensure minimum 7 items for layout
    List<Map<String, String>> ensureSeven(List<Map<String, String>> src) {
      final result = List<Map<String, String>>.from(src);
      while (result.length < 7) {
        result.add({'name': '', 'imageUrl': ''});
      }
      return result;
    }

    // Return matched curated group
    if (matchedKey != null) {
      return ensureSeven(categoryGroups[matchedKey]!);
    }

    // Fallback to runtime categories
    if (fallbackCategories.isNotEmpty) {
      final runtimeList =
          fallbackCategories
              .map((c) {
                String categoryName = '';

                // Safely extract name from category object
                if (c is Map) {
                  categoryName = (c['name'] ?? '').toString();
                } else if (c != null) {
                  // Try to access name property if it exists
                  try {
                    categoryName =
                        (c as dynamic).name?.toString() ?? c.toString();
                  } catch (e) {
                    categoryName = c.toString();
                  }
                }

                return {
                  'name': categoryName,
                  'imageUrl': getImageForCategory(categoryName),
                };
              })
              .toList()
              .cast<Map<String, String>>();
      return ensureSeven(runtimeList);
    }

    // Final fallback with default layout
    return ensureSeven([
      {
        'name': 'All Categories',
        'imageUrl': 'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
      },
      {
        'name': 'New Arrivals',
        'imageUrl': 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_2.jpg',
      },
    ]);
  }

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

                    // Local asset handling: delegate to AppImage which handles
                    // Local asset handling: use Image.asset directly
                    return Image.asset(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppDesignSystem.surfaceVariant,
                          child: Icon(
                            Icons.broken_image,
                            color: AppDesignSystem.onSurfaceVariant,
                            size: 40,
                          ),
                        );
                      },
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
