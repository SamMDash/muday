import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/cart/services/recommendations_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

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
            SkeletonLoading.productGrid(),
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

          // Recommendations grid using standard ProductGrid
          ProductGrid(
            products: recommendedProducts,
            isLoading: false,
            createCartItemCallback: ProductGrid.createDefaultCartItem,
            heroTagPrefix: 'recommendations',
          ),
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


}
