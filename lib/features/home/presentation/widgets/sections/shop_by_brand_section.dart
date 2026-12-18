import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
import '../../../../../shared/services/seller_service.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../core/services/data_preloader.dart';
import '../../../../../shared/utils/image_url_resolver.dart';

/// ShopByBrandSection displays a grid of top sellers/brands for navigation.
/// Now uses real seller data from the API instead of static images.
class ShopByBrandSection extends ConsumerWidget {
  final int? maxItems;
  final bool showSeeAll;
  final String? activePrimaryCategory;
  final bool isRestrictedAccess;
  final VoidCallback? onRestrictedTap;

  const ShopByBrandSection({
    super.key,
    this.maxItems,
    this.showSeeAll = true,
    this.activePrimaryCategory,
    this.isRestrictedAccess = false,
    this.onRestrictedTap,
  });

  String _normalizePrimaryCategory(String raw) {
    return SellerService.normalizeCategoryForComparison(raw);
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
                  color: AppDesignSystem.primary,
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
              color: AppDesignSystem.primary,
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

    // Never show unrelated global sellers when a category is selected.
    // An honest empty state is more useful than silently breaking the category context.
    final displaySellersList = filteredSellers;

    if (displaySellersList.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceLG,
          vertical: AppDesignSystem.spaceMD,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(context),
            SizedBox(height: AppDesignSystem.spaceMD),
            _buildEmptyState(context),
          ],
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200 ? 6 : (screenWidth > 800 ? 4 : 2);
    final spacing = AppDesignSystem.spaceMD;
    final displaySellers =
        maxItems != null
            ? displaySellersList.take(maxItems!).toList()
            : displaySellersList;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        vertical: AppDesignSystem.spaceLG,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context),
          SizedBox(height: AppDesignSystem.spaceLG),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: 0.85,
            ),
            itemCount: displaySellers.length,
            itemBuilder: (context, index) {
              final seller = displaySellers[index];
              return _SellerCardWidget(
                seller: seller,
                isRestrictedAccess: isRestrictedAccess,
                onRestrictedTap: onRestrictedTap,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SHOP BY BRAND',
              style: AppDesignSystem.labelLarge.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: AppDesignSystem.primary,
                fontSize: 14,
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 4),
              height: 2,
              width: 32,
              decoration: BoxDecoration(
                color: AppDesignSystem.warmGold,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
        if (showSeeAll)
          TextButton(
            onPressed: () {
              if (isRestrictedAccess) {
                onRestrictedTap?.call();
                return;
              }
              context.push('/sellers');
            },
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              children: [
                Text(
                  'DISCOVER ALL',
                  style: AppDesignSystem.labelMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.primary,
                    letterSpacing: 1.0,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward,
                  size: 14,
                  color: AppDesignSystem.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppDesignSystem.space2XL,
        horizontal: AppDesignSystem.spaceXL,
      ),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 48,
            color: AppDesignSystem.warmGold.withValues(alpha: 0.5),
          ),
          const SizedBox(height: AppDesignSystem.spaceMD),
          Text(
            activePrimaryCategory == null
                ? 'Curating elite brands for you'
                : 'No $activePrimaryCategory artisans found',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.primary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Premium glassmorphism seller card with smooth animations
class _SellerCardWidget extends StatefulWidget {
  final dynamic seller;
  final bool isRestrictedAccess;
  final VoidCallback? onRestrictedTap;

  const _SellerCardWidget({
    required this.seller,
    this.isRestrictedAccess = false,
    this.onRestrictedTap,
  });

  @override
  State<_SellerCardWidget> createState() => _SellerCardWidgetState();
}

class _SellerCardWidgetState extends State<_SellerCardWidget>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.03,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seller = widget.seller;
    final sellerImage =
        seller.businessImages.isNotEmpty
            ? seller.businessImages.first
            : seller.primaryImageUrl;
    final sellerAvatar = seller.primaryImageUrl;

    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _controller.forward();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        _controller.reverse();
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            boxShadow: [
              BoxShadow(
                color:
                    _isHovered
                        ? AppDesignSystem.warmGold.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.08),
                blurRadius: _isHovered ? 20 : 10,
                offset: Offset(0, _isHovered ? 8 : 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Seller Background Image
                if (sellerImage != null)
                  ColoredBox(
                    color: AppDesignSystem.surfaceVariant,
                    child: Image.network(
                      normalizeImageUrlForDisplay(sellerImage),
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(
                              AppDesignSystem.warmGold,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.storefront,
                          color: AppDesignSystem.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                          size: 40,
                        );
                      },
                    ),
                  )
                else
                  Container(
                    color: AppDesignSystem.surfaceVariant,
                    child: Icon(
                      Icons.storefront,
                      color: AppDesignSystem.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                      size: 40,
                    ),
                  ),

                // Dynamic Gradient Overlay
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.1),
                          Colors.transparent,
                          Colors.black.withValues(
                            alpha: _isHovered ? 0.8 : 0.6,
                          ),
                          Colors.black.withValues(
                            alpha: _isHovered ? 0.95 : 0.85,
                          ),
                        ],
                        stops: const [0.0, 0.4, 0.8, 1.0],
                      ),
                    ),
                  ),
                ),

                // Seller identity is kept distinct from the shop-cover image.
                Positioned(
                  top: AppDesignSystem.spaceMD,
                  left: AppDesignSystem.spaceMD,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppDesignSystem.surface,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: sellerAvatar != null && sellerAvatar.isNotEmpty
                          ? Image.network(
                              normalizeImageUrlForDisplay(sellerAvatar),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.storefront_rounded,
                                color: AppDesignSystem.primary,
                                size: 20,
                              ),
                            )
                          : Icon(
                              Icons.storefront_rounded,
                              color: AppDesignSystem.primary,
                              size: 20,
                            ),
                    ),
                  ),
                ),

                // Seller Content
                Padding(
                  padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            seller.businessName.toUpperCase(),
                            style: AppDesignSystem.labelLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 0.8,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (seller.isVerified) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1DA1F2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.verified,
                                color: Colors.white,
                                size: 12,
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 4),

                      if (seller.rating > 0 || seller.totalSales > 0)
                        Row(
                          children: [
                            if (seller.rating > 0) ...[
                              Icon(
                                Icons.star_rounded,
                                color: AppDesignSystem.warmGoldLight,
                                size: 14,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                seller.rating.toStringAsFixed(1),
                                style: AppDesignSystem.labelSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                            if (seller.rating > 0 && seller.totalSales > 0)
                              const SizedBox(width: 10),
                            if (seller.totalSales > 0)
                              Expanded(
                                child: Text(
                                  '${seller.totalSales} sales',
                                  style: AppDesignSystem.labelSmall.copyWith(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Click Overlay
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        try {
                          if (widget.isRestrictedAccess) {
                            widget.onRestrictedTap?.call();
                            return;
                          }
                          final sellerId = seller.id.toString().trim();
                          if (sellerId.isEmpty) {
                            return;
                          }
                          context.pushNamed(
                            'sellerProfile',
                            pathParameters: {'id': sellerId},
                          );
                        } catch (e, stack) {
                          LoggerService.logError(
                            'ShopByBrandSection: Navigation failed',
                            error: e,
                            stackTrace: stack,
                          );
                        }
                      },
                      splashColor: AppDesignSystem.warmGold.withValues(
                        alpha: 0.1,
                      ),
                      highlightColor: Colors.transparent,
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
