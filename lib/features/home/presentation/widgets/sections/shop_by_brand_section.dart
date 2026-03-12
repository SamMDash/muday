import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../core/services/data_preloader.dart';
import '../../../../../shared/utils/image_url_resolver.dart';

/// ShopByBrandSection displays a grid of top sellers/brands for navigation.
/// Now uses real seller data from the API instead of static images.
class ShopByBrandSection extends ConsumerWidget {
  final int? maxItems;
  final bool showSeeAll;
  final String? activePrimaryCategory;

  const ShopByBrandSection({
    super.key,
    this.maxItems,
    this.showSeeAll = true,
    this.activePrimaryCategory,
  });

  String _normalizePrimaryCategory(String raw) {
    final value = raw.toLowerCase();
    if (value.contains('habesha') || value.contains('kemis')) {
      return 'HABESHA KEMIS';
    }
    if (value.contains('chiffon')) {
      return 'CHIFFON';
    }
    if (value.contains('leather')) {
      return 'LEATHER';
    }
    if (value.contains('jewell') ||
        value.contains('jewel') ||
        value.contains('jewelry')) {
      return 'JEWELLERY';
    }
    return 'OTHERS';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<dynamic>?>(
      future: DataPreloader.getPreloadedTopSellers(),
      builder: (context, cachedSnapshot) {
        final cachedSellers = cachedSnapshot.data ?? [];

        return ref
            .watch(topSellersProvider)
            .when(
              loading: () {
                // Show cached data immediately if available, otherwise show loading
                if (cachedSellers.isNotEmpty) {
                  return _buildSellerGrid(context, cachedSellers);
                } else {
                  return _buildLoadingState(context);
                }
              },
              error: (error, stack) {
                LoggerService.logError(
                  'ShopByBrandSection: Error loading sellers',
                  error: error,
                  stackTrace: stack,
                );
                // Show cached data if available, otherwise show error
                if (cachedSellers.isNotEmpty) {
                  return _buildSellerGrid(context, cachedSellers);
                } else {
                  return _buildErrorState(context, error);
                }
              },
              data: (sellers) {
                return _buildSellerGrid(context, sellers);
              },
            );
      },
    );
  }

  Widget _buildLoadingState(BuildContext context) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SHOP BY BRAND',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
            ],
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
            itemCount: 6,
            itemBuilder: (context, index) {
              return Shimmer.fromColors(
                baseColor: AppDesignSystem.surfaceVariant,
                highlightColor: AppDesignSystem.outline.withValues(alpha: 0.2),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceVariant,
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusMD,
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

  Widget _buildErrorState(BuildContext context, Object error) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceLG,
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SHOP BY BRAND',
            style: AppDesignSystem.labelLarge.copyWith(
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.warmBrown,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.errorContainer,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: AppDesignSystem.error,
                  size: 24,
                ),
                SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unable to load sellers',
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        error.toString(),
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSellerGrid(BuildContext context, List sellers) {
    final filteredSellers =
        activePrimaryCategory == null
            ? sellers
            : sellers
                .where(
                  (seller) =>
                      _normalizePrimaryCategory(
                        (seller.businessCategory ?? '').toString(),
                      ) ==
                      _normalizePrimaryCategory(activePrimaryCategory!),
                )
                .toList();

    if (filteredSellers.isEmpty) {
      // Show message instead of hiding the section
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceLG,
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
            Container(
              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
              decoration: BoxDecoration(
                color: AppDesignSystem.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 48,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    SizedBox(height: AppDesignSystem.spaceSM),
                    Text(
                      activePrimaryCategory == null
                          ? 'No sellers available yet'
                          : 'No sellers for $activePrimaryCategory yet',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200 ? 5 : (screenWidth > 800 ? 3 : 2);
    final spacing = AppDesignSystem.spaceSM;
    final displaySellers =
        maxItems != null
            ? filteredSellers.take(maxItems!).toList()
            : filteredSellers;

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SHOP BY BRAND',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
              if (showSeeAll)
                TextButton(
                  onPressed: () {
                    try {
                      context.push('/sellers');
                    } catch (e, stack) {
                      LoggerService.logError(
                        'ShopByBrandSection: Error navigating to all sellers',
                        error: e,
                        stackTrace: stack,
                      );
                    }
                  },
                  child: Row(
                    children: [
                      Text(
                        'SEE ALL',
                        style: AppDesignSystem.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppDesignSystem.warmBrown,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: AppDesignSystem.warmBrown,
                      ),
                    ],
                  ),
                ),
            ],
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
            itemCount: displaySellers.length,
            itemBuilder: (context, index) {
              final seller = displaySellers[index];
              return _SellerCardWidget(seller: seller);
            },
          ),
        ],
      ),
    );
  }
}

/// Animated seller card widget with hover effects
class _SellerCardWidget extends StatefulWidget {
  final dynamic seller;

  const _SellerCardWidget({required this.seller});

  @override
  State<_SellerCardWidget> createState() => _SellerCardWidgetState();
}

class _SellerCardWidgetState extends State<_SellerCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final sellerImage =
        widget.seller.businessImages.isNotEmpty
            ? widget.seller.businessImages.first
            : null;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: AppDesignSystem.animationFast,
        curve: Curves.easeOutCubic,
        transform:
            Matrix4.identity()
              ..setTranslationRaw(0.0, _isHovered ? -6.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          boxShadow: [
            BoxShadow(
              color:
                  _isHovered
                      ? AppDesignSystem.warmGold.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.08),
              blurRadius: _isHovered ? 20 : 10,
              offset: Offset(0, _isHovered ? 8 : 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              try {
                context.push('/seller/${widget.seller.id}');
              } catch (e, stack) {
                LoggerService.logError(
                  'ShopByBrandSection: Error navigating to seller profile',
                  error: e,
                  stackTrace: stack,
                );
              }
            },
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Seller Image with hover zoom effect
                  if (sellerImage != null && sellerImage.isNotEmpty)
                    AnimatedScale(
                      scale: _isHovered ? 1.1 : 1.0,
                      duration: AppDesignSystem.animationMedium,
                      curve: Curves.easeOutCubic,
                      child: SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: Image.network(
                          normalizeImageUrlForDisplay(sellerImage),
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Shimmer.fromColors(
                              baseColor: AppDesignSystem.surfaceVariant,
                              highlightColor: AppDesignSystem.outline
                                  .withValues(alpha: 0.2),
                              child: Container(
                                color: AppDesignSystem.surfaceVariant,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            LoggerService.logError(
                              'Failed to load seller image: $sellerImage',
                              error: error,
                            );
                            return Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppDesignSystem.warmGoldLight.withValues(
                                      alpha: 0.3,
                                    ),
                                    AppDesignSystem.surfaceVariant,
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.storefront_outlined,
                                color: AppDesignSystem.warmBrown,
                                size: 40,
                              ),
                            );
                          },
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppDesignSystem.warmGoldLight.withValues(
                              alpha: 0.3,
                            ),
                            AppDesignSystem.surfaceVariant,
                          ],
                        ),
                      ),
                      child: Icon(
                        Icons.storefront_outlined,
                        color: AppDesignSystem.warmBrown,
                        size: 40,
                      ),
                    ),

                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(
                            alpha: _isHovered ? 0.7 : 0.5,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Verified Badge
                  if (widget.seller.isVerified)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: AnimatedContainer(
                        duration: AppDesignSystem.animationFast,
                        padding: EdgeInsets.all(_isHovered ? 6 : 4),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.warmGold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppDesignSystem.warmGold.withValues(
                                alpha: _isHovered ? 0.5 : 0.2,
                              ),
                              blurRadius: _isHovered ? 12 : 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.verified,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),

                  // Seller Name Overlay
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: AppDesignSystem.spaceSM,
                        horizontal: AppDesignSystem.spaceXS,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            widget.seller.businessName,
                            textAlign: TextAlign.center,
                            style: AppDesignSystem.labelMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.seller.rating > 0) ...[
                            SizedBox(height: 2),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star,
                                  color: AppDesignSystem.warning,
                                  size: 12,
                                ),
                                SizedBox(width: 2),
                                Text(
                                  widget.seller.rating.toStringAsFixed(1),
                                  style: AppDesignSystem.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Hover indicator border
                  if (_isHovered)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppDesignSystem.warmGold.withValues(
                              alpha: 0.6,
                            ),
                            width: 3,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusMD,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
