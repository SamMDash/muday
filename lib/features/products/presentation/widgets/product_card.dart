import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/design/app_design_system.dart';
import '../../data/models/product.dart';
import '../../../sellers/presentation/widgets/trust_indicators.dart';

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
  
  // Enhanced features from EnhancedProductCard
  final Product? product; // For enhanced features
  final bool showTrustIndicators;
  final bool showSellerInfo;
  final VoidCallback? onFavorite;
  final bool isFavorite;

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
    // Enhanced parameters
    this.product,
    this.showTrustIndicators = false,
    this.showSellerInfo = false,
    this.onFavorite,
    this.isFavorite = false,
    super.key,
  });

  // Enhanced constructor for Product objects
  ProductCard.fromProduct({
    required Product product,
    required VoidCallback onPress,
    VoidCallback? onFavorite,
    bool isFavorite = false,
    bool showTrustIndicators = true,
    bool showSellerInfo = false,
    String? heroTag,
    Key? key,
  }) : this(
    key: key,
    id: product.id,
    name: product.name,
    description: product.description ?? '',
    price: product.price,
    imageUrl: product.imageUrl,
    category: product.category ?? '',
    color: const [], // TODO: Map from product if available
    images: [product.imageUrl], // TODO: Map from product if available
    brand: product.brand ?? 'Unknown',
    countInStock: product.stock,
    rating: product.rating,
    numReviews: product.reviewCount,
    material: '', // TODO: Map from product if available
    discount: product.discountPercentage,
    onPress: onPress,
    heroTag: heroTag,
    product: product,
    showTrustIndicators: showTrustIndicators,
    showSellerInfo: showSellerInfo,
    onFavorite: onFavorite,
    isFavorite: isFavorite,
  );

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends State<ProductCard> with SingleTickerProviderStateMixin {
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
              child: Card(
                elevation: 2,
                shadowColor: AppDesignSystem.shadow.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                  child: Container(
                    height: maxCardHeight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Image Section with Stacked Elements
                        _buildImageSection(imageHeight, hasDiscount),
                        
                        // Product Info
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Brand
                                Text(
                                  widget.brand.toUpperCase(),
                                  style: AppDesignSystem.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                    color: AppDesignSystem.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                
                                SizedBox(height: AppDesignSystem.spaceXS),
                                
                                // Title
                                Text(
                                  widget.name,
                                  style: AppDesignSystem.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: isSmallScreen ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                
                                SizedBox(height: AppDesignSystem.spaceXS),
                                
                                // Seller info (if enabled)
                                if (widget.showSellerInfo && widget.product != null) ...[
                                  _buildSellerInfo(),
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                ],
                                
                                // Rating
                                _buildRating(),
                                
                                SizedBox(height: AppDesignSystem.spaceXS),
                                
                                // Price Section
                                _buildPriceSection(hasDiscount),
                                
                                // Trust indicators (if enabled)
                                if (widget.showTrustIndicators && widget.product != null) ...[
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  ProductTrustIndicators(
                                    rating: widget.product!.rating,
                                    reviewCount: widget.product!.reviewCount,
                                    isAuthentic: true,
                                    hasWarranty: widget.product!.hasWarranty,
                                    isFreeShipping: widget.product!.isFreeShipping,
                                    isFastDelivery: widget.product!.isFastDelivery,
                                    isNewArrival: widget.product!.isNewArrival,
                                    isBestseller: widget.product!.isBestseller,
                                  ),
                                ],
                                
                                // Color Options (legacy)
                                if (widget.color.isNotEmpty && !isSmallScreen) ...[
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  _buildColorOptions(theme, isSmallScreen),
                                ],
                                // For mobile, show limited color dots in a row
                                if (widget.color.isNotEmpty && isSmallScreen) ...[
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  _buildMobileColorOptions(),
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
          ),
        );
      },
    );
  }
  
  Widget _buildImageSection(double imageHeight, bool hasDiscount) {
    return Stack(
      children: [
        // Product Image
        _buildProductImage(imageHeight),
        
        // Discount Badge
        if (hasDiscount)
          Positioned(
            top: AppDesignSystem.spaceXS,
            left: AppDesignSystem.spaceXS,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceXS,
                vertical: AppDesignSystem.spaceXS / 2,
              ),
              decoration: BoxDecoration(
                color: AppDesignSystem.error,
                borderRadius: BorderRadius.circular(AppDesignSystem.space1),
              ),
              child: Text(
                '-${widget.discount!.toStringAsFixed(0)}%',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.onError,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        
        // Favorite button (top right) - Enhanced version
        if (widget.onFavorite != null)
          Positioned(
            top: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            child: Container(
              decoration: BoxDecoration(
                color: AppDesignSystem.surface.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: widget.onFavorite,
                icon: Icon(
                  widget.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: widget.isFavorite ? AppDesignSystem.error : AppDesignSystem.onSurfaceVariant,
                ),
                iconSize: AppDesignSystem.iconSizeMD,
                padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                constraints: BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
              ),
            ),
          ),
        
        // Stock Badge - Enhanced version
        if (widget.product != null && widget.product!.stock <= 5 && widget.product!.stock > 0)
          Positioned(
            bottom: AppDesignSystem.spaceXS,
            left: AppDesignSystem.spaceXS,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceXS,
                vertical: AppDesignSystem.spaceXS / 2,
              ),
              decoration: BoxDecoration(
                color: AppDesignSystem.warning.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(AppDesignSystem.space1),
              ),
              child: Text(
                'Only ${widget.product!.stock} left',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.onWarning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          
        // Out of stock overlay
        if (widget.countInStock == 0 || (widget.product != null && widget.product!.stock == 0))
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: AppDesignSystem.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppDesignSystem.space3),
                ),
              ),
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceMD,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.error,
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  ),
                  child: Text(
                    'Out of Stock',
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: AppDesignSystem.onError,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerInfo() {
    return Row(
      children: [
        Icon(
          Icons.store,
          size: AppDesignSystem.iconSizeSM,
          color: AppDesignSystem.onSurfaceVariant,
        ),
        SizedBox(width: AppDesignSystem.spaceXS),
        Expanded(
          child: Text(
            widget.product?.sellerName ?? 'Unknown Seller',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (widget.product?.isVerifiedSeller == true) ...[
          SizedBox(width: AppDesignSystem.spaceXS),
          Icon(
            Icons.verified,
            size: AppDesignSystem.iconSizeSM,
            color: AppDesignSystem.success,
          ),
        ],
      ],
    );
  }

  Widget _buildRating() {
    return Row(
      children: [
        _buildRatingStars(widget.rating),
        SizedBox(width: AppDesignSystem.spaceXS),
        Text(
          '(${widget.numReviews})',
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection(bool hasDiscount) {
    if (widget.product != null) {
      // Enhanced pricing using Product model
      final hasDiscount = widget.product!.discountPercentage > 0;
      final originalPrice = widget.product!.price;
      final discountedPrice = hasDiscount 
          ? originalPrice * (1 - widget.product!.discountPercentage / 100)
          : originalPrice;

      return Row(
        children: [
          // Current price
          Text(
            '\$${discountedPrice.toStringAsFixed(2)}',
            style: AppDesignSystem.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: hasDiscount ? AppDesignSystem.error : AppDesignSystem.onSurface,
            ),
          ),
          
          // Original price (if discounted)
          if (hasDiscount) ...[
            SizedBox(width: AppDesignSystem.spaceXS),
            Text(
              '\$${originalPrice.toStringAsFixed(2)}',
              style: AppDesignSystem.bodySmall.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
          
          Spacer(),
          
          // Rating
          if (widget.product!.rating > 0) ...[
            Icon(
              Icons.star,
              size: AppDesignSystem.iconSizeSM,
              color: AppDesignSystem.warning,
            ),
            SizedBox(width: AppDesignSystem.spaceXS / 2),
            Text(
              widget.product!.rating.toStringAsFixed(1),
              style: AppDesignSystem.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.product!.reviewCount > 0) ...[
              Text(
                ' (${widget.product!.reviewCount})',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ],
      );
    } else {
      // Legacy pricing
      return Row(
        children: [
          if (hasDiscount) ...[
            Text(
              '\$${_calculateOriginalPrice().toStringAsFixed(2)}',
              style: AppDesignSystem.bodySmall.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceXS),
          ],
          Text(
            '\$${widget.price.toStringAsFixed(2)}',
            style: AppDesignSystem.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: AppDesignSystem.primary,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildColorOptions(ThemeData theme, bool isSmallScreen) {
    return SizedBox(
      height: 22,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: widget.color.length,
        shrinkWrap: true,
        itemBuilder: (context, index) {
          final colorName = widget.color[index];
          final color = _mapColorNameToColor(colorName);
          final isSelected = index == selectedColorIndex;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                selectedColorIndex = index;
              });
            },
            child: Container(
              width: 22,
              height: 22,
              margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppDesignSystem.primary : AppDesignSystem.outline,
                  width: 2,
                ),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: AppDesignSystem.primary.withValues(alpha: 0.3),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ] : null,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileColorOptions() {
    return Row(
      children: [
        ...List.generate(
          widget.color.length > 3 ? 3 : widget.color.length,
          (index) {
            final colorName = widget.color[index];
            final color = _mapColorNameToColor(colorName);
            final isSelected = index == selectedColorIndex;
            
            return Container(
              width: 16,
              height: 16,
              margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppDesignSystem.primary : AppDesignSystem.outline,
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
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                "+${widget.color.length - 3}",
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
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
          child: Icon(
            icon,
            color: color,
            size: 18,
          ),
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
          return Icon(Icons.star_border, color: Colors.amber.withAlpha(179), size: 14); // 0.7 * 255 ~= 179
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
        imageUrl: widget.images.isNotEmpty && selectedColorIndex < widget.images.length
            ? widget.images[selectedColorIndex]
            : widget.imageUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[200]!,
          child: Container(
            color: Colors.white,
          ),
        ),
        errorWidget: (context, url, error) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.grey.shade400),
            const SizedBox(height: 4),
            Text(
              'Image not available',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
              ),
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