import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';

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
              ? SkeletonLoading.productGrid(
                  crossAxisCount: _getOptimalColumnCount(context),
                  aspectRatio: 0.48,
                )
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
              : SingleChildScrollView(
                  child: ProductGrid(
                    products: productState.products,
                    isLoading: false,
                    heroTagPrefix: 'product_list_${productType}',
                  ),
                ),
    );
  }
}

