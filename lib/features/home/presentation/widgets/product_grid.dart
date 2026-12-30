import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/widgets/add_to_cart_sheet.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';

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
  final Function(dynamic)?
  onRemoveFavorite; // Custom remove callback for wishlist
  final VoidCallback? onRestrictedTap;
  final bool showSellerInfo;
  final ValueChanged<dynamic>? onProductTap;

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
  /// [onRemoveFavorite] - Optional custom callback for removing from wishlist (e.g., with undo support)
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
    this.onRemoveFavorite,
    this.onRestrictedTap,
    this.showSellerInfo = false,
    this.onProductTap,
  });

  static List<String> _extractColors(dynamic product) {
    if (product is CartItem) return product.color;
    if (product is Product) return const <String>[];

    final dynamic dynamicProduct = product;

    try {
      final dynamic variantColors = dynamicProduct.variantColors;
      if (variantColors is List) {
        return variantColors.map((e) => e.toString()).toList();
      }
    } catch (_) {}

    try {
      final dynamic color = dynamicProduct.color;
      if (color is List) {
        return color.map((e) => e.toString()).toList();
      }
    } catch (_) {}

    try {
      final dynamic colors = dynamicProduct.colors;
      if (colors is List) {
        return colors.map((e) => e.toString()).toList();
      }
    } catch (_) {}

    return const [];
  }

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
      color: _extractColors(product),
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      manufacturer: product.manufacturer,
      discount: product.discount ?? 0.0,
      isNew: product.isNew ?? false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistState = ref.watch(wishlistProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);

    // Calculate available space accounting for padding
    final isLargeDesktop = screenWidth > 1400; // Large desktop/PC

    // For large desktop screens, use a different carousel-style layout
    if (isLargeDesktop) {
      return _buildDesktopCarouselLayout(
        context,
        ref,
        wishlistState,
        screenWidth,
        screenHeight,
      );
    }

    // Standard grid layout for mobile/tablet/regular desktop
    return _buildStandardGridLayout(
      context,
      ref,
      wishlistState,
      screenWidth,
      screenHeight,
      isMobile,
      isTablet,
    );
  }

  /// Build a carousel-style layout optimized for large desktop screens
  Widget _buildDesktopCarouselLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic wishlistState,
    double screenWidth,
    double screenHeight,
  ) {
    const cardsPerRow = 4; // Show 4 products across
    const cardAspectRatio = 0.65; // Taller cards for better readability

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final itemCount = products.length;

    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 3.0),
      child: GridView.builder(
        shrinkWrap: true,
        physics: physics ?? const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cardsPerRow,
          childAspectRatio: cardAspectRatio, // More vertical space for content
          crossAxisSpacing: 12.0, // Better spacing between cards
          mainAxisSpacing: 12.0, // Better spacing between rows
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          final product = products[index];
          final isInWishlist = wishlistState.isInWishlist(product.id);
          final heroTag =
              '${heroTagPrefix ?? "grid"}_product_${product.id}_$index';

          final bool isCartItem = product is CartItem;
          final bool isNewItem =
              isCartItem ? product.isNew : product.isNewArrival;

          return ProductCard(
            key: ValueKey('product_${product.id}_$index'),
            id: product.id,
            name: product.name,
            description: product.description ?? '',
            price: product.price,
            imageUrl: product.images.isNotEmpty ? product.images[0] : '',
            category: product.category ?? '',
            images: product.images ?? [],
            brand: product.brand ?? '',
            countInStock: product.countInStock ?? 0,
            rating: product.rating ?? 0.0,
            numReviews: product.numReviews ?? 0,
            manufacturer: product.manufacturer,
            product: product is Product ? product : null,
            showSellerInfo: showSellerInfo,
            discount: product.discount ?? 0.0,
            isNew: isNewItem,
            isFavorite: isInWishlist,
            heroTag: heroTag,
            onPress: () {
              if (onProductTap != null) {
                onProductTap!(product);
                return;
              }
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

              if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                await showRegistrationFeeModalSheet(context);
                return;
              }

              if (isInWishlist) {
                if (onRemoveFavorite != null) {
                  onRemoveFavorite!(product);
                } else {
                  wishlistNotifier.removeFromWishlist(product.id);
                  AppSnackBar.show(
                    context,
                    message: 'Removed from wishlist',
                  );
                }
              } else {
                final cartItem =
                    createCartItemCallback != null
                        ? createCartItemCallback!(product)
                        : ProductGrid.createDefaultCartItem(product);
                wishlistNotifier.addToWishlist(cartItem);

                if (!authState.isAuthenticated) {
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
              final authState = ref.read(authServiceProvider);
              if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                showRegistrationFeeModalSheet(context);
                return;
              }

              if (onRestrictedTap != null) {
                onRestrictedTap!.call();
                return;
              }
              AddToCartBottomSheet.show(
                context,
                product,
                currency: product.currency,
              );
            },
          );
        },
      ),
    );
  }

  /// Build the standard grid layout for mobile/tablet/regular desktop
  Widget _buildStandardGridLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic wishlistState,
    double screenWidth,
    double screenHeight,
    bool isMobile,
    bool isTablet,
  ) {
    // Determine cross axis count based on screen size
    final crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);

    // Determine final item count
    final itemCount =
        maxItems != null && products.length > maxItems!
            ? maxItems!
            : products.length;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Use Row-based layout (same as Shop the Latest) to avoid unwanted spacing
    return Padding(
      padding:
          padding ?? AppDesignSystem.getResponsivePadding(context),
      child: Column(
        children: List.generate((itemCount / crossAxisCount).ceil(), (
          rowIndex,
        ) {
          final startIndex = rowIndex * crossAxisCount;
          final endIndex =
              (startIndex + crossAxisCount) > itemCount
                  ? itemCount
                  : (startIndex + crossAxisCount);
          final rowProducts = products.sublist(startIndex, endIndex);

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(crossAxisCount, (colIndex) {
              if (colIndex >= rowProducts.length) {
                return Expanded(child: SizedBox());
              }

              final product = rowProducts[colIndex];
              final isInWishlist = wishlistState.isInWishlist(product.id);
              final heroTag =
                  '${heroTagPrefix ?? "grid"}_product_${rowIndex}_$colIndex';

              final bool isCartItem = product is CartItem;
              final bool isNewItem =
                  isCartItem ? product.isNew : product.isNewArrival;

              return Expanded(
                child: ProductCard(
                  key: ValueKey('product_${product.id}_${rowIndex}_$colIndex'),
                  id: product.id,
                  name: product.name,
                  description: product.description ?? '',
                  price: product.price,
                  imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                  category: product.category ?? '',
                  images: product.images ?? [],
                  brand: product.brand ?? '',
                  countInStock: product.countInStock ?? 0,
                  rating: product.rating ?? 0.0,
                  numReviews: product.numReviews ?? 0,
                  manufacturer: product.manufacturer,
                  product: product is Product ? product : null,
                  showSellerInfo: showSellerInfo,
                  discount: product.discount ?? 0.0,
                  isNew: isNewItem,
                  isFavorite: isInWishlist,
                  heroTag: heroTag,
                  onPress: () {
                    if (onProductTap != null) {
                      onProductTap!(product);
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) =>
                                ProductDetailScreen(productId: product.id),
                      ),
                    );
                  },
                  onFavorite: () async {
                    final wishlistNotifier = ref.read(
                      wishlistProvider.notifier,
                    );
                    final authState = ref.read(authServiceProvider);

                    if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                      await showRegistrationFeeModalSheet(context);
                      return;
                    }

                    if (isInWishlist) {
                      if (onRemoveFavorite != null) {
                        onRemoveFavorite!(product);
                      } else {
                        wishlistNotifier.removeFromWishlist(product.id);
                        AppSnackBar.show(
                          context,
                          message: 'Removed from wishlist',
                        );
                      }
                    } else {
                      final cartItem =
                          createCartItemCallback != null
                              ? createCartItemCallback!(product)
                              : ProductGrid.createDefaultCartItem(product);
                      wishlistNotifier.addToWishlist(cartItem);

                      if (!authState.isAuthenticated) {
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
                    final authState = ref.read(authServiceProvider);
                    if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                      showRegistrationFeeModalSheet(context);
                      return;
                    }

                    if (onRestrictedTap != null) {
                      onRestrictedTap!.call();
                      return;
                    }
                    AddToCartBottomSheet.show(
                      context,
                      product,
                      currency: product.currency,
                    );
                  },
                ),
              );
            }),
          );
        }),
      ),
    );
  }
}
