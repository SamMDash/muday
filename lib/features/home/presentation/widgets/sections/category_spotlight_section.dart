import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/error_boundary_image.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

/// CategorySpotlightSection displays featured categories with hero products
class CategorySpotlightSection extends ConsumerWidget {
  final List<dynamic>? products;
  final String? activePrimaryCategory;

  const CategorySpotlightSection({
    super.key,
    this.products,
    this.activePrimaryCategory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<dynamic>?>(
      future: DataPreloader.getPreloadedTopProducts(),
      builder: (context, cachedSnapshot) {
        final cachedProducts = cachedSnapshot.data ?? [];
        final productState = ref.watch(productProvider);

        // Use cached products if available, otherwise use fresh products
        final sourceProducts =
            products ??
            (cachedProducts.isNotEmpty ? cachedProducts : productState.products);
        final displayProducts = sourceProducts;
        final categories = _getFeaturedCategories(displayProducts);

        // Show skeleton loaders while loading
        if (categories.isEmpty && displayProducts.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceLG,
              vertical: AppDesignSystem.spaceMD,
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: 4,
              itemBuilder: (context, index) => SkeletonLoading.productCard(),
            ),
          );
        }

        if (categories.isEmpty) {
          return const SizedBox.shrink();
        }

        final isMobile = AppDesignSystem.isMobile(context);

        return Container(
          margin: EdgeInsets.only(
            left: AppDesignSystem.getResponsiveValue(
              context,
              mobile: AppDesignSystem.spaceLG,
              tablet: AppDesignSystem.spaceXL,
              desktop: AppDesignSystem.space2XL,
            ),
            right: AppDesignSystem.getResponsiveValue(
              context,
              mobile: AppDesignSystem.spaceLG,
              tablet: AppDesignSystem.spaceXL,
              desktop: AppDesignSystem.space2XL,
            ),
            top: 0, // Remove top margin
            bottom: 0, // Remove bottom margin
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(context, isMobile, activePrimaryCategory),

              SizedBox(height: AppDesignSystem.spaceMD),

              // Categories grid
              _buildCategoriesGrid(context, categories, isMobile),
            ],
          ),
        );
      },
    );
  }

  List<Map<String, dynamic>> _getFeaturedCategories(List<dynamic> products) {
    final categoryGroups = <String, List<dynamic>>{};

    // Group products by category
    for (final product in products) {
      final category = (product.category ?? 'Other').toString();
      categoryGroups.putIfAbsent(category, () => []).add(product);
    }

    // Create spotlight categories with hero products using real categories in the dataset
    final spotlights = <Map<String, dynamic>>[];
    final sortedCategories = categoryGroups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    for (final entry in sortedCategories) {
      final categoryName = entry.key;
      final categoryProducts = entry.value;
      if (categoryProducts.isEmpty) continue;

      categoryProducts.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      final heroProduct = categoryProducts.first;

      final categoryKey = categoryName.toLowerCase();
      IconData icon = Icons.category;
      Color color = AppDesignSystem.primary;
      if (categoryKey.contains('habesha') || categoryKey.contains('kemis')) {
        icon = Icons.checkroom;
        color = AppDesignSystem.primary;
      } else if (categoryKey.contains('chiffon')) {
        icon = Icons.style;
        color = AppDesignSystem.secondary;
      } else if (categoryKey.contains('leather')) {
        icon = Icons.business_center;
        color = AppDesignSystem.tertiary;
      } else if (categoryKey.contains('jewell') || categoryKey.contains('jewel') || categoryKey.contains('jewelry')) {
        icon = Icons.diamond;
        color = AppDesignSystem.warning;
      }

      spotlights.add({
        'name': categoryName,
        'icon': icon,
        'color': color,
        'heroProduct': heroProduct,
        'productCount': categoryProducts.length,
      });
    }

    return spotlights.take(4).toList();
  }

  Widget _buildHeader(
    BuildContext context,
    bool isMobile,
    String? activePrimaryCategory,
  ) {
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
                      color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusSM,
                      ),
                    ),
                    child: Icon(
                      Icons.category,
                      size: 16,
                      color: AppDesignSystem.warmBrown,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'SHOP BY CATEGORY',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.warmBrown,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                activePrimaryCategory != null
                    ? 'Top picks for $activePrimaryCategory'
                    : 'Explore our curated collections',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        // View all button
        TextButton(
          onPressed: () => context.go('/categories'),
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
              color: AppDesignSystem.warmBrown,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesGrid(
    BuildContext context,
    List<Map<String, dynamic>> categories,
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
        childAspectRatio: 0.8,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        return _buildCategoryCard(context, categories[index], isMobile);
      },
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    Map<String, dynamic> category,
    bool isMobile,
  ) {
    final name = category['name'] as String;
    final icon = category['icon'] as IconData;
    // Note: color extracted but currently unused in UI
    final heroProduct = category['heroProduct'];
    final productCount = category['productCount'] as int;
    final imageUrl =
        heroProduct?.images?.isNotEmpty == true ? (heroProduct.images[0] as String) : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          try {
            context.go('/products/category/$name');
          } catch (e, stack) {
            LoggerService.logError(
              'CategorySpotlightSection: Error navigating to category',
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
              color: AppDesignSystem.warmBeigeLight.withValues(alpha: 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category image with overlay
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    // Use error boundary image for graceful fallback
                    if (imageUrl != null && imageUrl.isNotEmpty)
                      ErrorBoundaryImage(
                        imageUrl: normalizeImageUrlForDisplay(imageUrl),
                        fit: BoxFit.cover,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppDesignSystem.radiusMD),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppDesignSystem.radiusMD),
                          ),
                          color: AppDesignSystem.surfaceVariant,
                        ),
                        child: Center(
                          child: Icon(
                            icon,
                            size: 48,
                            color: AppDesignSystem.onSurfaceVariant
                                .withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppDesignSystem.radiusMD),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.3),
                          ],
                        ),
                      ),
                    ),

                    // Category icon and name overlay
                    Positioned(
                      bottom: AppDesignSystem.spaceSM,
                      left: AppDesignSystem.spaceSM,
                      right: AppDesignSystem.spaceSM,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.warmGold.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              icon,
                              size: 20,
                              color: AppDesignSystem.onSurface,
                            ),
                          ),
                          SizedBox(height: AppDesignSystem.spaceXS),
                          Text(
                            name,
                            style: AppDesignSystem.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.onPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Category details
              Expanded(
                flex: 1,
                child: Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$productCount products',
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),

                      SizedBox(height: AppDesignSystem.spaceXS),

                      // Featured product info
                      if (heroProduct != null)
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 12,
                              color: AppDesignSystem.warning,
                            ),
                            SizedBox(width: 2),
                            Text(
                              '${(heroProduct.rating ?? 0).toStringAsFixed(1)}',
                              style: AppDesignSystem.bodySmall.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppDesignSystem.onSurface,
                              ),
                            ),
                          ],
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
}
