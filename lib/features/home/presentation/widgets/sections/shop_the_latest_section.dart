import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/widgets/buttons/load_more_button.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import '../../../../../core/design/app_design_system.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

/// Displays the "Shop the Latest" section on the home screen with products
///
/// Uses the reusable ProductGrid component to render the actual product grid
class ShopTheLatestSection extends ConsumerStatefulWidget {
  final VoidCallback onLoadMore;
  final bool isLoadingMore;
  final GlobalKey? sectionKey; // Added to track section position

  // Static cache to prevent duplicate keys
  static final Map<String, GlobalKey> _keyCache = {};

  // Factory to get a unique key based on filters - ensures consistent keys across rebuilds
  static GlobalKey getSectionKey(String identifier) {
    if (!_keyCache.containsKey(identifier)) {
      _keyCache[identifier] = GlobalKey();
    }
    return _keyCache[identifier]!;
  }

  const ShopTheLatestSection({
    super.key,
    required this.onLoadMore,
    required this.isLoadingMore,
    this.sectionKey,
  });

  @override
  ShopTheLatestSectionState createState() => ShopTheLatestSectionState();
}

class ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection> {
  @override
  void initState() {
    super.initState();

    // Use Future.microtask to safely fetch products after the current build cycle
    // This prevents the "provider update during build" error
    Future.microtask(() {
      if (mounted) {
        ref.read(productProvider.notifier).fetchProducts();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Section title widget extracted for clarity and reusability
  Widget _buildSectionTitle(
    BuildContext context,
    bool isMobile,
    List<dynamic> products,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getHomeContentInset(context),
        vertical: isMobile ? AppDesignSystem.spaceSM : AppDesignSystem.spaceMD,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Shop the Latest',
            style: (isMobile
                    ? AppDesignSystem.headlineMedium
                    : AppDesignSystem.headlineSmall)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          TextButton(
            onPressed: () {
              SectionNavigator.navigateToSection(
                context,
                title: "Shop the Latest",
                products: products,
                createCartItemCallback: ProductGrid.createDefaultCartItem,
              );
            },
            child: Row(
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

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);

    return FutureBuilder<List<dynamic>?>(
      future: DataPreloader.getPreloadedTopProducts(),
      builder: (context, cachedSnapshot) {
        final cachedProducts = cachedSnapshot.data ?? [];

        // Prefer live provider products so "Load more" appends into the
        // visible list. Fall back to cached preloaded products only when
        // provider has no products yet.
        final displayProducts = productState.products.isNotEmpty
          ? productState.products
          : (cachedProducts.isNotEmpty ? cachedProducts : []);
        final isLoading = productState.isLoading && productState.products.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title section with "Shop the Latest" and "See All" button
            _buildSectionTitle(context, isMobile, displayProducts),

            SizedBox(height: AppDesignSystem.spaceSM),

            // Show skeleton loading if no cached data and still loading
            if (isLoading)
              SkeletonLoading.productGrid()
            else
              // Product grid - using RepaintBoundary for better performance
              RepaintBoundary(
                child: ProductGrid(
                  products: displayProducts,
                  padding: AppDesignSystem.getHomeContentPadding(context),
                  isLoading:
                      false, // Don't show loading state since we have cached data
                  createCartItemCallback: ProductGrid.createDefaultCartItem,
                  heroTagPrefix: 'shop_latest',
                ),
              ),

            SizedBox(height: AppDesignSystem.spaceLG),

            // Load more button
            Center(
              child: LoadMoreButton(
                  isLoading: widget.isLoadingMore,
                  hasMore: productState.hasMore,
                  onPressed: widget.onLoadMore,
              ),
            ),

            SizedBox(height: AppDesignSystem.space2XL),
          ],
        );
      },
    );
  }
}
