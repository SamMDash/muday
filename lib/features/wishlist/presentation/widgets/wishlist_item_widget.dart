import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../../../../shared/widgets/optimized_image.dart';
import '../../../../core/design/app_design_system.dart';

/// Enhanced wishlist item widget with selection mode and actions
class WishlistItemWidget extends ConsumerStatefulWidget {
  final CartItem item;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onSelectionChanged;
  final VoidCallback? onRemove;
  final VoidCallback? onMoveToCart;

  const WishlistItemWidget({
    super.key,
    required this.item,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onSelectionChanged,
    this.onRemove,
    this.onMoveToCart,
  });

  @override
  ConsumerState<WishlistItemWidget> createState() => _WishlistItemWidgetState();
}

class _WishlistItemWidgetState extends ConsumerState<WishlistItemWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isMovingToCart = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wishlistState = ref.watch(wishlistProvider);
    final moveStatus = wishlistState.moveToCartStatus[widget.item.id] ?? false;

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            margin: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              boxShadow: AppDesignSystem.shadowSM,
            ),
            child: Stack(
              children: [
                // Main content
                _buildMainContent(moveStatus),

                // Selection overlay
                if (widget.isSelectionMode) _buildSelectionOverlay(),

                // Stock indicator
                if (widget.item.countInStock <= 5) _buildStockIndicator(),

                // Loading overlay for move to cart
                if (moveStatus) _buildLoadingOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainContent(bool isMoving) {
    return Opacity(
      opacity: isMoving ? 0.6 : 1.0,
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            _buildProductImage(),

            SizedBox(width: AppDesignSystem.spaceMD),

            // Product details
            Expanded(child: _buildProductDetails()),

            // Action buttons
            if (!widget.isSelectionMode) _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
        border: Border.all(color: AppDesignSystem.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
        child: OptimizedImage(
          imageUrl: widget.item.imageUrl,
          width: 80,
          height: 80,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildProductDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Product name
        Text(
          widget.item.name,
          style: AppDesignSystem.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppDesignSystem.onSurface,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),

        SizedBox(height: AppDesignSystem.spaceXS),

        // Brand and category
        if (widget.item.brand.isNotEmpty || widget.item.category.isNotEmpty)
          Text(
            '${widget.item.brand}${widget.item.brand.isNotEmpty && widget.item.category.isNotEmpty ? ' • ' : ''}${widget.item.category}',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),

        SizedBox(height: AppDesignSystem.spaceSM),

        // Price
        Row(
          children: [
            Text(
              '\$${widget.item.price.toStringAsFixed(2)}',
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppDesignSystem.onSurface,
              ),
            ),
            if (widget.item.discount > 0) ...[
              SizedBox(width: AppDesignSystem.spaceXS),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppDesignSystem.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${widget.item.discount.toInt()}% OFF',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),

        // Rating if available
        if (widget.item.rating > 0) ...[
          SizedBox(height: AppDesignSystem.spaceXS),
          Row(
            children: [
              Icon(Icons.star, size: 14, color: Colors.amber),
              SizedBox(width: 2),
              Text(
                '${widget.item.rating.toStringAsFixed(1)} (${widget.item.numReviews})',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Move to cart button
        _buildActionButton(
          icon: Icons.shopping_cart_outlined,
          onPressed: _isMovingToCart ? null : _handleMoveToCart,
          tooltip: 'Move to cart',
          primary: true,
        ),

        SizedBox(height: AppDesignSystem.spaceSM),

        // Remove button
        _buildActionButton(
          icon: Icons.close,
          onPressed: _handleRemove,
          tooltip: 'Remove from wishlist',
          primary: false,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required String tooltip,
    required bool primary,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: primary ? AppDesignSystem.primary : AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              border:
                  primary ? null : Border.all(color: AppDesignSystem.border),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            ),
            child: Icon(
              icon,
              size: 18,
              color:
                  primary
                      ? AppDesignSystem.onPrimary
                      : AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionOverlay() {
    return Positioned(
      top: AppDesignSystem.spaceMD,
      left: AppDesignSystem.spaceMD,
      child: GestureDetector(
        onTap: widget.onSelectionChanged,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: widget.isSelected ? AppDesignSystem.primary : Colors.white,
            border: Border.all(
              color:
                  widget.isSelected
                      ? AppDesignSystem.primary
                      : AppDesignSystem.border,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child:
              widget.isSelected
                  ? Icon(
                    Icons.check,
                    size: 16,
                    color: AppDesignSystem.onPrimary,
                  )
                  : null,
        ),
      ),
    );
  }

  Widget _buildStockIndicator() {
    final stockCount = widget.item.countInStock;
    Color indicatorColor;
    String stockText;

    if (stockCount == 0) {
      indicatorColor = AppDesignSystem.error;
      stockText = 'Out of stock';
    } else if (stockCount <= 2) {
      indicatorColor = AppDesignSystem.warning;
      stockText = 'Only $stockCount left';
    } else {
      indicatorColor = AppDesignSystem.warning;
      stockText = 'Low stock';
    }

    return Positioned(
      top: AppDesignSystem.spaceSM,
      right: AppDesignSystem.spaceSM,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: indicatorColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          stockText,
          style: AppDesignSystem.labelSmall.copyWith(
            color: indicatorColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
    );
  }

  void _handleMoveToCart() async {
    setState(() {
      _isMovingToCart = true;
    });

    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    try {
      // Add to cart
      await ref.read(cartProviderNotifier.notifier).addToCart(widget.item);

      // Remove from wishlist after successful cart addition
      await ref
          .read(wishlistProvider.notifier)
          .removeFromWishlist(widget.item.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.item.name} moved to cart'),
            backgroundColor: AppDesignSystem.success,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to move item to cart'),
            backgroundColor: AppDesignSystem.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMovingToCart = false;
        });
      }
    }
  }

  void _handleRemove() {
    _animationController.forward().then((_) {
      ref.read(wishlistProvider.notifier).removeFromWishlist(widget.item.id);
    });
  }
}
