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

class _ProductCardState extends State<ProductCard> {
  int selectedColorIndex = 0;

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
        ? screenSize.width / 2 - 20
        : screenSize.width / 4 - 20;
    final fixedCardHeight = isSmallScreen ? 250.0 : 300.0;

    return Consumer(
      builder: (context, ref, child) {
        final wishlistState = ref.watch(wishlistProvider);
        final wishlistNotifier = ref.read(wishlistProvider.notifier);
        final isInWishlist = wishlistState.isInWishlist(widget.id);

        return GestureDetector(
          onTap: widget.onPress,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: cardWidth,
            height: fixedCardHeight,
            margin: EdgeInsets.only(bottom: isSmallScreen ? 10 : 20),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  offset: Offset(0, 4),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Section
                GestureDetector(
                  onTap: widget.onPress, // Navigate to detail screen
                  child: Container(
                    height: isSmallScreen ? 100 : 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: widget.images.isNotEmpty ? widget.images[selectedColorIndex] : widget.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(child: CircularProgressIndicator()),
                      errorWidget: (context, url, error) => Icon(Icons.error),
                    ),
                  ),
                ),
                // Content Section
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.description,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Price: \$${widget.price.toStringAsFixed(2)}',
                            style: theme.textTheme.bodyLarge,
                          ),
                          Text(
                            '${widget.rating} ★ (${widget.numReviews})',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Color Choice Dropdown and Wishlist/Add to Cart Icons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Replace the dropdown menu with clickable circular color options
                    Row(
                      children: widget.color.map((colorName) {
                        int index = widget.color.indexOf(colorName);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedColorIndex = index;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4.0),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _mapColorNameToColor(colorName),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selectedColorIndex == index ? Colors.black : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    // Wishlist and Add to Cart Icons
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            isInWishlist ? Icons.favorite : Icons.favorite_border,
                            color: isInWishlist ? Colors.red : Colors.grey,
                          ),
                          onPressed: () {
                            if (isInWishlist) {
                              wishlistNotifier.removeFromWishlist(widget.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Removed from wishlist')),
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
                                SnackBar(content: Text('Added to wishlist')),
                              );
                            }
                          },
                        ),
                        IconButton(
                          onPressed: () {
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
                              SnackBar(content: Text('Added to cart')),
                            );
                          },
                          icon: Icon(
                            Icons.shopping_cart,
                            color: theme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}