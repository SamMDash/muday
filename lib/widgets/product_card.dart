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
  final String? heroTag; // Added hero tag parameter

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
    this.heroTag, // Optional hero tag
    super.key,
  });

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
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
        ? screenSize.width / 2 - 1  // Almost no margin, just 1px between cards
        : screenSize.width / 4 - 1; // Almost no margin, just 1px between cards
    final bool hasDiscount = widget.discount != null && widget.discount! > 0;
    
    // Calculate the height of the image (60% of the estimated total height)
    final imageHeight = isSmallScreen ? 180.0 : 220.0;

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
                margin: const EdgeInsets.symmetric(horizontal: 0.5, vertical: 0), // Horizontal margin only
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.zero, // No rounded corners
                  border: const Border(
                    left: BorderSide(
                      color: Colors.yellow, // Border color
                      width: 0.5, // Very thin line
                      style: BorderStyle.solid,
                    ),
                    right: BorderSide(
                      color: Colors.yellow, // Border color
                      width: 0.5, // Very thin line
                      style: BorderStyle.solid,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha((0.05 * 255).toInt()), // Lighter shadow
                      offset: const Offset(0, 1), // Smaller offset
                      blurRadius: 2, // Less blur
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image Section with Stacked Elements - 60% of card height
                    Stack(
                      children: [
                        // Product Image - no rounded corners
                        _buildProductImage(imageHeight),
                        
                        // Wishlist Button
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            decoration: BoxDecoration(
                              color: theme.cardColor.withAlpha((0.8 * 255).toInt()),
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
                    
                    // Content Section - reduced padding for tighter layout
                    Padding(
                      padding: const EdgeInsets.all(8.0), // Reduced padding
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Brand & Title
                          Text(
                            widget.brand.toUpperCase(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                          ),
                          const SizedBox(height: 2), // Reduced spacing
                          Text(
                            widget.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1), // Minimal spacing
                          Text(
                            widget.description,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          
                          const SizedBox(height: 4), // Reduced spacing between description and price/rating
                          
                          // Price and Rating on same horizontal line
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Price section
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
                              
                              // Rating section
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
                            ],
                          ),
                          
                          const SizedBox(height: 6),
                          
                          // Color Selection and Add to Cart
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Color options - display as circular buttons
                              Row(
                                children: widget.color.map((colorName) {
                                  final color = _mapColorNameToColor(colorName);
                                  final isSelected = widget.color.indexOf(colorName) == selectedColorIndex;

                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        selectedColorIndex = widget.color.indexOf(colorName);
                                      });
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 3), // Reduced margin
                                      width: 20, // Smaller size
                                      height: 20, // Smaller size
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected ? theme.colorScheme.primary : Colors.grey,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              
                              // Add to cart button - without background
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  final cartNotifier = ref.read(cartProviderNotifier.notifier);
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
                                  padding: const EdgeInsets.all(4), // Reduced padding
                                  child: Icon(
                                    Icons.add_shopping_cart,
                                    color: theme.colorScheme.primary, // Matching parent color scheme
                                    size: 18, // Smaller icon
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  
  // Helper method to build product image with or without Hero animation
  Widget _buildProductImage(double imageHeight) {
    final imageWidget = Container(
      height: imageHeight,
      width: double.infinity,
      color: Colors.grey.shade100,
      child: CachedNetworkImage(
        imageUrl: widget.images.isNotEmpty && selectedColorIndex < widget.images.length
            ? widget.images[selectedColorIndex]
            : widget.imageUrl,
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
    );
    
    // Only use Hero if heroTag is provided
    if (widget.heroTag != null) {
      return Hero(
        tag: widget.heroTag!,
        child: imageWidget,
      );
    }
    
    return imageWidget;
  }
}