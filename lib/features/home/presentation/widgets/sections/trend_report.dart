import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';

class TrendReport extends StatelessWidget {
  final List<Map<String, String>> trends;
  final Function(String title, String category, String imageUrl)? onTrendTap;

  const TrendReport({super.key, required this.trends, this.onTrendTap});
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = AppDesignSystem.isDesktop(context);
    final crossAxisCount = isDesktop ? 4 : (screenWidth > 800 ? 3 : 2);
    final spacing = AppDesignSystem.spaceSM;

    return Container(
      color: AppDesignSystem.surface,
      padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
            child: Text(
              'THE TREND REPORT',
              style: AppDesignSystem.labelSmall.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                childAspectRatio: 0.9,
              ),
              itemCount: trends.length,
              itemBuilder: (context, index) {
                final title = trends[index]['title'] ?? '';
                final imagePath = trends[index]['imagePath'] ?? '';
                return _buildTrendItem(context, title, imagePath);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendItem(BuildContext context, String title, String imagePath) {
    // Recompute category safely
    final category =
        trends.firstWhere(
          (t) => t['title'] == title,
          orElse: () => {'category': ''},
        )['category'] ??
        '';

    return GestureDetector(
      onTap: () {
        try {
          if (onTrendTap != null) onTrendTap!(title, category, imagePath);
        } catch (e, stack) {
          LoggerService.logError(
            'TrendReport: Error on trend tap',
            error: e,
            stackTrace: stack,
          );
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Builder(
                        builder: (context) {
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

                          if (imagePath.startsWith('assets/')) {
                            final assetKey =
                                (kIsWeb && imagePath.startsWith('assets/'))
                                    ? imagePath.substring('assets/'.length)
                                    : imagePath;

                            return Image.asset(
                              assetKey,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                LoggerService.logError(
                                  'TrendReport: Failed to load asset',
                                  error: error,
                                  stackTrace: stackTrace,
                                );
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
                          }

                          return CachedNetworkImage(
                            imageUrl: imagePath,
                            fit: BoxFit.cover,
                            placeholder:
                                (context, url) => Shimmer.fromColors(
                                  baseColor: AppDesignSystem.surfaceVariant,
                                  highlightColor: AppDesignSystem.outline
                                      .withValues(alpha: 0.2),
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
                                    size: 40,
                                  ),
                                ),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      bottom: AppDesignSystem.spaceSM,
                      right: AppDesignSystem.spaceSM,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceSM,
                          vertical: AppDesignSystem.spaceXS,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusSM,
                          ),
                        ),
                        child: Text(
                          'NEW',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceSM,
                ),
                color: AppDesignSystem.surface,
                child: Text(
                  title.toUpperCase(),
                  style: AppDesignSystem.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
