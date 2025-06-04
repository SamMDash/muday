import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/utils/responsive_layout.dart';
import 'package:zemen/shared/widgets/added_to_bag_sheet.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_state_provider.dart';

class FashionProductCard extends ConsumerStatefulWidget {
  final String? id; // Add unique identifier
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
  final String? heroTag; // Add heroTag parameter for unique hero animations

  const FashionProductCard({
    super.key,
    this.id,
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
    this.heroTag, // Add heroTag parameter
  });
  @override
  ConsumerState<FashionProductCard> createState() => _FashionProductCardState();
}

class _FashionProductCardState extends ConsumerState<FashionProductCard> {
  bool _isHovered = false;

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
    final hasDiscount = widget.discount > 0;
      // Get device type for responsive adjustments
    final isMobile = context.isMobile;
    final isTablet = context.isTablet;
    final isDesktop = context.isDesktop; // Used for hover effect scaling
    
    // Adjust sizes based on device type
    final badgeFontSize = isMobile ? 10.0 : (isTablet ? 11.0 : 12.0);
    final buttonSize = isMobile ? 30.0 : (isTablet ? 32.0 : 34.0);
    final buttonIconSize = isMobile ? 15.0 : (isTablet ? 16.0 : 17.0);
    final nameFontSize = isMobile ? 14.0 : (isTablet ? 15.0 : 16.0);
    final priceFontSize = isMobile ? 15.0 : (isTablet ? 16.0 : 17.0);
    final discountTagFontSize = isMobile ? 11.0 : (isTablet ? 12.0 : 13.0);
    final colorCircleSize = isMobile ? 14.0 : (isTablet ? 16.0 : 18.0);
    final padding = isMobile ? 6.0 : (isTablet ? 8.0 : 10.0);    // Calculate image height to ensure the card fits within constraints
    // Image should take up 80% of the card's height
    final estimatedCardHeight = isMobile ? 370.0 : (isTablet ? 400.0 : 430.0); // Increased card height
    // Calculate details height as remaining 20% of card height
    final detailsHeight = estimatedCardHeight * 0.2; // Exactly 20% of card height for details
    final imageHeight = estimatedCardHeight * 0.8; // 80% of card height for the image
    
    // Show action buttons always on mobile or when hovered on web/desktop
    final showActionButtons = isMobile || isTablet || _isHovered;
    
    return LayoutBuilder(
      builder: (context, constraints) {
        return MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(              duration: const Duration(milliseconds: 200),
              // Subtle scale effect on hover for desktop
              transform: Matrix4.identity()..scale(_isHovered && isDesktop ? 1.03 : 1.0),
              // Ensure the container honors the constraints from parent and fills the space exactly
              constraints: BoxConstraints(
                minHeight: estimatedCardHeight,
                maxHeight: estimatedCardHeight,
                maxWidth: constraints.maxWidth),
              decoration: BoxDecoration(
                color: Colors.white,
                // Removed border radius for flat edges
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(_isHovered ? 20 : 13),
                    blurRadius: _isHovered ? 6 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              clipBehavior: Clip.none, // Changed to none as we have no border radius
              child: Column(
                mainAxisSize: MainAxisSize.max, // Take up all available space
                mainAxisAlignment: MainAxisAlignment.spaceBetween, // Space elements evenly
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Image with Badge - Takes remaining space
                  Flexible(
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        SizedBox(
                          height: imageHeight,
                          width: double.infinity,                          child: Hero(
                            tag: widget.heroTag ?? 'fashion_product_${widget.id ?? widget.name.hashCode}_${DateTime.now().millisecondsSinceEpoch}',
                            child: Image.network(
                              widget.imageUrl,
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
                        
                        // New badge
                        if (widget.isNew)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 6 : 8,
                                vertical: isMobile ? 2 : 3,
                              ),                              decoration: BoxDecoration(
                                color: Colors.black,
                                // Removed border radius for flat edges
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
                        
                        // Add to cart button - only shown on hover for web/desktop
                        if (showActionButtons)
                          Positioned(
                            top: 8,
                            left: widget.isNew ? 70 : 8, // Position after NEW badge if present
                            child: Container(
                              width: buttonSize,
                              height: buttonSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(13),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(                                  onTap: () {
                                    // Call the original callback
                                    widget.onAddToCart();
                                    
                                    // Show the added to bag sheet
                                    AddedToBagSheet.show(
                                      context,
                                      productName: widget.name,
                                      price: widget.price,
                                      originalPrice: widget.discount > 0 ? widget.price + widget.discount : null,
                                      imageUrl: widget.imageUrl,
                                      cartItemCount: 1, // Default to 1 for now, can be improved later
                                      onViewBag: () {
                                        // Navigate to cart screen (index 2 in the shell)
                                        ref.read(navigationStateProvider.notifier).setSelectedTab(2);
                                      },
                                    );
                                  },
                                  // Removed border radius for flat edges
                                  child: Icon(
                                    Icons.add_shopping_cart,
                                    size: buttonIconSize,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        
                        // Favorite button - only shown on hover for web/desktop
                        if (showActionButtons)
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
                                    color: Colors.black.withAlpha(13),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(                                  onTap: widget.onFavorite,
                                  // Removed border radius for flat edges
                                  child: Icon(
                                    widget.isWishlisted ? Icons.favorite : Icons.favorite_border,
                                    size: buttonIconSize,
                                    color: widget.isWishlisted ? Colors.red : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],                    ),                  ),
                    // Product details section - Takes exactly the remaining space (20% of card)
                  SizedBox(
                    height: detailsHeight,
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left column - Name and Price
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Product Name - Limited to 1 line
                                Text(
                                  widget.name,
                                  style: TextStyle(
                                    fontSize: nameFontSize,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                
                                const Spacer(),
                                
                                // Price - Single line
                                Text(
                                  '\$${widget.price.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: priceFontSize,
                                  ),
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                          
                          // Right column - Discount and Colors
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Discount badge - If present
                                if (hasDiscount)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),                                    decoration: BoxDecoration(
                                      color: Colors.red.shade700,
                                      // Removed border radius for flat edges
                                    ),
                                    child: Text(
                                      '${widget.discount.toStringAsFixed(0)}% OFF',
                                      style: TextStyle(
                                        fontSize: discountTagFontSize - 1,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                    
                                const Spacer(),
                                
                                // Color options - Single row with limited dots
                                SizedBox(
                                  height: colorCircleSize,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (widget.colors != null && widget.colors!.isNotEmpty)
                                        ...widget.colors!.take(2).map((colorName) => 
                                          _buildColorCircle(_getColorFromName(colorName), colorCircleSize)
                                        )
                                      else
                                        _buildColorCircle(Colors.black, colorCircleSize),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    );
  }
  
  Widget _buildColorCircle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(left: size * 0.3), // Reduced margin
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