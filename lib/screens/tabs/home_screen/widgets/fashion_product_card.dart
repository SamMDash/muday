import 'package:flutter/material.dart';
import 'package:zemen/utils/responsive_layout.dart';

class FashionProductCard extends StatelessWidget {
  final String name;
  final double price;
  final String imageUrl;
  final double discount;
  final bool isNew;
  final bool isWishlisted;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;
  final List<String>? colors; // Add colors parameter

  const FashionProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.discount = 0,
    this.isNew = false,
    this.isWishlisted = false,
    required this.onTap,
    required this.onFavorite,
    required this.onAddToCart,
    this.colors, // Add colors parameter
  });

  // Helper method to convert color name to Color object
  Color _getColorFromName(String colorName) {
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
      case 'gray':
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
    final discountedPrice = price * (1 - discount / 100);
    final hasDiscount = discount > 0;
    
    // Get device type for responsive adjustments
    final isMobile = context.isMobile;
    final isTablet = context.isTablet;
    final isDesktop = context.isDesktop;
    
    // Adjust sizes based on device type
    final badgeFontSize = isMobile ? 10.0 : (isTablet ? 11.0 : 12.0);
    final buttonSize = isMobile ? 35.0 : (isTablet ? 40.0 : 45.0);
    final buttonIconSize = isMobile ? 18.0 : (isTablet ? 20.0 : 22.0);
    final nameFontSize = isMobile ? 14.0 : (isTablet ? 15.0 : 16.0);
    final priceFontSize = isMobile ? 15.0 : (isTablet ? 16.0 : 17.0);
    final discountPriceFontSize = isMobile ? 12.0 : (isTablet ? 13.0 : 14.0);
    final discountTagFontSize = isMobile ? 11.0 : (isTablet ? 12.0 : 13.0);
    final colorCircleSize = isMobile ? 18.0 : (isTablet ? 20.0 : 22.0);
    final padding = isMobile ? 12.0 : (isTablet ? 14.0 : 16.0);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13), // 0.05 * 255 = ~13
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image with Badge
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: isDesktop ? 1.0 : (isTablet ? 0.95 : 0.9), // Wider aspect ratio for larger screens
                    child: Hero(
                      tag: 'product_${name.hashCode}',
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey.shade200,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.grey.shade400,
                                size: isMobile ? 24 : (isTablet ? 28 : 32),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // New badge
                  if (isNew)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8 : 10,
                          vertical: isMobile ? 3 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          'NEW!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: badgeFontSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  
                  // Add to cart button  
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(13), // 0.05 * 255 = ~13
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: InkWell(
                        onTap: onAddToCart,
                        borderRadius: BorderRadius.circular(buttonSize),
                        child: Icon(
                          Icons.add_shopping_cart,
                          size: buttonIconSize,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  
                  // Favorite button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(13), // 0.05 * 255 = ~13
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: InkWell(
                        onTap: onFavorite,
                        borderRadius: BorderRadius.circular(buttonSize),
                        child: Icon(
                          isWishlisted ? Icons.favorite : Icons.favorite_border,
                          size: buttonIconSize + 2, // Slightly larger than cart icon
                          color: isWishlisted ? Colors.red : Colors.black,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              // Product details
              Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Name
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: nameFontSize,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    SizedBox(height: isMobile ? 6 : 8),
                    
                    // Price and Discount
                    Row(
                      children: [
                        Text(
                          hasDiscount
                              ? '\$${discountedPrice.toStringAsFixed(2)}'
                              : '\$${price.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: priceFontSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (hasDiscount) ...[
                          const SizedBox(width: 8),
                          Text(
                            '\$${price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: discountPriceFontSize,
                              fontWeight: FontWeight.w400,
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                    
                    if (hasDiscount)
                      Padding(
                        padding: EdgeInsets.only(top: isMobile ? 4 : 6),
                        child: Text(
                          '${discount.toStringAsFixed(0)}% OFF',
                          style: TextStyle(
                            fontSize: discountTagFontSize,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                      
                    SizedBox(height: isMobile ? 10 : 12),
                    
                    // Color options circles
                    Row(
                      children: [
                        if (colors != null && colors!.isNotEmpty)
                          ...colors!.take(3).map((colorName) => 
                            _buildColorCircle(_getColorFromName(colorName), colorCircleSize)
                          )
                        else
                          _buildColorCircle(Colors.black, colorCircleSize),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildColorCircle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(right: size * 0.44), // Proportional margin
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.grey.shade300,
          width: 1,
        ),
      ),
    );
  }
}