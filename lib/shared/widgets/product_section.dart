import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/home/presentation/widgets/buttons/load_more_button.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

/// Central product section widget — import and use wherever a product grid is needed.
///
/// Handles loading skeletons, error states, empty states, and consistent
/// ProductGrid rendering (RepaintBoundary, heroTagPrefix, cartItemCallback).
///
/// **Usage — async (Future-based):**
/// ```dart
/// ProductSection(
///   futureProducts: DataPreloader.getPreloadedTopProducts(),
///   heroTagPrefix: 'shop_latest',
///   title: 'Shop the Latest',
///   onSeeAll: () => SectionNavigator.navigateToSection(context, ...),
///   onLoadMore: _handleLoadMore,
///   isLoadingMore: state.isLoadingMore,
/// )
/// ```
///
/// **Usage — sync (list already available):**
/// ```dart
/// ProductSection(
///   products: searchResults,
///   isLoading: isSearching,
///   heroTagPrefix: 'search',
///   emptyMessage: 'No results for "$query"',
/// )
/// ```
class ProductSection extends ConsumerWidget {
  /// Async data source. Drives a [FutureBuilder] internally. Provide either
  /// this or [products], not both.
  final Future<List<dynamic>>? futureProducts;

  /// Synchronous data source. Use when products are already in memory.
  final List<dynamic>? products;

  /// Loading state for sync mode. When `true`, shows the skeleton grid.
  final bool isLoading;

  /// Optional title shown above the grid. Shows "See All" arrow when
  /// [onSeeAll] is also provided.
  final String? title;

  /// Callback for the "See All" button. Only visible when [title] is set.
  final VoidCallback? onSeeAll;

  /// Hero tag prefix passed to [ProductGrid] for shared-element transitions.
  final String heroTagPrefix;

  /// Converts a product into a [CartItem]. Falls back to
  /// [ProductGrid.createDefaultCartItem] when not provided.
  final CartItem Function(dynamic)? createCartItemCallback;

  /// Maximum number of products to render. Passes through to [ProductGrid].
  final int? maxItems;

  /// Optional callback invoked when a favorite item should be removed.
  /// Passed through to [ProductGrid] for wishlist-like screens.
  final Function(dynamic)? onRemoveFavorite;

  /// Optional callback invoked when a restricted action should be gated.
  final VoidCallback? onRestrictedTap;

  /// Callback for the "Load More" button. Button is hidden when `null`.
  final VoidCallback? onLoadMore;

  /// Whether a load-more operation is currently running.
  final bool isLoadingMore;

  /// Message shown in the empty state. Defaults to `'No products found'`.
  final String? emptyMessage;

  const ProductSection({
    super.key,
    this.futureProducts,
    this.products,
    this.isLoading = false,
    this.title,
    this.onSeeAll,
    required this.heroTagPrefix,
    this.createCartItemCallback,
    this.maxItems,
    this.onRemoveFavorite,
    this.onRestrictedTap,
    this.onLoadMore,
    this.isLoadingMore = false,
    this.emptyMessage,
  }) : assert(
         futureProducts != null || products != null,
         'ProductSection: provide either futureProducts or products.',
       );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (futureProducts != null) {
      return FutureBuilder<List<dynamic>?>(
        future: futureProducts,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLayout(context, null, loading: true);
          }
          if (snapshot.hasError) {
            return _buildErrorState();
          }
          return _buildLayout(context, snapshot.data ?? []);
        },
      );
    }

    if (isLoading) {
      return _buildLayout(context, null, loading: true);
    }

    return _buildLayout(context, products ?? []);
  }

  // ---------------------------------------------------------------------------
  // Layout builder
  // ---------------------------------------------------------------------------

  Widget _buildLayout(
    BuildContext context,
    List<dynamic>? data, {
    bool loading = false,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);
    // Mirror ProductGrid's responsive column logic exactly
    final crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header (title + optional "See All")
        if (title != null) ...[
          _buildSectionHeader(context, isMobile, data ?? []),
          SizedBox(height: AppDesignSystem.spaceSM),
        ],

        // Product grid or skeleton or empty state — skeleton matches grid exactly
        if (loading)
          SkeletonLoading.productGrid(
            crossAxisCount: crossAxisCount,
            aspectRatio: 0.48,
          )
        else if (data != null && data.isEmpty)
          _buildEmptyState()
        else
          RepaintBoundary(
            child: ProductGrid(
              products: data ?? [],
              isLoading: false,
              heroTagPrefix: heroTagPrefix,
              createCartItemCallback:
                  createCartItemCallback ?? ProductGrid.createDefaultCartItem,
              maxItems: maxItems,
              onRemoveFavorite: onRemoveFavorite,
              onRestrictedTap: onRestrictedTap,
            ),
          ),

        // Load more button
        if (onLoadMore != null && !loading) ...[
          SizedBox(height: AppDesignSystem.spaceLG),
          Center(
            child: LoadMoreButton(
              isLoading: isLoadingMore,
              onPressed: onLoadMore,
            ),
          ),
          SizedBox(height: AppDesignSystem.space2XL),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section header
  // ---------------------------------------------------------------------------

  Widget _buildSectionHeader(
    BuildContext context,
    bool isMobile,
    List<dynamic> data,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 0.0 : AppDesignSystem.spaceXL,
        vertical: isMobile ? AppDesignSystem.spaceSM : AppDesignSystem.spaceMD,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title!,
              style: (isMobile
                      ? AppDesignSystem.headlineMedium
                      : AppDesignSystem.headlineSmall)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See All',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Icon(
                    Icons.arrow_forward,
                    size: AppDesignSystem.iconSizeSM,
                    color: AppDesignSystem.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Empty / error states
  // ---------------------------------------------------------------------------

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppDesignSystem.space2XL,
          horizontal: AppDesignSystem.spaceXL,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(AppDesignSystem.spaceXL),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                border: Border.all(
                  color: Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: AppDesignSystem.warmGold,
                    ),
                  ),
                  const SizedBox(height: AppDesignSystem.spaceLG),
                  Text(
                    emptyMessage ?? 'No products found',
                    style: AppDesignSystem.titleMedium.copyWith(
                      color: AppDesignSystem.warmBrown,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDesignSystem.spaceSM),
                  Text(
                    'We couldn\'t find any items matching your criteria. Try adjusting your filters or search terms.',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG),
        child: Text(
          'Failed to load products',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.error,
          ),
        ),
      ),
    );
  }
}
