import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/shared/widgets/added_to_bag_sheet.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';

class ProductCard extends StatefulWidget {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> color;
  final List<String> images;
  final String brand;
  final int countInStock;
  final double rating;
  final int numReviews;
  final String material;
  final double? discount;
  final VoidCallback onPress;
  final VoidCallback? onRemove;
  final String imageUrl;
  final String? heroTag;

  const ProductCard({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.color,
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.material,
    this.discount,
    required this.onPress,
    this.onRemove,
    this.heroTag,
    super.key,
  });

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  int selectedColorIndex = 0;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.03,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _mapColorNameToColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'blue':
        return Colors.blue;
      case 'brown':
        return Colors.brown;
      case 'red':
        return Colors.red;
      case 'grey':
        return Colors.grey;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 768;
    final bool hasDiscount = widget.discount != null && widget.discount! > 0;

    // Calculate image height based on screen size
    final imageHeight = isSmallScreen ? 160.0 : 220.0;
    // Define a maximum card height for mobile
    final double maxCardHeight = isSmallScreen ? 330.0 : double.infinity;

    return Consumer(
      builder: (context, ref, child) {
        final wishlistState = ref.watch(wishlistProvider);
        final wishlistNotifier = ref.read(wishlistProvider.notifier);
        final isInWishlist = wishlistState.isInWishlist(widget.id);
        final cartNotifier = ref.read(cartProviderNotifier.notifier);

        return MouseRegion(
          onEnter: (_) {
            setState(() => _isHovered = true);
            _controller.forward();
          },
          onExit: (_) {
            setState(() => _isHovered = false);
            _controller.reverse();
          },
          child: GestureDetector(
            onTap: widget.onPress,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                height: maxCardHeight,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(20), // 0.08 * 255 ~= 20
                      offset: const Offset(0, 4),
                      blurRadius: 10,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Section with Stacked Elements
                      Stack(
                        children: [
                          // Product Image
                          _buildProductImage(imageHeight),

                          // Discount Badge
                          if (hasDiscount)
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${widget.discount!.toStringAsFixed(0)}% OFF',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),

                          // Stock Badge
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: widget.countInStock > 0
                                    ? Colors.green.withAlpha(
                                        204,
                                      ) // 0.8 * 255 ~= 204
                                    : Colors.red.withAlpha(
                                        204,
                                      ), // 0.8 * 255 ~= 204
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                widget.countInStock > 0
                                    ? 'In Stock'
                                    : 'Out of Stock',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),

                          // Quick Action Buttons - only show on hover
                          Positioned(
                            bottom: 8,
                            left: 0,
                            right: 0,
                            child: AnimatedOpacity(
                              opacity: _isHovered ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 200),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Wishlist Button
                                  _buildActionButton(
                                    icon: isInWishlist
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isInWishlist
                                        ? Colors.red
                                        : Colors.white,
                                    onTap: () {
                                      if (isInWishlist) {
                                        wishlistNotifier.removeFromWishlist(
                                          widget.id,
                                        );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Removed from wishlist',
                                            ),
                                          ),
                                        );
                                      } else {
                                        wishlistNotifier.addToWishlist(
                                          _createCartItem(),
                                        );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('Added to wishlist'),
                                          ),
                                        );
                                      }
                                    },
                                  ),

                                  const SizedBox(width: 8),
                                  // Add to Cart Button
                                  _buildActionButton(
                                    icon: Icons.shopping_bag_outlined,
                                    color: Colors.white,
                                    onTap: () {
                                      final cartItem = _createCartItem();
                                      cartNotifier.addToCart(cartItem);
                                      // Show the added to bag sheet
                                      AddedToBagSheet.show(
                                        context,
                                        productName: widget.name,
                                        price: widget.price,
                                        originalPrice:
                                            widget.discount != null &&
                                                widget.discount! > 0
                                            ? widget.price + widget.discount!
                                            : null,
                                        imageUrl: widget.imageUrl,
                                        cartItemCount:
                                            cartNotifier.cartItems.length +
                                            1, // Current count + the item being added
                                        onViewBag: () {
                                          // Navigate to cart screen (index 2 in the shell)
                                          ref
                                              .read(
                                                navigationStateProvider
                                                    .notifier,
                                              )
                                              .setSelectedTab(2);
                                        },
                                      );
                                    },
                                  ),

                                  const SizedBox(width: 8),

                                  // Quick View Button
                                  _buildActionButton(
                                    icon: Icons.visibility_outlined,
                                    color: Colors.white,
                                    onTap: widget.onPress,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Product Info
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Brand
                              Text(
                                widget.brand.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: theme.colorScheme.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),

                              // Title
                              const SizedBox(height: 4),
                              Text(
                                widget.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                                maxLines: isSmallScreen ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                              ),

                              // Rating
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  _buildRatingStars(widget.rating),
                                  const SizedBox(width: 4),
                                  Text(
                                    '(${widget.numReviews})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),

                              // Price Section
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (hasDiscount) ...[
                                    Text(
                                      '\$${_calculateOriginalPrice().toStringAsFixed(2)}',
                                      style: TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    '\$${widget.price.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),

                              // Color Options
                              if (widget.color.isNotEmpty &&
                                  !isSmallScreen) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 22,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: widget.color.length,
                                    shrinkWrap: true,
                                    itemBuilder: (context, index) {
                                      final colorName = widget.color[index];
                                      final color = _mapColorNameToColor(
                                        colorName,
                                      );
                                      final isSelected =
                                          index == selectedColorIndex;

                                      return GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            selectedColorIndex = index;
                                          });
                                        },
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          margin: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected
                                                  ? theme.colorScheme.primary
                                                  : Colors.grey.shade300,
                                              width: 2,
                                            ),
                                            boxShadow: isSelected
                                                ? [
                                                    BoxShadow(
                                                      color: theme
                                                          .colorScheme
                                                          .primary
                                                          .withAlpha(
                                                            77,
                                                          ), // 0.3 * 255 ~= 77
                                                      blurRadius: 4,
                                                      spreadRadius: 1,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                              // For mobile, show limited color dots in a row
                              if (widget.color.isNotEmpty && isSmallScreen) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    ...List.generate(
                                      widget.color.length > 3
                                          ? 3
                                          : widget.color.length,
                                      (index) {
                                        final colorName = widget.color[index];
                                        final color = _mapColorNameToColor(
                                          colorName,
                                        );
                                        final isSelected =
                                            index == selectedColorIndex;

                                        return Container(
                                          width: 16,
                                          height: 16,
                                          margin: const EdgeInsets.only(
                                            right: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected
                                                  ? theme.colorScheme.primary
                                                  : Colors.grey.shade300,
                                              width: 1,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    // Show a "+more" indicator if more colors are available
                                    if (widget.color.length > 3)
                                      Row(
                                        children: [
                                          const SizedBox(width: 4),
                                          Text(
                                            "+${widget.color.length - 3}",
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(128), // 0.5 * 255 ~= 128
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  Widget _buildRatingStars(double rating) {
    return Row(
      children: List.generate(5, (index) {
        double diff = rating - index;
        if (diff >= 1) {
          // Full star
          return const Icon(Icons.star, color: Colors.amber, size: 14);
        } else if (diff > 0 && diff < 1) {
          // Partial star
          return const Icon(Icons.star_half, color: Colors.amber, size: 14);
        } else {
          // Empty star
          return Icon(
            Icons.star_border,
            color: Colors.amber.withAlpha(179),
            size: 14,
          ); // 0.7 * 255 ~= 179
        }
      }),
    );
  }

  // Helper method to build product image with or without Hero animation
  Widget _buildProductImage(double imageHeight) {
    final imageWidget = SizedBox(
      height: imageHeight,
      width: double.infinity,
      child: CachedNetworkImage(
        imageUrl:
            widget.images.isNotEmpty &&
                selectedColorIndex < widget.images.length
            ? widget.images[selectedColorIndex]
            : widget.imageUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[200]!,
          child: Container(color: Colors.white),
        ),
        errorWidget: (context, url, error) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.grey.shade400),
            const SizedBox(height: 4),
            Text(
              'Image not available',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );

    // Only use Hero if heroTag is provided
    if (widget.heroTag != null) {
      return Hero(
        tag: '${widget.heroTag}_${DateTime.now().millisecondsSinceEpoch}',
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  // Helper method to calculate original price before discount
  double _calculateOriginalPrice() {
    if (widget.discount != null && widget.discount! > 0) {
      return widget.price / (1 - (widget.discount! / 100));
    }
    return widget.price;
  }

  // Helper method to create a CartItem
  CartItem _createCartItem() {
    return CartItem(
      id: widget.id,
      productId: widget.id,
      name: widget.name,
      price: widget.price,
      quantity: 1,
      imageUrl: widget.imageUrl,
      description: widget.description,
      category: widget.category,
      color: widget.color,
      images: widget.images,
      brand: widget.brand,
      countInStock: widget.countInStock,
      numReviews: widget.numReviews,
      rating: widget.rating,
      material: widget.material,
    );
  }
}
