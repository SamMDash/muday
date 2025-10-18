import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../core/utils/image_fallback_service.dart';
import '../../../../shared/services/logger_service.dart';
import '../../data/models/product.dart';
import '../../data/models/attribute_models.dart';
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
  final List<ProductVariant>? variants; // Product variants

  // Enhanced features from EnhancedProductCard
  final Product? product; // For enhanced features
  final bool showTrustIndicators;
  final bool showSellerInfo;
  final VoidCallback? onFavorite;
  final bool isFavorite;

  // Fashion card specific features
  final bool isNew;
  final VoidCallback? onAddToCart;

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
    this.variants,
    // Enhanced parameters
    this.product,
    this.showTrustIndicators = false,
    this.showSellerInfo = false,
    this.onFavorite,
    this.isFavorite = false,
    // Fashion card parameters
    this.isNew = false,
    this.onAddToCart,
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
    List<ProductVariant>? variants,
    String? heroTag,
    bool isNew = false,
    VoidCallback? onAddToCart,
    Key? key,
  }) : this(
         key: key,
         id: product.id,
         name: product.name,
         description: product.description,
         price: product.price,
         imageUrl: product.imageUrl,
         category: product.category,
         color: product.colors.isNotEmpty ? product.colors : const [],
         images:
             product.images.isNotEmpty ? product.images : [product.imageUrl],
         brand: product.brand,
         countInStock: product.stock,
         rating: product.rating,
         numReviews: product.reviewCount,
         material: product.material,
         discount: product.discountPercentage,
         onPress: onPress,
         heroTag: heroTag,
         variants: variants,
         product: product,
         showTrustIndicators: showTrustIndicators,
         showSellerInfo: showSellerInfo,
         onFavorite: onFavorite,
         isFavorite: isFavorite,
         isNew: isNew,
         onAddToCart: onAddToCart,
       );

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  int selectedColorIndex = 0;
  String? _selectedColorId;
  String? _selectedSizeId;
  String _currentImageUrl = '';
  int _currentImageIndex = 0; // Track which image in variant is shown
  List<String> _currentVariantImages = []; // All images for current variant
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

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

    _initializeImageAndVariant();
  }

  void _initializeImageAndVariant() {
    // Initialize current image URL
    _currentImageUrl = widget.imageUrl;

    if (widget.variants != null && widget.variants!.isNotEmpty) {
      final firstVariant = widget.variants!.first;
      _selectedColorId = firstVariant.attributes['color'];
      _selectedSizeId = firstVariant.attributes['size'];
      if (firstVariant.images.isNotEmpty) {
        _currentVariantImages = firstVariant.images;
        _currentImageIndex = 0;
        _currentImageUrl = firstVariant.images.first;
      }
    } else if (widget.images.isNotEmpty) {
      _currentVariantImages = widget.images;
      _currentImageIndex = 0;
      _currentImageUrl = widget.images.first;
    }
  }

  void _onColorSelected(int index, String? colorId) {
    setState(() {
      selectedColorIndex = index;
      _selectedColorId = colorId;
      _updateImageForVariant();
    });
  }

  void _updateImageForVariant() {
    if (widget.variants == null || widget.variants!.isEmpty) {
      // Fallback to legacy images array
      if (widget.images.isNotEmpty) {
        setState(() {
          _currentVariantImages = widget.images;
          _currentImageIndex =
              selectedColorIndex < widget.images.length
                  ? selectedColorIndex
                  : 0;
          _currentImageUrl = widget.images[_currentImageIndex];
        });
      }
      return;
    }

    // Find variant matching the selected color (and size if selected)
    final matchingVariant = widget.variants!.firstWhere((variant) {
      final colorMatches =
          _selectedColorId == null ||
          variant.attributes['color'] == _selectedColorId;
      final sizeMatches =
          _selectedSizeId == null ||
          variant.attributes['size'] == _selectedSizeId;
      return colorMatches && sizeMatches;
    }, orElse: () => widget.variants!.first);

    if (matchingVariant.images.isNotEmpty) {
      setState(() {
        _currentVariantImages = matchingVariant.images;
        _currentImageIndex = 0; // Reset to first image of new variant
        _currentImageUrl = matchingVariant.images.first;
      });
    }
  }

  void _nextImage() {
    if (_currentVariantImages.isEmpty) return;
    setState(() {
      _currentImageIndex =
          (_currentImageIndex + 1) % _currentVariantImages.length;
      _currentImageUrl = _currentVariantImages[_currentImageIndex];
    });
  }

  void _previousImage() {
    if (_currentVariantImages.isEmpty) return;
    setState(() {
      _currentImageIndex =
          (_currentImageIndex - 1 + _currentVariantImages.length) %
          _currentVariantImages.length;
      _currentImageUrl = _currentVariantImages[_currentImageIndex];
    });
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
    final imageHeight = isSmallScreen ? 300.0 : 400.0;

    return Consumer(
      builder: (context, ref, child) {
        return MouseRegion(
          onEnter: (_) => _controller.forward(),
          onExit: (_) => _controller.reverse(),
          child: GestureDetector(
            onTap: widget.onPress,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Card(
                elevation: 2,
                shadowColor: AppDesignSystem.shadow.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                child: ClipRRect(
                  borderRadius: BorderRadius.zero,
                  child: SizedBox(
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
                                if (widget.showSellerInfo &&
                                    widget.product != null) ...[
                                  _buildSellerInfo(),
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                ],

                                // Rating
                                _buildRating(),

                                SizedBox(height: AppDesignSystem.spaceXS),

                                // Price Section
                                _buildPriceSection(hasDiscount),

                                // Trust indicators (if enabled)
                                if (widget.showTrustIndicators &&
                                    widget.product != null) ...[
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  ProductTrustIndicators(
                                    rating: widget.product!.rating,
                                    reviewCount: widget.product!.reviewCount,
                                    isAuthentic: true,
                                    hasWarranty: widget.product!.hasWarranty,
                                    isFreeShipping:
                                        widget.product!.isFreeShipping,
                                    isFastDelivery:
                                        widget.product!.isFastDelivery,
                                    isNewArrival: widget.product!.isNewArrival,
                                    isBestseller: widget.product!.isBestseller,
                                  ),
                                ],

                                // Color and Size Options - Interactive selectors like preview
                                if (widget.variants != null &&
                                    widget.variants!.isNotEmpty) ...[
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  _buildInteractiveColorSizeSelectors(),
                                ] else if (widget.color.isNotEmpty) ...[
                                  // Fallback to legacy color options
                                  SizedBox(height: AppDesignSystem.spaceXS),
                                  _buildColorOptions(theme, isSmallScreen),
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

        // Image navigation arrows (show when multiple images)
        if (_currentVariantImages.length > 1)
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Previous image button
                if (_currentImageIndex > 0)
                  Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    child: _buildNavButton(
                      icon: Icons.chevron_left,
                      onTap: _previousImage,
                    ),
                  ),
                const Spacer(),
                // Next image button
                if (_currentImageIndex < _currentVariantImages.length - 1)
                  Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    child: _buildNavButton(
                      icon: Icons.chevron_right,
                      onTap: _nextImage,
                    ),
                  ),
              ],
            ),
          ),

        // Image indicators
        if (_currentVariantImages.length > 1)
          Positioned(
            bottom: AppDesignSystem.spaceXS,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _currentVariantImages.length,
                (index) => Container(
                  margin: EdgeInsets.symmetric(horizontal: 2),
                  width: index == _currentImageIndex ? 8 : 6,
                  height: index == _currentImageIndex ? 8 : 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        index == _currentImageIndex
                            ? AppDesignSystem.primary
                            : AppDesignSystem.outline.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),

        // Badges (NEW and Discount)
        Positioned(
          top: AppDesignSystem.spaceXS,
          left: AppDesignSystem.spaceXS,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // NEW Badge
              if (widget.isNew) _buildBadge('NEW', AppDesignSystem.primary),
              // Discount Badge
              if (hasDiscount) ...[
                if (widget.isNew) SizedBox(height: AppDesignSystem.spaceXS),
                _buildBadge(
                  '-${widget.discount!.toStringAsFixed(0)}%',
                  AppDesignSystem.error,
                ),
              ],
            ],
          ),
        ),

        // Favorite button (top right) - Enhanced version
        if (widget.onFavorite != null)
          Positioned(
            top: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            child: IconButton(
              onPressed: widget.onFavorite,
              icon: Icon(
                widget.isFavorite ? Icons.favorite : Icons.favorite_border,
                color:
                    widget.isFavorite
                        ? AppDesignSystem.error
                        : AppDesignSystem.onSurfaceVariant,
              ),
              iconSize: AppDesignSystem.iconSizeMD,
              padding: EdgeInsets.all(AppDesignSystem.spaceXS),
              constraints: BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ),

        // Stock Badge - Enhanced version
        if (widget.product != null &&
            widget.product!.stock <= 5 &&
            widget.product!.stock > 0)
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
        if (widget.countInStock == 0 ||
            (widget.product != null && widget.product!.stock == 0))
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
      final discountedPrice =
          hasDiscount
              ? originalPrice * (1 - widget.product!.discountPercentage / 100)
              : originalPrice;

      return Row(
        children: [
          // Current price
          Text(
            '${discountedPrice.toStringAsFixed(2)} Birr',
            style: AppDesignSystem.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color:
                  hasDiscount
                      ? AppDesignSystem.error
                      : AppDesignSystem.onSurface,
            ),
          ),

          // Original price (if discounted)
          if (hasDiscount) ...[
            SizedBox(width: AppDesignSystem.spaceXS),
            Text(
              '${originalPrice.toStringAsFixed(2)} Birr',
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
              '${_calculateOriginalPrice().toStringAsFixed(2)} Birr',
              style: AppDesignSystem.bodySmall.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceXS),
          ],
          Text(
            '${widget.price.toStringAsFixed(2)} Birr',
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
    if (widget.color.isEmpty) {
      return const SizedBox.shrink();
    }

    // Get unique colors from variants if available
    final List<Map<String, dynamic>> colorOptions = [];

    if (widget.variants != null && widget.variants!.isNotEmpty) {
      final seenColors = <String>{};
      for (var variant in widget.variants!) {
        final colorId = variant.colorId; // Use helper getter for color ID
        final colorLabel =
            variant.colorLabel; // Use helper getter for display name

        if (colorId.isNotEmpty && !seenColors.contains(colorId)) {
          seenColors.add(colorId);
          colorOptions.add({
            'id': colorId,
            'name': colorLabel, // Use attributeLabels['color'] for display
            'index': colorOptions.length,
          });
        }
      }
    }

    // Fallback to color list if no variants (these should already be labels)
    if (colorOptions.isEmpty) {
      for (var i = 0; i < widget.color.length; i++) {
        colorOptions.add({'id': null, 'name': widget.color[i], 'index': i});
      }
    }

    return SizedBox(
      height: 22,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: colorOptions.length,
        shrinkWrap: true,
        itemBuilder: (context, index) {
          final colorData = colorOptions[index];
          final colorName = colorData['name'] as String;
          final colorId = colorData['id'] as String?;
          final color = _mapColorNameToColor(colorName);
          final isSelected = index == selectedColorIndex;

          return GestureDetector(
            onTap: () => _onColorSelected(index, colorId),
            child: Container(
              width: 22,
              height: 22,
              margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      isSelected
                          ? AppDesignSystem.primary
                          : AppDesignSystem.outline,
                  width: 2,
                ),
                boxShadow:
                    isSelected
                        ? [
                          BoxShadow(
                            color: AppDesignSystem.primary.withValues(
                              alpha: 0.3,
                            ),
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
    );
  }

  Widget _buildInteractiveColorSizeSelectors() {
    final uniqueColors = _getUniqueColors();
    final availableSizes = _getAvailableSizes();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color Selector - Interactive circular swatches
        if (uniqueColors.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                uniqueColors.asMap().entries.map((entry) {
                  final index = entry.key;
                  final colorData = entry.value;
                  final colorId = colorData['id']!;
                  final colorLabel = colorData['label']!;
                  final isSelected = colorId == _selectedColorId;

                  return GestureDetector(
                    onTap: () => _onColorSelected(index, colorId),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              isSelected
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(1.5),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _mapColorNameToColor(colorLabel),
                          ),
                          child:
                              isSelected
                                  ? Icon(
                                    Icons.check,
                                    size: 12,
                                    color:
                                        _isLightColor(
                                              _mapColorNameToColor(colorLabel),
                                            )
                                            ? Colors.black
                                            : Colors.white,
                                  )
                                  : null,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],

        // Size Selector - Interactive size chips
        if (availableSizes.isNotEmpty) ...[
          SizedBox(height: AppDesignSystem.spaceXS),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children:
                availableSizes.map((size) {
                  final isSelected = size == _selectedSizeId;

                  return GestureDetector(
                    onTap: () => _onSizeSelected(size),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? AppDesignSystem.primary
                                : AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color:
                              isSelected
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        size,
                        style: AppDesignSystem.bodySmall.copyWith(
                          color:
                              isSelected
                                  ? AppDesignSystem.onPrimary
                                  : AppDesignSystem.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ],
    );
  }

  // Get unique colors with their IDs from variants
  List<Map<String, String>> _getUniqueColors() {
    if (widget.variants == null || widget.variants!.isEmpty) {
      return [];
    }

    final seen = <String>{};
    return widget.variants!
        .where((v) {
          final colorId = v.attributes['color'] ?? '';
          if (seen.contains(colorId)) return false;
          seen.add(colorId);
          return true;
        })
        .map(
          (v) => {
            'id': v.attributes['color'] ?? '',
            'label': v.attributeLabels['color'] ?? '',
          },
        )
        .toList();
  }

  // Get available sizes for the selected color
  List<String> _getAvailableSizes() {
    if (widget.variants == null ||
        widget.variants!.isEmpty ||
        _selectedColorId == null) {
      return [];
    }

    return widget.variants!
        .where((v) => v.attributes['color'] == _selectedColorId)
        .map((v) => v.attributeLabels['size'] ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
  }

  void _onSizeSelected(String sizeLabel) {
    setState(() {
      _selectedSizeId = sizeLabel;
      _updateImageForVariant();
    });
  }

  bool _isLightColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > 0.5;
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
    final hasImage = _currentImageUrl.isNotEmpty;

    // Use original URL if valid, only fallback if it's unreliable
    final imageUrl =
        hasImage
            ? ImageFallbackService.getReliableImageUrl(
              _currentImageUrl,
              productId: widget.id,
            )
            : '';

    final imageWidget = SizedBox(
      height: imageHeight,
      width: double.infinity,
      child:
          hasImage
              ? imageUrl.startsWith('assets/')
                  ? Image.asset(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      LoggerService.logError(
                        'ProductCard: Asset image load failed for URL: $imageUrl',
                        error: error,
                        stackTrace: stackTrace,
                      );
                      return Container(
                        color: AppDesignSystem.surfaceVariant,
                        child: Icon(
                          Icons.broken_image,
                          color: AppDesignSystem.onSurfaceVariant,
                          size: 40,
                        ),
                      );
                    },
                  )
                  : CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder:
                        (context, url) => Shimmer.fromColors(
                          baseColor: AppDesignSystem.surfaceVariant,
                          highlightColor: AppDesignSystem.outline.withValues(
                            alpha: 0.3,
                          ),
                          child: Container(
                            color: AppDesignSystem.surfaceVariant,
                          ),
                        ),
                    errorWidget: (context, url, error) {
                      LoggerService.logError(
                        'ProductCard: Image load failed for URL: $url',
                        error: error,
                      );

                      // Use asset fallback for complete failure
                      return Container(
                        color: AppDesignSystem.surfaceVariant,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.checkroom,
                              color: AppDesignSystem.onSurfaceVariant,
                              size: AppDesignSystem.iconSize,
                            ),
                            SizedBox(height: AppDesignSystem.spaceXS),
                            Text(
                              'Product Image',
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    },
                  )
              : Container(
                color: AppDesignSystem.surfaceVariant,
                child: Icon(
                  Icons.image_outlined,
                  color: AppDesignSystem.onSurfaceVariant,
                  size: AppDesignSystem.iconSize,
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

  Widget _buildNavButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppDesignSystem.background.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: AppDesignSystem.primary),
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    // Use a compact chip-style badge with higher contrast and subtle elevation
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceSM,
          vertical: AppDesignSystem.spaceXS - 2,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.overlay,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          semanticsLabel: text,
          style: AppDesignSystem.labelSmall.copyWith(
            color: AppDesignSystem.onPrimary, // consistent contrast color
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  // ...existing code...
}
