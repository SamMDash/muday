import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';

/// A reusable grid component for displaying product cards across the app
///
/// This component handles all aspects of displaying products in a grid including:
/// - Responsive layout based on screen size (mobile, tablet, desktop)
/// - Grid dimensions and card spacing
/// - Card aspect ratio and height calculations
/// - Loading states
/// - Integration with cart and wishlist functionality
/// - Handling product interactions (tapping, favoriting, adding to cart)
class ProductGrid extends ConsumerWidget {
  final List<dynamic> products;
  final bool isLoading;
  final int? maxItems;
  final CartItem Function(dynamic)? createCartItemCallback;
  final double? horizontalPadding;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final String? heroTagPrefix;

  /// Creates a responsive product grid that can be reused across the app
  ///
  /// [products] - The list of product objects to display
  /// [isLoading] - Whether products are currently loading
  /// [maxItems] - Optional maximum number of items to display (calculated automatically if not provided)
  /// [createCartItemCallback] - Optional function to convert a product to a CartItem (uses default if not provided)
  /// [horizontalPadding] - Optional horizontal padding (defaults to 0 on mobile, 24.0 otherwise)
  /// [padding] - Optional custom padding that overrides horizontalPadding if provided
  /// [physics] - ScrollPhysics to use (defaults to NeverScrollableScrollPhysics)
  /// [heroTagPrefix] - Optional prefix for Hero tags to ensure uniqueness across different contexts
  const ProductGrid({
    super.key,
    required this.products,
    required this.isLoading,
    this.maxItems,
    this.createCartItemCallback,
    this.horizontalPadding,
    this.padding,
    this.physics,
    this.heroTagPrefix,
  });

  /// Helper method to create a CartItem from a product
  ///
  /// This is the default implementation that can be used if createCartItemCallback is not provided
  static CartItem createDefaultCartItem(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
      description: product.description,
      category: product.category,
      color: product.colors ?? product.color ?? [],
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material ?? '',
      discount: product.discount ?? 0.0,
      isNew: product.isNew ?? false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistState = ref.watch(wishlistProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth <= 768;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    // Calculate available space accounting for padding
    final availableHeight =
        screenHeight - 300; // Subtract space for other UI elements

    // Determine cross axis count based on screen size
    final crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);

    // Determine max items based on available height
    final maxRows =
        (availableHeight / 400.0)
            .floor(); // Use reasonable default height estimate
    final calculatedMaxItems =
        maxItems ?? (maxRows > 1 ? maxRows * crossAxisCount : products.length);

    // Determine final item count
    final itemCount =
        products.length > calculatedMaxItems
            ? calculatedMaxItems
            : products.length;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Set padding based on provided values or default to responsive padding
    final effectivePadding =
        padding ?? const EdgeInsets.symmetric(horizontal: 4.0);

    return Container(
      padding: effectivePadding,
      child: GridView.builder(
        shrinkWrap: true,
        physics: physics ?? const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: 0.55, // Increased height for content accommodation
          crossAxisSpacing: 3.0,
          mainAxisSpacing: 3.0,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          final product = products[index];
          final isInWishlist = wishlistState.isInWishlist(
            product.id,
          ); // Create unique hero tag for each product in grid
          final heroTag =
              '${heroTagPrefix ?? "grid"}_product_${product.id}_$index';

          // Handle both Product and CartItem objects
          final bool isCartItem = product is CartItem;
          final List<String> colors =
              isCartItem ? product.color : product.colors;
          final bool isNewItem =
              isCartItem ? product.isNew : product.isNewArrival;

          // Add key for better list performance
          return ProductCard(
            key: ValueKey('product_${product.id}_$index'),
            id: product.id,
            name: product.name,
            description: product.description ?? '',
            price: product.price,
            imageUrl: product.images.isNotEmpty ? product.images[0] : '',
            category: product.category ?? '',
            color: colors,
            images: product.images ?? [],
            brand: product.brand ?? '',
            countInStock: product.countInStock ?? 0,
            rating: product.rating ?? 0.0,
            numReviews: product.numReviews ?? 0,
            material: product.material ?? '',
            discount: product.discount ?? 0.0,
            isNew: isNewItem,
            isFavorite: isInWishlist,
            variants: null, // Not essential for wishlist functionality
            heroTag: heroTag,
            onPress: () {
              // Navigate to product detail page
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => ProductDetailScreen(productId: product.id),
                ),
              );
            },
            onFavorite: () async {
              final wishlistNotifier = ref.read(wishlistProvider.notifier);
              final authState = ref.read(authServiceProvider);

              if (isInWishlist) {
                // Remove from wishlist
                wishlistNotifier.removeFromWishlist(product.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Removed from wishlist')),
                );
              } else {
                // Add to wishlist - use provided callback or default
                final cartItem =
                    createCartItemCallback != null
                        ? createCartItemCallback!(product)
                        : ProductGrid.createDefaultCartItem(product);
                wishlistNotifier.addToWishlist(cartItem);

                // Show promotional bottom sheet for guest users
                if (!authState.isAuthenticated) {
                  // Use a slight delay to ensure the action is processed first
                  final navigator = Navigator.of(context);
                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (navigator.mounted) {
                      LoginPromotionalSheet.show(navigator.context);
                    }
                  });
                }
              }
            },
            onAddToCart: () {
              // Add to cart - use provided callback or default
              final cartNotifier = ref.read(cartProviderNotifier.notifier);
              final cartItem =
                  createCartItemCallback != null
                      ? createCartItemCallback!(product)
                      : ProductGrid.createDefaultCartItem(product);
              cartNotifier.addToCart(cartItem);

              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Added to cart')));
            },
          );
        },
      ),
    );
  }
}
