import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/services/product_service.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/services/logger_service.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';

class TrendReport extends ConsumerStatefulWidget {
  /// Real trending products to display
  final List<dynamic> trendingProducts;
  final String? activePrimaryCategory;
  final Function(dynamic product)? onProductTap;

  const TrendReport({
    super.key,
    this.trendingProducts = const [],
    this.activePrimaryCategory,
    this.onProductTap,
  });

  @override
  ConsumerState<TrendReport> createState() => _TrendReportState();
}

class _TrendReportState extends ConsumerState<TrendReport> {
  final ProductService _productService = ProductService();
  bool _isLoadingTrends = false;
  List<dynamic> _fetchedTrendingProducts = [];

  @override
  void initState() {
    super.initState();
    _loadTrendingProducts();
  }

  @override
  void didUpdateWidget(covariant TrendReport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePrimaryCategory != widget.activePrimaryCategory) {
      _loadTrendingProducts();
    }
  }

  Future<void> _loadTrendingProducts() async {
    setState(() => _isLoadingTrends = true);
    try {
      // If products are provided, use them; otherwise fetch from API
      if (widget.trendingProducts.isNotEmpty) {
        setState(() {
          _fetchedTrendingProducts = widget.trendingProducts;
          _isLoadingTrends = false;
        });
      } else {
        // Fetch top-rated products (trending) from the category
        final products = await _productService.fetchOnSaleProducts(limit: 12);

        // Filter by active category if specified
        List<dynamic> filtered = products;
        final activeCat = widget.activePrimaryCategory;
        if (activeCat != null && activeCat.isNotEmpty) {
          final category = activeCat.toLowerCase();
          filtered =
              products.where((p) {
                final productCat = (p.category as String?)?.toLowerCase() ?? '';
                final productBrand = (p.brand as String?)?.toLowerCase() ?? '';
                return productCat.contains(category) ||
                    productBrand.contains(category) ||
                    category.contains(productCat);
              }).toList();
        }

        // Sort by rating and review count for real trending products
        filtered.sort((a, b) {
          final scoreA = (a.rating ?? 0.0) * (a.numReviews ?? 0).toDouble();
          final scoreB = (b.rating ?? 0.0) * (b.numReviews ?? 0).toDouble();
          return scoreB.compareTo(scoreA);
        });

        setState(() {
          _fetchedTrendingProducts = filtered.take(6).toList();
          _isLoadingTrends = false;
        });
      }
    } catch (e) {
      LoggerService.logError(
        'TrendReport: Failed to load trending products',
        error: e,
      );
      setState(() => _isLoadingTrends = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = AppDesignSystem.isDesktop(context);
    final crossAxisCount = isDesktop ? 4 : (screenWidth > 800 ? 3 : 2);
    final spacing = AppDesignSystem.spaceSM;

    final displayProducts =
        _fetchedTrendingProducts.isNotEmpty
            ? _fetchedTrendingProducts
            : widget.trendingProducts;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            border: Border.symmetric(
              horizontal: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
          ),
          padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with trending indicator
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusSM,
                    ),
                  ),
                  child: Icon(
                    Icons.trending_up,
                    size: 16,
                    color: AppDesignSystem.warning,
                  ),
                ),
                SizedBox(width: AppDesignSystem.spaceXS),
                Text(
                  'TRENDING NOW',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.warning,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                // Loading indicator
                if (_isLoadingTrends)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(
                        AppDesignSystem.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),

          // Trending products grid
          if (_isLoadingTrends)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceLG,
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                  childAspectRatio: 0.9,
                ),
                itemCount: 6,
                itemBuilder: (context, index) {
                  return Shimmer.fromColors(
                    baseColor: AppDesignSystem.surfaceVariant,
                    highlightColor: AppDesignSystem.outline.withValues(
                      alpha: 0.2,
                    ),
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
            )
          else if (displayProducts.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceLG,
              ),
              child: Center(
                child: Text(
                  'No trending products available',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceLG,
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                  childAspectRatio: 0.9,
                ),
                itemCount: displayProducts.length,
                itemBuilder: (context, index) {
                  final product = displayProducts[index];
                  return _buildProductTrendCard(context, product);
                },
              ),
            ),
        ],
      ),
    ),
  ),
);
}

  Widget _buildProductTrendCard(BuildContext context, dynamic product) {
    final imageUrl =
        (product.images as List?)?.isNotEmpty == true
            ? product.images.first
            : null;
    final title = product.name ?? 'Trending Product';
    final rating = (product.rating ?? 0.0).toStringAsFixed(1);
    final reviewCount = product.numReviews ?? 0;
    final hasDiscount = (product.discount ?? 0) > 0;

    return GestureDetector(
      onTap: () {
        try {
          widget.onProductTap?.call(product);
        } catch (e, stack) {
          LoggerService.logError(
            'TrendReport: Error on product tap',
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
              // Product image
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Image
                    if (imageUrl != null && imageUrl.toString().isNotEmpty)
                      imageUrl.toString().startsWith('assets/')
                          ? Image.asset(
                            imageUrl.toString(),
                            fit: BoxFit.cover,
                            errorBuilder:
                                (_, __, ___) => _buildImagePlaceholder(),
                          )
                          : ErrorBoundaryImage(
                            imageUrl: normalizeImageUrlForDisplay(
                              imageUrl.toString(),
                            ),
                            fit: BoxFit.cover,
                          )
                    else
                      _buildImagePlaceholder(),

                    // Overlay gradient
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.7, 1.0],
                            colors: [
                              Colors.transparent,
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.4),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Trending badge
                    Positioned(
                      top: AppDesignSystem.spaceSM,
                      right: AppDesignSystem.spaceSM,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceSM,
                          vertical: AppDesignSystem.spaceXS,
                        ),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.warning.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusSM,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.trending_up,
                              size: 12,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'HOT',
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Discount badge if applicable
                    if (hasDiscount)
                      Positioned(
                        bottom: AppDesignSystem.spaceSM,
                        left: AppDesignSystem.spaceSM,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppDesignSystem.spaceSM,
                            vertical: AppDesignSystem.spaceXS,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.error.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(
                              AppDesignSystem.radiusSM,
                            ),
                          ),
                          child: Text(
                            '${product.discount}% OFF',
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

              // Product info
              Container(
                padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  border: Border(
                    top: BorderSide(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppDesignSystem.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    // Rating and reviews
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star,
                          size: 12,
                          color: AppDesignSystem.warning,
                        ),
                        SizedBox(width: 2),
                        Text(
                          rating,
                          style: AppDesignSystem.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4),
                        Text(
                          '($reviewCount)',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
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

  Widget _buildImagePlaceholder() {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      child: Icon(
        Icons.shopping_bag_outlined,
        color: AppDesignSystem.onSurfaceVariant,
        size: 40,
      ),
    );
  }
}
