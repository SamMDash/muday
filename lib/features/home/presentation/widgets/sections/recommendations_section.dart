import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/shared/widgets/product_section.dart';
import 'package:zemen/features/cart/services/recommendations_service.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// Shows products returned by the popularity/recommendation service.
class RecommendationsSection extends ConsumerStatefulWidget {
  const RecommendationsSection({super.key});

  @override
  ConsumerState<RecommendationsSection> createState() =>
      _RecommendationsSectionState();
}

class _RecommendationsSectionState
    extends ConsumerState<RecommendationsSection> {
  List<Product> _recommendedProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    try {
      final service = ref.read(recommendationsServiceProvider);
      final products = await service.getRecommendationsForCart([]);
      if (!mounted) return;
      setState(() {
        _recommendedProducts = products;
        _isLoading = false;
      });
    } catch (error) {
      LoggerService.logError('Failed to load popular products', error: error);
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_recommendedProducts.isEmpty && !_isLoading) {
      return const SizedBox.shrink();
    }

    final isMobile = AppDesignSystem.isMobile(context);
    final horizontalMargin = AppDesignSystem.getResponsiveValue(
      context,
      mobile: AppDesignSystem.spaceLG,
      tablet: AppDesignSystem.spaceXL,
      desktop: AppDesignSystem.space2XL,
    );

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: horizontalMargin,
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, isMobile),
          const SizedBox(height: AppDesignSystem.spaceMD),
          ProductSection(
            products: _recommendedProducts,
            isLoading: _isLoading,
            heroTagPrefix: 'recommended_home',
            maxItems: _recommendedProducts.length,
            emptyMessage: 'No popular products available',
          ),
        ],
      ),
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
                    padding: const EdgeInsets.all(AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.10),
                      borderRadius:
                          BorderRadius.circular(AppDesignSystem.radiusSM),
                    ),
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      size: 16,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                  const SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'POPULAR PICKS',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.primary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                'A selection of popular products to explore',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.go('/products'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceMD,
              vertical: AppDesignSystem.spaceSM,
            ),
          ),
          child: Text(
            'View all',
            style: AppDesignSystem.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppDesignSystem.primary,
            ),
          ),
        ),
      ],
    );
  }
}
