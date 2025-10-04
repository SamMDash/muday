import 'package:flutter/material.dart';
// Using local asset images instead of network images for brand tiles
import 'package:shimmer/shimmer.dart';
// ...existing code...
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

/// ShopByBrandSection displays a grid of brands for navigation.
/// Uses LoggerService for error handling and provides a polished tile UI.
class ShopByBrandSection extends StatelessWidget {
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
