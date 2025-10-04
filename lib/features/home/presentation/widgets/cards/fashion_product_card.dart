import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../core/utils/image_fallback_service.dart';
import '../../../../../shared/services/logger_service.dart';
import '../../../../products/data/models/attribute_models.dart';

class FashionProductCard extends ConsumerStatefulWidget {
  final String? id;
  final String name;
  final double price;
  final String imageUrl;
  final double discount;
  final bool isNew;
  final bool isWishlisted;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback? onAddToCart;
  final List<String>? colors;
  final List<String>? sizes;
  final List<ProductVariant>? variants; // Product variants
  final String? heroTag;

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
    this.onAddToCart,
    this.colors,
    this.sizes,
    this.variants,

    /// FashionProductCard displays a product card with image, price, actions, and color options.
    /// Uses AppDesignSystem for design and LoggerService for error handling.
    this.heroTag,
  });

  @override
  ConsumerState<FashionProductCard> createState() => _FashionProductCardState();
}

class _FashionProductCardState extends ConsumerState<FashionProductCard> {
  bool _isHovered = false;
  int _selectedColorIndex = 0;
  String? _selectedColorId;
  String? _selectedSizeId;
  String _currentImageUrl = '';
  int _currentImageIndex = 0; // Track which image in variant is shown
  List<String> _currentVariantImages = []; // All images for current variant

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.imageUrl;
    _initializeVariantSelection();
  }

  void _initializeVariantSelection() {
    if (widget.variants != null && widget.variants!.isNotEmpty) {
      final firstVariant = widget.variants!.first;
      _selectedColorId = firstVariant.attributes['color'];
      _selectedSizeId = firstVariant.attributes['size'];
      if (firstVariant.images.isNotEmpty) {
        _currentVariantImages = firstVariant.images;
        _currentImageIndex = 0;
        _currentImageUrl = firstVariant.images.first;
      }
    }
  }

  void _onColorSelected(int index, String? colorId) {
    setState(() {
      _selectedColorIndex = index;
      _selectedColorId = colorId;
      _updateImageForVariant();
    });
  }

  void _updateImageForVariant() {
    if (widget.variants == null || widget.variants!.isEmpty) {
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
  Widget build(BuildContext context) {
    final isMobile = AppDesignSystem.isMobile(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          child: AnimatedContainer(
            duration: AppDesignSystem.animationFast,
            decoration: BoxDecoration(
              color: AppDesignSystem.background,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              boxShadow: _isHovered ? AppDesignSystem.shadowSM : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                Expanded(
                  flex: isMobile ? 5 : 6,
                  child: Stack(
                    children: [
                      _buildProductImage(),
                      _buildBadges(),
                      // Image navigation arrows (show when multiple images)
                      if (_currentVariantImages.length > 1)
                        _buildImageNavigation(),
                      if (_currentVariantImages.length > 1)
                        _buildImageIndicators(),
                      if (isMobile)
                        _buildAlwaysVisibleActions()
                      else
                        _buildHoverActions(),
                    ],
                  ),
                ),
                // Product Details
                Flexible(
                  flex: isMobile ? 3 : 3,
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildProductNameRow(),
                        SizedBox(height: AppDesignSystem.spaceXS),
                        _buildPriceRow(),
                        if (widget.colors != null &&
                            widget.colors!.isNotEmpty) ...[
                          SizedBox(height: AppDesignSystem.spaceXS),
                          _buildColorOptions(),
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
    );
  }

  Widget _buildProductImage() {
    final hasImage = _currentImageUrl.isNotEmpty;

    // Use original URL if valid, only fallback if it's unreliable
    final imageUrl =
        hasImage
            ? ImageFallbackService.getReliableImageUrl(
              _currentImageUrl,
              productId: widget.id,
            )
            : '';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.radiusSM),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignSystem.radiusSM),
        ),
        child: AspectRatio(
          aspectRatio: 0.55,
          child:
              hasImage
                  ? imageUrl.startsWith('assets/')
                      ? Image.asset(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          LoggerService.logError(
                            'FashionProductCard: Asset image load failed for URL: $imageUrl',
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
                              highlightColor: AppDesignSystem.outline
                                  .withValues(alpha: 0.3),
                              child: Container(
                                color: AppDesignSystem.surfaceVariant,
                              ),
                            ),
                        errorWidget: (context, url, error) {
                          LoggerService.logError(
                            'FashionProductCard: Image load failed for URL: $url',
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
        ),
      ),
    );
  }

  Widget _buildBadges() {
    return Positioned(
      top: AppDesignSystem.spaceSM,
      left: AppDesignSystem.spaceSM,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isNew) _buildBadge('NEW', AppDesignSystem.primary),
          if (widget.discount > 0) ...[
            if (widget.isNew) SizedBox(height: AppDesignSystem.spaceXS),
            _buildBadge('-${widget.discount.toInt()}%', AppDesignSystem.error),
          ],
        ],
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

  Widget _buildHoverActions() {
    return Positioned(
      top: AppDesignSystem.spaceSM,
      right: AppDesignSystem.spaceSM,
      child: AnimatedOpacity(
        opacity: _isHovered ? 1.0 : 0.0,
        duration: AppDesignSystem.animationFast,
        child: Column(
          children: [
            _buildActionButton(
              icon:
                  widget.isWishlisted
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
              onTap: widget.onFavorite,
              color: widget.isWishlisted ? AppDesignSystem.error : null,
            ),
            SizedBox(height: AppDesignSystem.spaceXS),
            _buildActionButton(
              icon: Icons.shopping_bag_outlined,
              onTap: widget.onAddToCart ?? () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlwaysVisibleActions() {
    return Stack(
      children: [
        // Cart icon - bottom right (only cart icon now)
        Positioned(
          bottom: AppDesignSystem.spaceSM,
          right: AppDesignSystem.spaceSM,
          child: _buildActionButton(
            icon: Icons.shopping_bag_outlined,
            onTap: widget.onAddToCart ?? () {},
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    // Elevated circular action with subtle glass effect and tooltip for accessibility
    return Tooltip(
      message:
          icon == Icons.favorite_rounded ||
                  icon == Icons.favorite_border_rounded
              ? 'Add to wishlist'
              : (icon == Icons.shopping_bag_outlined ? 'Add to cart' : ''),
      child: Material(
        color: AppDesignSystem.background,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
          splashColor: AppDesignSystem.primary.withValues(alpha: 0.08),
          child: Container(
            width: AppDesignSystem.iconSizeLG,
            height: AppDesignSystem.iconSizeLG,
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: AppDesignSystem.iconSizeSM,
              color: color ?? AppDesignSystem.primary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductNameRow() {
    final isMobile = AppDesignSystem.isMobile(context);

    if (isMobile) {
      return Row(
        children: [
          Expanded(
            child: Text(
              widget.name,
              style: AppDesignSystem.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: AppDesignSystem.spaceXS),
          InkWell(
            onTap: widget.onFavorite,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceXS),
              child: Icon(
                widget.isWishlisted
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: AppDesignSystem.iconSizeSM,
                color:
                    widget.isWishlisted
                        ? AppDesignSystem.error
                        : AppDesignSystem.onSurface,
              ),
            ),
          ),
        ],
      );
    } else {
      return Text(
        widget.name,
        style: AppDesignSystem.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
  }

  Widget _buildPriceRow() {
    final hasDiscount = widget.discount > 0;
    final discountedPrice =
        hasDiscount ? widget.price * (1 - widget.discount / 100) : widget.price;

    return Row(
      children: [
        Text(
          '\$${discountedPrice.toStringAsFixed(2)}',
          style: AppDesignSystem.titleLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (hasDiscount) ...[
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            '\$${widget.price.toStringAsFixed(2)}',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildColorOptions() {
    if (widget.colors == null || widget.colors!.isEmpty) {
      return const SizedBox.shrink();
    }

    // Get unique colors from variants if available
    final List<Map<String, dynamic>> colorOptions = [];

    if (widget.variants != null && widget.variants!.isNotEmpty) {
      final seenColors = <String>{};
      for (var variant in widget.variants!) {
        final colorId = variant.attributes['color'];
        // Extract the color label from variant for display
        final colorLabel =
            variant.attributes['colorLabel'] ??
            variant.attributes['color'] ??
            'Unknown';
        if (colorId != null && !seenColors.contains(colorId)) {
          seenColors.add(colorId);
          colorOptions.add({
            'id': colorId,
            'name': colorLabel, // Use colorLabel for display, not colorId
          });
        }
      }
    }

    // Fallback to colors list if no variants (these should already be labels)
    if (colorOptions.isEmpty) {
      for (var i = 0; i < widget.colors!.length; i++) {
        colorOptions.add({'id': null, 'name': widget.colors![i]});
      }
    }

    return Row(
      children:
          colorOptions.take(4).toList().asMap().entries.map((entry) {
            final index = entry.key;
            final colorData = entry.value;
            final colorName = colorData['name'] as String;
            final colorId = colorData['id'] as String?;
            final color = _getColorFromName(colorName);
            final isSelected = index == _selectedColorIndex;

            return GestureDetector(
              onTap: () => _onColorSelected(index, colorId),
              child: Tooltip(
                message: colorName,
                child: Container(
                  margin: EdgeInsets.only(right: AppDesignSystem.spaceXS),
                  width: AppDesignSystem.spaceMD,
                  height: AppDesignSystem.spaceMD,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                    border: Border.all(
                      color:
                          isSelected
                              ? AppDesignSystem.primary
                              : (color == Colors.white
                                  ? AppDesignSystem.outline
                                  : Colors.transparent),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            isSelected
                                ? AppDesignSystem.primary.withValues(alpha: 0.3)
                                : Colors.black.withValues(alpha: 0.05),
                        blurRadius: isSelected ? 4 : 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildImageNavigation() {
    return Positioned.fill(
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
    );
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

  Widget _buildImageIndicators() {
    if (_currentVariantImages.length <= 1) return const SizedBox.shrink();

    return Positioned(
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
    );
  }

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
        return AppDesignSystem.outline;
    }
  }
}
