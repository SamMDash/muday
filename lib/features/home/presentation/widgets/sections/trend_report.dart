import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/trending_algorithm.dart';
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
    if (oldWidget.activePrimaryCategory != widget.activePrimaryCategory ||
        oldWidget.trendingProducts != widget.trendingProducts) {
      _loadTrendingProducts();
    }
  }

  Future<void> _loadTrendingProducts() async {
    setState(() => _isLoadingTrends = true);
    try {
      List<dynamic> candidates = [];
      if (widget.trendingProducts.isNotEmpty) {
        candidates = widget.trendingProducts;
      } else {
        // Fetch candidates using ProductService
        candidates = await _productService.fetchTrendingProducts(
          limit: 18,
          category: widget.activePrimaryCategory,
        );
        if (candidates.isEmpty) {
          candidates = await _productService.fetchOnSaleProducts(limit: 18);
        }
      }

      // Rank products using e-commerce momentum & Bayesian ranking (strictly 6)
      final ranked = TrendingAlgorithm.rankTrending(
        candidates,
        limit: 6,
        category: widget.activePrimaryCategory,
      );

      setState(() {
        _fetchedTrendingProducts = ranked;
        _isLoadingTrends = false;
      });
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

    final rawSource =
        _fetchedTrendingProducts.isNotEmpty
            ? _fetchedTrendingProducts
            : widget.trendingProducts;

    final displayProducts = TrendingAlgorithm.rankTrending(
      rawSource,
      limit: 6,
      category: widget.activePrimaryCategory,
    );

    return Container(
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
              child: _buildMasonryColumns(
                context,
                List.generate(
                  6,
                  (_) => Shimmer.fromColors(
                    baseColor: AppDesignSystem.surfaceVariant,
                    highlightColor: AppDesignSystem.outline.withValues(
                      alpha: 0.2,
                    ),
                    child: AspectRatio(
                      aspectRatio: 0.9,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppDesignSystem.surfaceVariant,
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusMD,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                crossAxisCount,
                spacing,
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
              child: _buildMasonryColumns(
                context,
                List.generate(
                  displayProducts.length > 6 ? 6 : displayProducts.length,
                  (index) => _buildProductTrendCard(
                    context,
                    displayProducts[index],
                    rank: index + 1,
                  ),
                ),
                crossAxisCount,
                spacing,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMasonryColumns(
    BuildContext context,
    List<Widget> children,
    int columnCount,
    double spacing,
  ) {
    final columns = List.generate(columnCount, (_) => <Widget>[]);
    for (var index = 0; index < children.length; index++) {
      columns[index % columnCount].add(
        Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: children[index],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < columns.length; index++) ...[
          Expanded(child: Column(children: columns[index])),
          if (index < columns.length - 1) SizedBox(width: spacing),
        ],
      ],
    );
  }

  Widget _buildProductTrendCard(
    BuildContext context,
    dynamic product, {
    int? rank,
  }) {
    final imageUrl =
        (product.images as List?)?.isNotEmpty == true
            ? product.images.first
            : null;
    final title = product.name ?? 'Trending Product';
    final rating = (product.rating ?? 0.0).toStringAsFixed(1);
    final reviewCount = product.numReviews ?? 0;
    final hasDiscount = (product.discount ?? 0) > 0;
    final isHotProduct = product is Product && product.isHot;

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
      child: Semantics(
        label: '$title, Price: \$${(product.price ?? 0).toStringAsFixed(2)}',
        button: true,
        hint: 'Double tap to open product details',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product image keeps its natural aspect ratio.
                Stack(
                  children: [
                    if (imageUrl != null && imageUrl.toString().isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        child:
                            imageUrl.toString().startsWith('assets/')
                                ? Image.asset(
                                  imageUrl.toString(),
                                  fit: BoxFit.contain,
                                  errorBuilder:
                                      (_, __, ___) => _buildImagePlaceholder(),
                                )
                                : ErrorBoundaryImage(
                                  imageUrl: normalizeImageUrlForDisplay(
                                    imageUrl.toString(),
                                  ),
                                  fit: BoxFit.contain,
                                ),
                      )
                    else
                      _buildImagePlaceholder(),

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

                    // Rank badge (#1 - #6)
                    if (rank != null)
                      Positioned(
                        top: AppDesignSystem.spaceSM,
                        left: AppDesignSystem.spaceSM,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(
                              AppDesignSystem.radiusSM,
                            ),
                            border: Border.all(
                              color:
                                  rank == 1
                                      ? AppDesignSystem.warmGold
                                      : Colors.white24,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.trending_up,
                                size: 11,
                                color:
                                    rank == 1
                                        ? AppDesignSystem.warmGold
                                        : Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '#$rank',
                                style: AppDesignSystem.labelSmall.copyWith(
                                  color:
                                      rank == 1
                                          ? AppDesignSystem.warmGold
                                          : Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (isHotProduct)
                      Positioned(
                        top: AppDesignSystem.spaceSM,
                        right: AppDesignSystem.spaceSM,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppDesignSystem.spaceSM,
                            vertical: AppDesignSystem.spaceXS,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warning.withValues(
                              alpha: 0.9,
                            ),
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

                // Product info
                Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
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
