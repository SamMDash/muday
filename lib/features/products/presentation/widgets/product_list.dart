import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import '../../../../core/utilities/performance_utility.dart';

class ProductListScreen extends ConsumerWidget {
  final String title;
  final String productType;

  const ProductListScreen({
    super.key,
    required this.title,
    required this.productType,
  });

  /// Calculate optimal column count based on screen size
  int _getOptimalColumnCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width > 1400) return 5;
    if (width > 1000) return 4;
    if (width > 700) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppDesignSystem.background,
        foregroundColor: AppDesignSystem.heading,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      body:
          productState.isLoading
              ? _ProductGridSkeleton(columnCount: _getOptimalColumnCount(context))
              : productState.error != null
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_off_outlined,
                        color: AppDesignSystem.error,
                        size: 48,
                      ),
                      const SizedBox(height: AppDesignSystem.spaceMD),
                      Text(
                        'We couldn\'t load products',
                        style: AppDesignSystem.titleMedium.copyWith(
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      const SizedBox(height: AppDesignSystem.spaceXS),
                      Text(
                        'Check your connection and try again.',
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppDesignSystem.spaceMD),
                      FilledButton.icon(
                        onPressed:
                            () =>
                                ref
                                    .read(productProvider.notifier)
                                    .fetchProducts(),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Retry'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: AppDesignSystem.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              : productState.products.isEmpty
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: AppDesignSystem.onSurfaceSecondary,
                      ),
                      const SizedBox(height: AppDesignSystem.spaceMD),
                      Text(
                        'No products here yet',
                        style: AppDesignSystem.titleMedium.copyWith(
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      const SizedBox(height: AppDesignSystem.spaceXS),
                      Text(
                        'Try another category or check back soon — new items arrive weekly.',
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              : MasonryGridView.count(
                padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                crossAxisCount: _getOptimalColumnCount(context),
                mainAxisSpacing: AppDesignSystem.spaceSM,
                crossAxisSpacing: AppDesignSystem.spaceSM,
                itemCount: productState.products.length,
                cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
                itemBuilder: (context, index) {
                  final product = productState.products[index];

                  // Use RepaintBoundary for better performance
                  return RepaintBoundary(
                    key: ValueKey('product_${product.id}'),
                    child: ProductCard(
                      id: product.id,
                      name: product.name,
                      description: product.description,
                      price: product.price,
                      imageUrl:
                          product.images.isNotEmpty ? product.images[0] : '',
                      category: product.category,
                      images: product.images,
                      brand: product.brand,
                      countInStock: product.countInStock,
                      numReviews: product.numReviews,
                      rating: product.rating,
                      manufacturer: product.manufacturer,
                      product: product,
                      onPress: () {
                        // Navigate to product details
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) =>
                                    ProductDetailScreen(productId: product.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
    );
  }
}

/// Skeleton grid matching the final card layout to avoid layout shift.
class _ProductGridSkeleton extends StatelessWidget {
  final int columnCount;

  const _ProductGridSkeleton({required this.columnCount});

  @override
  Widget build(BuildContext context) {
    return MasonryGridView.count(
      padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
      crossAxisCount: columnCount,
      mainAxisSpacing: AppDesignSystem.spaceSM,
      crossAxisSpacing: AppDesignSystem.spaceSM,
      itemCount: columnCount * 4,
      itemBuilder: (context, index) {
        return Card(
          elevation: 0,
          color: AppDesignSystem.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            side: BorderSide(color: AppDesignSystem.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceContainer,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDesignSystem.radiusMD),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: 0.8,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 14,
                        color: AppDesignSystem.surfaceContainer,
                      ),
                    ),
                    const SizedBox(height: AppDesignSystem.spaceXS),
                    FractionallySizedBox(
                      widthFactor: 0.5,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 14,
                        color: AppDesignSystem.surfaceContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
