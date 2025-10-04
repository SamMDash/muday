import 'package:flutter/material.dart';
// Using local asset images instead of network images for brand tiles
import 'package:shimmer/shimmer.dart';
// ...existing code...
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

/// ShopByBrandSection displays a grid of brands for navigation.
/// Uses LoggerService for error handling and provides a polished tile UI.
class ShopByBrandSection extends StatelessWidget {
  /// Brand image configuration data grouped by primary categories
  static Map<String, List<Map<String, String>>> get brandGroups => {
    'Chiffon': [
      {
        'name': 'Aniye chiffon',
        'imagePath': 'assets/assets/images/chiffon/aniye_chiffon/aniye_chiffon_1.jpg',
      },
      {
        'name': 'Chiffon by messi',
        'imagePath': 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg',
      },
      {
        'name': 'Lewam chiffon',
        'imagePath': 'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
      },
      {
        'name': 'Lidiya chiffon',
        'imagePath': 'assets/images/chiffon/lidiya_chiffon/lidiya_chiffon_1.jpg',
      },
      {
        'name': 'Mercy chiffon',
        'imagePath': 'assets/images/chiffon/mercy_chiffon/mercy_chiffon_1.jpg',
      },
    ],
    'Habesha Kemis': [
      {
        'name': 'weg design',
        'imagePath': 'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
      },
      {
        'name': 'Selam design',
        'imagePath': 'assets/images/habesha_kemis/selam_design/selam_design_1.jpg',
      },
      {
        'name': 'Queens closet',
        'imagePath': 'assets/images/habesha_kemis/queens_closet/queens_closet_1.jpg',
      },
      {
        'name': 'Hindeke habesha dress',
        'imagePath':
            'assets/images/habesha_kemis/hindeke_habesha_dress/hindeke_habesha_dress_1.jpg',
      },
      {
        'name': 'Habesha dress(store)',
        'imagePath':
            'assets/images/habesha_kemis/habesha_dress(store)/habesha_dress(store)_1.jpg',
      },
    ],
    'Leather': [
      {
        'name': 'Abyssinia lether',
        'imagePath': 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
      },
      {
        'name': 'Dalga leather',
        'imagePath': 'assets/images/leather/dalga_leather/dalga_leather_1.jpg',
      },
      {
        'name': 'Infinite lether',
        'imagePath': 'assets/images/leather/infinite_lether/infinite_lether_1.jpg',
      },
      {
        'name': 'Sabawian lether',
        'imagePath': 'assets/images/leather/sabawian_lether/sabawian_lether_1.jpg',
      },
      {
        'name': 'Tibeb lether',
        'imagePath': 'assets/images/leather/tibeb_lether/tibeb_lether_1.jpg',
      },
    ],
  };

  /// Generate brands list for a specific primary category/brand
  static List<Map<String, String>> generateBrandsForCategory(
    String brandName,
    List<dynamic> fallbackCategories,
  ) {
    final brandNameLower = brandName.toLowerCase().trim();

    // Find matching brand group
    String? matchedKey;
    for (final key in brandGroups.keys) {
      final keyLower = key.toLowerCase();
      if (brandNameLower == keyLower ||
          brandNameLower.contains(keyLower) ||
          keyLower.contains(brandNameLower)) {
        matchedKey = key;
        break;
      }
    }

    // Try aliases for common variants
    if (matchedKey == null) {
      final Map<String, List<String>> aliases = {
        'Chiffon': ['chiffon dresses', 'chiffon'],
        'Habesha Kemis': ['habesha', 'habesha kemis', 'traditional'],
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

    // Return matched brand group or fallback
    if (matchedKey != null && brandGroups.containsKey(matchedKey)) {
      return brandGroups[matchedKey]!;
    }

    // Fallback to general brands or empty list
    return [
      {
        'name': 'Featured Brand',
        'imagePath': 'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
      },
    ];
  }

  final List<Map<String, String>> brands;

  const ShopByBrandSection({super.key, required this.brands});

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppDesignSystem.isDesktop(context);
    final isTablet = AppDesignSystem.isTablet(context);

    final crossAxisCount = isDesktop ? 6 : (isTablet ? 4 : 3);
    final spacing = AppDesignSystem.spaceSM;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SHOP BY BRAND',
            style: AppDesignSystem.labelLarge.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: 1.0,
            ),
            itemCount: brands.length,
            itemBuilder: (context, index) {
              final brand = brands[index];
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    try {
                      Navigator.pushNamed(context, '/brand/${brand['name']}');
                    } catch (e, stack) {
                      LoggerService.logError(
                        'ShopByBrandSection: Error navigating to brand',
                        error: e,
                        stackTrace: stack,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusMD,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Load images from assets (first image from each brand folder)
                        Builder(
                          builder: (context) {
                            final imagePath = brand['imagePath'] ?? '';

                            if (imagePath.isEmpty) {
                              return Shimmer.fromColors(
                                baseColor: AppDesignSystem.surfaceVariant,
                                highlightColor: AppDesignSystem.outline
                                    .withValues(alpha: 0.2),
                                child: Container(
                                  color: AppDesignSystem.surfaceVariant,
                                ),
                              );
                            }

                            // If there's no imagePath, show shimmer placeholder
                            if (imagePath.isEmpty) {
                              return Shimmer.fromColors(
                                baseColor: AppDesignSystem.surfaceVariant,
                                highlightColor: AppDesignSystem.outline
                                    .withValues(alpha: 0.2),
                                child: Container(
                                  color: AppDesignSystem.surfaceVariant,
                                ),
                              );
                            }

                            return Image.asset(
                              imagePath,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: AppDesignSystem.surfaceVariant,
                                  child: Icon(
                                    Icons.storefront_outlined,
                                    color: AppDesignSystem.onSurfaceVariant,
                                    size: AppDesignSystem.iconSizeXL,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        // Label overlay
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              vertical: AppDesignSystem.spaceXS,
                              horizontal: AppDesignSystem.spaceSM,
                            ),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.overlay.withValues(
                                alpha: 0.55,
                              ),
                            ),
                            child: Text(
                              brand['name'] ?? '',
                              textAlign: TextAlign.center,
                              style: AppDesignSystem.labelMedium.copyWith(
                                color: AppDesignSystem.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
