import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/design_system.dart';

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
  final VoidCallback onAddToCart;
  final List<String>? colors;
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
    required this.onAddToCart,
    this.colors,
    this.heroTag,
  });

  @override
  ConsumerState<FashionProductCard> createState() => _FashionProductCardState();
}

class _FashionProductCardState extends ConsumerState<FashionProductCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = DesignSystem.isMobile(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(DesignSystem.radiusSM),
          child: AnimatedContainer(
            duration: DesignSystem.animationFast,
            decoration: BoxDecoration(
              color: DesignSystem.background,
              borderRadius: BorderRadius.circular(DesignSystem.radiusSM),
              boxShadow: _isHovered ? DesignSystem.shadowSM : null,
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
                    padding: EdgeInsets.all(DesignSystem.spaceSM),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildProductNameRow(),
                        SizedBox(height: DesignSystem.spaceXS),
                        _buildPriceRow(),
                        if (widget.colors != null &&
                            widget.colors!.isNotEmpty) ...[
                          SizedBox(height: DesignSystem.spaceXS),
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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: DesignSystem.surfaceVariant,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(DesignSystem.radiusSM),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(DesignSystem.radiusSM),
        ),
        child: AspectRatio(
          aspectRatio: 0.55,
          child: Image.network(
            widget.imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: DesignSystem.surfaceVariant,
              child: Icon(
                Icons.image_not_supported_outlined,
                color: DesignSystem.onSurfaceVariant,
                size: DesignSystem.iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadges() {
    return Positioned(
      top: DesignSystem.spaceSM,
      left: DesignSystem.spaceSM,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isNew) _buildBadge('NEW', DesignSystem.primary),
          if (widget.discount > 0) ...[
            if (widget.isNew) SizedBox(height: DesignSystem.spaceXS),
            _buildBadge('-${widget.discount.toInt()}%', DesignSystem.error),
          ],
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: DesignSystem.spaceSM,
        vertical: DesignSystem.spaceXS,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(DesignSystem.radiusXS),
      ),
      child: Text(
        text,
        style: DesignSystem.labelSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildHoverActions() {
    return Positioned(
      top: DesignSystem.spaceSM,
      right: DesignSystem.spaceSM,
      child: AnimatedOpacity(
        opacity: _isHovered ? 1.0 : 0.0,
        duration: DesignSystem.animationFast,
        child: Column(
          children: [
            _buildActionButton(
              icon: widget.isWishlisted
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              onTap: widget.onFavorite,
              color: widget.isWishlisted ? DesignSystem.error : null,
            ),
            SizedBox(height: DesignSystem.spaceXS),
            _buildActionButton(
              icon: Icons.shopping_bag_outlined,
              onTap: widget.onAddToCart,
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
          bottom: DesignSystem.spaceSM,
          right: DesignSystem.spaceSM,
          child: _buildActionButton(
            icon: Icons.shopping_bag_outlined,
            onTap: widget.onAddToCart,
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
    return Container(
      width: DesignSystem.iconSizeLG,
      height: DesignSystem.iconSizeLG,
      decoration: BoxDecoration(
        color: DesignSystem.background,
        borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
        boxShadow: DesignSystem.shadowSM,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
          child: Icon(
            icon,
            size: DesignSystem.iconSizeSM,
            color: color ?? DesignSystem.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildProductNameRow() {
    final isMobile = DesignSystem.isMobile(context);

    if (isMobile) {
      return Row(
        children: [
          Expanded(
            child: Text(
              widget.name,
              style: DesignSystem.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: DesignSystem.spaceXS),
          InkWell(
            onTap: widget.onFavorite,
            borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
            child: Padding(
              padding: EdgeInsets.all(DesignSystem.spaceXS),
              child: Icon(
                widget.isWishlisted
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: DesignSystem.iconSizeSM,
                color: widget.isWishlisted
                    ? DesignSystem.error
                    : DesignSystem.onSurface,
              ),
            ),
          ),
        ],
      );
    } else {
      return Text(
        widget.name,
        style: DesignSystem.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
  }

  Widget _buildPriceRow() {
    final hasDiscount = widget.discount > 0;
    final discountedPrice = hasDiscount
        ? widget.price * (1 - widget.discount / 100)
        : widget.price;

    return Row(
      children: [
        Text(
          '\$${discountedPrice.toStringAsFixed(2)}',
          style: DesignSystem.titleLarge.copyWith(fontWeight: FontWeight.w600),
        ),
        if (hasDiscount) ...[
          SizedBox(width: DesignSystem.spaceXS),
          Text(
            '\$${widget.price.toStringAsFixed(2)}',
            style: DesignSystem.bodySmall.copyWith(
              color: DesignSystem.onSurfaceVariant,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildColorOptions() {
    return Row(
      children: widget.colors!.take(4).map((colorName) {
        final color = _getColorFromName(colorName);
        return Container(
          margin: EdgeInsets.only(right: DesignSystem.spaceXS),
          width: DesignSystem.spaceMD,
          height: DesignSystem.spaceMD,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(DesignSystem.radiusFull),
            border: Border.all(
              color: color == Colors.white
                  ? DesignSystem.outline
                  : Colors.transparent,
              width: 1,
            ),
          ),
        );
      }).toList(),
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
        return DesignSystem.outline;
    }
  }
}
