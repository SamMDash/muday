import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
    final fixedCardHeight = isSmallScreen ? 250.0 : 300.0; // Adjusted for smaller screens

    return GestureDetector(
      onTap: () {
        context.go('/product/${widget.id}');
      },
      child: Container(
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
            Container(
              height: isSmallScreen ? 100 : 120, // Adjusted for smaller screens
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                image: DecorationImage(
                  image: NetworkImage(
                    widget.images.isNotEmpty ? widget.images[selectedColorIndex] : widget.imageUrl,
                  ),
                  fit: BoxFit.cover,
                ),
              ),
              child: GestureDetector(
                onTap: () {
                  context.go('/product/${widget.id}');
                },
                child: widget.discount != null && widget.discount! > 0
                    ? Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${widget.discount!.toInt()}% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      )
                    : null,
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: widget.color.asMap().entries.map((entry) {
                          int index = entry.key;
                          String colorName = entry.value;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedColorIndex = index;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _mapColorNameToColor(colorName),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selectedColorIndex == index ? Colors.blue : Colors.black,
                                  width: 2,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      IconButton(
                        icon: const Icon(Icons.favorite_border),
                        onPressed: widget.onRemove,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Action Section
            Spacer(),
          ],
        ),
      ),
    );
  }
}