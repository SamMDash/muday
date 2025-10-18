import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/cart/services/recommendations_service.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// RecommendationsSection displays personalized product recommendations
class RecommendationsSection extends ConsumerStatefulWidget {
  const RecommendationsSection({super.key});

  @override
  ConsumerState<RecommendationsSection> createState() =>
      _RecommendationsSectionState();
}

class _RecommendationsSectionState
    extends ConsumerState<RecommendationsSection> {
  List<Product>? _recommendedProducts;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() => _isLoading = true);
    try {
      final recommendationsService = ref.read(recommendationsServiceProvider);
      // For home screen, we use empty cart to get popular/trending items
      final recommendations = await recommendationsService
          .getRecommendationsForCart([]);
      setState(() {
        _recommendedProducts = recommendations;
        _isLoading = false;
      });
    } catch (e) {
      LoggerService.logError('Failed to load recommendations', error: e);
      // Fallback to simple logic if service fails
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);

    // Use service recommendations if available, otherwise fallback to simple logic
    final recommendedProducts =
        _recommendedProducts ??
        _getFallbackRecommendations(productState.products);

    if (recommendedProducts.isEmpty && !_isLoading) {
      return const SizedBox.shrink();
    }

    final isMobile = AppDesignSystem.isMobile(context);

    if (_isLoading) {
      return Container(
        margin: EdgeInsets.symmetric(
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
            _buildHeader(context, isMobile),
            SizedBox(height: AppDesignSystem.spaceMD),
            _buildLoadingGrid(context, isMobile),
          ],
        ),
      );
    }

    return Container(
      margin: EdgeInsets.symmetric(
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
          // Header
          _buildHeader(context, isMobile),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Recommendations grid
          _buildRecommendationsGrid(context, recommendedProducts, isMobile),
        ],
      ),
    );
  }

  List<dynamic> _getFallbackRecommendations(List<dynamic> products) {
    if (products.isEmpty) return [];

    // Create recommendations based on different criteria
    final highRated = products.where((p) => (p.rating ?? 0) >= 4.5).toList();

    final popular = products.where((p) => (p.numReviews ?? 0) >= 20).toList();

    final recent =
        products
            .take(10)
            .toList(); // Assuming newer products are at the beginning

    // Combine and deduplicate
    final recommended = <dynamic>{};
    recommended.addAll(highRated.take(4));
    recommended.addAll(popular.take(4));
    recommended.addAll(recent.take(4));

    return recommended.take(8).toList();
  }

  Widget _buildLoadingGrid(BuildContext context, bool isMobile) {
    final crossAxisCount = isMobile ? 2 : 4;
    final spacing = AppDesignSystem.spaceMD;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: 0.75,
      ),
      itemCount: 8, // Show 8 loading placeholders
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(
              color: AppDesignSystem.outline.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceVariant,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDesignSystem.radiusMD),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 12,
                        width: double.infinity,
                        color: AppDesignSystem.surfaceVariant,
                      ),
                      SizedBox(height: AppDesignSystem.spaceXS),
                      Container(
                        height: 10,
                        width: 60,
                        color: AppDesignSystem.surfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.tertiary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusSM,
                      ),
                    ),
                    child: Icon(
                      Icons.recommend,
                      size: 16,
                      color: AppDesignSystem.tertiary,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'RECOMMENDED FOR YOU',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.tertiary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                'Curated picks based on your interests',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        // View all button
        TextButton(
          onPressed: () => context.go('/products/recommended'),
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceMD,
              vertical: AppDesignSystem.spaceSM,
            ),
          ),
          child: Text(
            'View All',
            style: AppDesignSystem.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppDesignSystem.tertiary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationsGrid(
    BuildContext context,
    List<dynamic> products,
    bool isMobile,
  ) {
    final crossAxisCount = isMobile ? 2 : 4;
    final spacing = AppDesignSystem.spaceMD;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: 0.75,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        return _buildProductCard(context, products[index], isMobile);
      },
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    dynamic product,
    bool isMobile,
  ) {
    // Handle both Product model and dynamic product objects
    final imageUrl =
        product.images != null && product.images.isNotEmpty
            ? product.images[0]
            : (product.images?.isNotEmpty == true ? product.images[0] : null);
    final rating = product.rating ?? 0.0;
    final numReviews = product.numReviews ?? 0;
    final price = product.price ?? 0.0;
    final discount = product.discount ?? 0;
    final productName = product.name ?? '';
    final productId = product.id;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          try {
            if (productId != null) {
              context.go('/product/$productId');
            }
          } catch (e, stack) {
            LoggerService.logError(
              'RecommendationsSection: Error navigating to product',
              error: e,
              stackTrace: stack,
            );
          }
        },
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        child: Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(
              color: AppDesignSystem.outline.withValues(alpha: 0.1),
            ),
            boxShadow: AppDesignSystem.shadowXS,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image with recommendation badge
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppDesignSystem.radiusMD),
                        ),
                        image:
                            imageUrl != null
                                ? DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover,
                                )
                                : null,
                        color:
                            imageUrl == null
                                ? AppDesignSystem.surfaceVariant
                                : null,
                      ),
                      child:
                          imageUrl == null
                              ? Icon(
                                Icons.image_not_supported,
                                color: AppDesignSystem.onSurfaceVariant,
                              )
                              : null,
                    ),

                    // Recommendation badge
                    Positioned(
                      top: AppDesignSystem.spaceXS,
                      left: AppDesignSystem.spaceXS,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceXS,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.tertiary,
                          borderRadius: BorderRadius.circular(
                            AppDesignSystem.radiusSM,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.thumb_up,
                              size: 12,
                              color: AppDesignSystem.onPrimary,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Recommended',
                              style: AppDesignSystem.bodySmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppDesignSystem.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Discount badge if applicable
                    if (discount > 0)
                      Positioned(
                        top: AppDesignSystem.spaceXS,
                        right: AppDesignSystem.spaceXS,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppDesignSystem.spaceXS,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.error,
                            borderRadius: BorderRadius.circular(
                              AppDesignSystem.radiusSM,
                            ),
                          ),
                          child: Text(
                            '-${discount.toInt()}%',
                            style: AppDesignSystem.bodySmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.onError,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Product details
              Expanded(
                flex: 2,
                child: Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product name
                      Text(
                        productName,
                        style: AppDesignSystem.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppDesignSystem.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      SizedBox(height: AppDesignSystem.spaceXS),

                      // Rating
                      Row(
                        children: [
                          ...List.generate(5, (index) {
                            return Icon(
                              index < rating.floor()
                                  ? Icons.star
                                  : index < rating
                                  ? Icons.star_half
                                  : Icons.star_border,
                              size: 12,
                              color: AppDesignSystem.warning,
                            );
                          }),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Text(
                            '${rating.toStringAsFixed(1)} ($numReviews)',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: AppDesignSystem.spaceXS),

                      // Price
                      Text(
                        '\$${price.toStringAsFixed(2)}',
                        style: AppDesignSystem.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppDesignSystem.primary,
                        ),
                      ),

                      // Recommendation reason
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: AppDesignSystem.spaceXS,
                          ),
                          child: Text(
                            _getRecommendationReason(product),
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.tertiary,
                              fontStyle: FontStyle.italic,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getRecommendationReason(dynamic product) {
    final rating = product.rating ?? 0;
    final numReviews = product.numReviews ?? 0;

    if (rating >= 4.8 && numReviews >= 50) {
      return 'Highly rated by customers';
    } else if (rating >= 4.5) {
      return 'Popular choice';
    } else if (numReviews >= 20) {
      return 'Trending now';
    } else {
      return 'New arrival';
    }
  }
}
