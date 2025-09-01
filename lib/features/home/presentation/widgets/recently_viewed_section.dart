import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/providers/recently_viewed_provider.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/core/utils/smooth_navigation.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';

/// Widget to display recently viewed products in an attractive horizontal scroll
class RecentlyViewedSection extends ConsumerWidget {
  final Function(Product) createCartItemCallback;

  const RecentlyViewedSection({
    super.key,
    required this.createCartItemCallback,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentlyViewedState = ref.watch(recentlyViewedProvider);
    
    if (recentlyViewedState.isLoading) {
      return _buildLoadingState();
    }

    if (recentlyViewedState.products.isEmpty) {
      return const SizedBox.shrink(); // Don't show section if no recently viewed products
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recently Viewed',
                      style: AppDesignSystem.headlineMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Continue where you left off',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _clearRecentlyViewed(context, ref),
                  icon: const Icon(Icons.clear_all, size: 18),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppDesignSystem.spaceMD),
          
          // Horizontal Product List
          SizedBox(
            height: 280, // Fixed height for cards
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
              itemCount: recentlyViewedState.products.length,
              itemBuilder: (context, index) {
                final product = recentlyViewedState.products[index];
                return _buildProductCard(context, product, ref);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Product product, WidgetRef ref) {
    return Container(
      width: 160, // Fixed width for consistency
      margin: const EdgeInsets.only(right: AppDesignSystem.spaceMD),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToProductDetail(context, product),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                Expanded(
                  flex: 3,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppDesignSystem.radiusMD),
                      topRight: Radius.circular(AppDesignSystem.radiusMD),
                    ),
                    child: product.images.isNotEmpty
                        ? Image.network(
                            product.images[0],
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => 
                              _buildImagePlaceholder(),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                color: AppDesignSystem.surfaceVariant,
                                child: const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              );
                            },
                          )
                        : _buildImagePlaceholder(),
                  ),
                ),
                
                // Product Details
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(AppDesignSystem.spaceSM),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Product Name
                        Text(
                          product.name,
                          style: AppDesignSystem.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        const SizedBox(height: 4),
                        
                        // Price and Quick Actions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '\$${product.price.toStringAsFixed(2)}',
                                style: AppDesignSystem.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppDesignSystem.primary,
                                ),
                              ),
                            ),
                            // Quick Add to Cart
                            InkWell(
                              onTap: () => _addToCart(context, product, ref),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.primary,
                                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                                ),
                                child: const Icon(
                                  Icons.add_shopping_cart,
                                  size: 16,
                                  color: AppDesignSystem.onPrimary,
                                ),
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
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 32,
          color: AppDesignSystem.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 150,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 120,
                      height: 14,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 60,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppDesignSystem.spaceMD),
          
          // Horizontal Skeleton List
          SizedBox(
            height: 280,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
              itemCount: 4,
              itemBuilder: (context, index) => Container(
                width: 160,
                margin: const EdgeInsets.only(right: AppDesignSystem.spaceMD),
                child: SkeletonLoading.productCard(
                  width: 160,
                  height: 280,
                  borderRadius: AppDesignSystem.radiusMD,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToProductDetail(BuildContext context, Product product) {
    SmoothNavigation.pushHero(
      context,
      ProductDetailScreen(
        productId: product.id,
        heroTag: 'recently_viewed_${product.id}',
      ),
    );
  }

  void _addToCart(BuildContext context, Product product, WidgetRef ref) {
    try {
      final cartItem = createCartItemCallback(product);
      ref.read(cartProviderNotifier.notifier).addToCart(cartItem);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} added to cart'),
          backgroundColor: AppDesignSystem.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          ),
          action: SnackBarAction(
            label: 'View Cart',
            textColor: Colors.white,
            onPressed: () {
              // Navigate to cart
            },
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to add item to cart'),
          backgroundColor: AppDesignSystem.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          ),
        ),
      );
    }
  }

  void _clearRecentlyViewed(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Recently Viewed'),
        content: const Text(
          'Are you sure you want to clear all recently viewed products? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(recentlyViewedProvider.notifier).clearRecentlyViewed();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Recently viewed products cleared'),
                  backgroundColor: AppDesignSystem.success,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.error,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}