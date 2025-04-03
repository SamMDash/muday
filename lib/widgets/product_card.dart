import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item.dart'; // Ensure CartItem is imported
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart'; // Ensure wishlistProvider is imported

class ProductCard extends StatefulWidget {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> color; // Updated from colors to color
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

  const ProductCard({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.color, // Updated from colors to color
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.material,
    this.discount,
    required this.onPress,
    this.onRemove,
    Key? key,
  }) : super(key: key);

  @override
  _ProductCardState createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
  int selectedColorIndex = 0;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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
      default:
        return Colors.transparent; // Fallback for unknown colors
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 768;
    final cardWidth = isSmallScreen
        ? screenSize.width / 2 - 16
        : screenSize.width / 4 - 24;
    // Use IntrinsicHeight to adapt to content instead of fixed height
    // final fixedCardHeight = isSmallScreen ? 340.0 : 380.0;
    final bool hasDiscount = widget.discount != null && widget.discount! > 0;

    return Consumer(
      builder: (context, ref, child) {
        final wishlistState = ref.watch(wishlistProvider);
        final wishlistNotifier = ref.read(wishlistProvider.notifier);
        final isInWishlist = wishlistState.isInWishlist(widget.id);

        return MouseRegion(
          onEnter: (_) => _controller.forward(),
          onExit: (_) => _controller.reverse(),
          child: GestureDetector(
            onTap: widget.onPress,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                width: cardWidth,
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      offset: const Offset(0, 2),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Section with Stacked Elements
                      Stack(
                        children: [
                          // Product Image
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            child: Container(
                              height: isSmallScreen ? 140 : 160,
                              width: double.infinity,
                              color: Colors.grey.shade100,
                              child: CachedNetworkImage(
                                imageUrl: widget.images.isNotEmpty ? widget.images[selectedColorIndex] : widget.imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => const Center(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                                errorWidget: (context, url, error) => const Icon(Icons.error_outline),
                              ),
                            ),
                          ),
                          
                          // Wishlist Button
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              decoration: BoxDecoration(
                                color: theme.cardColor.withOpacity(0.8),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  transitionBuilder: (Widget child, Animation<double> animation) {
                                    return ScaleTransition(scale: animation, child: child);
                                  },
                                  child: Icon(
                                    isInWishlist ? Icons.favorite : Icons.favorite_border,
                                    key: ValueKey<bool>(isInWishlist),
                                    color: isInWishlist ? Colors.red : Colors.grey.shade600,
                                  ),
                                ),
                                iconSize: 22,
                                constraints: const BoxConstraints(minHeight: 36, minWidth: 36),
                                padding: EdgeInsets.zero,
                                onPressed: () {
                                  if (isInWishlist) {
                                    wishlistNotifier.removeFromWishlist(widget.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Removed from wishlist')),
                                    );
                                  } else {
                                    wishlistNotifier.addToWishlist(CartItem(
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
                                    ));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Added to wishlist')),
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          
                          // Discount Label if available
                          if (hasDiscount)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '-${widget.discount!.toStringAsFixed(0)}%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            
                          // Stock indicator
                          Positioned(
                            bottom: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: widget.countInStock > 5 ? Colors.green.shade100 : Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                widget.countInStock > 0 ? 'In Stock' : 'Out of Stock',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: widget.countInStock > 5 ? Colors.green.shade800 : Colors.orange.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      // Content Section
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Brand & Title
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.brand.toUpperCase(),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                    maxLines: 1,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.name,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.grey.shade600,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),
                              
                              // Bottom Section with Price, Rating and Actions
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Price Section
                                  Row(
                                    children: [
                                      if (hasDiscount) ...[
                                        Text(
                                          '\$${(widget.price * (1 + widget.discount! / 100)).toStringAsFixed(2)}',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: Colors.grey.shade600,
                                            decoration: TextDecoration.lineThrough,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        '\$${widget.price.toStringAsFixed(2)}',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  const SizedBox(height: 4),
                                  
                                  // Rating Section
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: Colors.amber, size: 14),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${widget.rating}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        ' (${widget.numReviews})',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.grey.shade600,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  const SizedBox(height: 6),
                                  
                                  // Color Selection and Add to Cart
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Color options - limit displayed colors
                                      SizedBox(
                                        height: 22,
                                        width: 90,
                                        child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          shrinkWrap: true,
                                          itemCount: widget.color.length > 3 ? 3 : widget.color.length,
                                          itemBuilder: (context, index) {
                                            final colorName = widget.color[index];
                                            return GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  selectedColorIndex = index;
                                                });
                                              },
                                              child: AnimatedContainer(
                                                duration: const Duration(milliseconds: 200),
                                                margin: const EdgeInsets.only(right: 6),
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  color: _mapColorNameToColor(colorName),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: selectedColorIndex == index 
                                                        ? theme.colorScheme.primary 
                                                        : Colors.transparent,
                                                    width: 2,
                                                  ),
                                                  boxShadow: selectedColorIndex == index
                                                      ? [
                                                          BoxShadow(
                                                            color: theme.colorScheme.primary.withOpacity(0.3),
                                                            spreadRadius: 1,
                                                            blurRadius: 3,
                                                          )
                                                        ]
                                                      : null,
                                                ),
                                                child: selectedColorIndex == index
                                                    ? Center(
                                                        child: Icon(
                                                          Icons.check,
                                                          size: 12,
                                                          color: _mapColorNameToColor(colorName) == Colors.white
                                                              ? Colors.black
                                                              : Colors.white,
                                                        ),
                                                      )
                                                    : null,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      
                                      // Add to cart button
                                      Material(
                                        color: theme.colorScheme.primary,
                                        borderRadius: BorderRadius.circular(12),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(12),
                                          onTap: () {
                                            final cartNotifier = ref.read(cartProvider.notifier);
                                            cartNotifier.addToCart(CartItem(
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
                                            ));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Added to cart')),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            child: Icon(
                                              Icons.add_shopping_cart,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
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
          ),
        );
      },
    );
  }
}