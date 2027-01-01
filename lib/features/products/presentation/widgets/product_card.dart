import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/models/product.dart';
import '../../../sellers/presentation/widgets/trust_indicators.dart';

class ProductCard extends ConsumerStatefulWidget {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final List<String> images;
  final String brand;
  final int countInStock;
  final double rating;
  final int numReviews;
  final String manufacturer;
  final double? discount;
  final VoidCallback onPress;
  final VoidCallback? onRemove;
  final String imageUrl;
  final double imageHeightMultiplier;
  final String? heroTag;

  final Product? product;
  final bool showTrustIndicators;
  final bool showSellerInfo;
  final VoidCallback? onFavorite;
  final bool isFavorite;
  final bool isNew;
  final VoidCallback? onAddToCart;

  const ProductCard({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.rating,
    required this.numReviews,
    required this.manufacturer,
    this.discount,
    required this.onPress,
    this.onRemove,
    this.heroTag,
    this.product,
    this.showTrustIndicators = false,
    this.showSellerInfo = false,
    this.onFavorite,
    this.isFavorite = false,
    this.isNew = false,
    this.onAddToCart,
    this.imageHeightMultiplier = 1.0,
    super.key,
  });

  ProductCard.fromProduct({
    required Product product,
    required VoidCallback onPress,
    VoidCallback? onFavorite,
    bool isFavorite = false,
    bool showTrustIndicators = false,
    bool showSellerInfo = false,
    String? heroTag,
    bool? isNew,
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
         images:
             product.images.isNotEmpty ? product.images : [product.imageUrl],
         brand: product.brand,
         countInStock: product.stock,
         rating: product.rating,
         numReviews: product.reviewCount,
         manufacturer: product.manufacturer,
         discount: product.discountPercentage,
         onPress: onPress,
         heroTag: heroTag,
         product: product,
         showTrustIndicators: showTrustIndicators,
         showSellerInfo: showSellerInfo,
         onFavorite: onFavorite,
         isFavorite: isFavorite,
         isNew: isNew ?? product.isNewArrival,
         onAddToCart: onAddToCart,
       );

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends ConsumerState<ProductCard>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  int _currentImageIndex = 0;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  List<String> get _imageList {
    if (widget.images.isNotEmpty) {
      return widget.images.where((e) => e.trim().isNotEmpty).toList();
    }
    if (widget.imageUrl.trim().isNotEmpty) {
      return [widget.imageUrl];
    }
    return const [];
  }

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
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _nextImage() {
    final images = _imageList;
    if (images.length <= 1) return;
    setState(() {
      _currentImageIndex = (_currentImageIndex + 1) % images.length;
    });
  }

  void _previousImage() {
    final images = _imageList;
    if (images.length <= 1) return;
    setState(() {
      _currentImageIndex =
          (_currentImageIndex - 1 + images.length) % images.length;
    });
  }

  double _calculateOriginalPrice() {
    final d = widget.discount ?? 0;
    if (d <= 0 || d >= 100) return widget.price;
    return widget.price / (1 - (d / 100));
  }

  double _calculateHotScoreFromCardData() {
    if (widget.countInStock == 0) return 0;

    double score = 0;
    score += (widget.rating.clamp(0.0, 5.0) / 5.0) * 35.0;

    if (widget.numReviews > 0) {
      final reviewMomentum = widget.numReviews >= 50 ? 1.0 : (widget.numReviews / 50.0);
      score += reviewMomentum * 20.0;
    }

    if (widget.product?.isBestseller == true) {
      score += 20.0;
    }

    if (widget.product?.createdAt != null) {
      final ageDays = DateTime.now().difference(widget.product!.createdAt!).inDays;
      if (ageDays <= 7) {
        score += 15.0;
      } else if (ageDays <= 30) {
        score += 10.0;
      } else if (ageDays <= 90) {
        score += 5.0;
      }
    } else if (widget.isNew) {
      score += 8.0;
    }

    if (widget.product?.isOnSale == true || (widget.discount ?? 0) > 0) {
      score += 6.0;
    }

    if (widget.countInStock > 0 && widget.countInStock <= 5) {
      score += 6.0;
    }

    return score;
  }

  bool get _showHotBadge {
    final product = widget.product;
    if (product != null) {
      return product.isHot;
    }

    return _calculateHotScoreFromCardData() >= 55.0;
  }

  String get _businessName {
    final sellerName = widget.product?.sellerName?.trim();
    if (sellerName != null && sellerName.isNotEmpty) return sellerName;

    final manufacturer = widget.manufacturer.trim();
    if (manufacturer.isNotEmpty) return manufacturer;

    return 'Seller';
  }

  String _hotBadgeTooltip() {
    final product = widget.product;
    final reasons = product?.hotSignals ?? _hotSignalsFromCardData();

    if (reasons.isEmpty) {
      return 'Hot product';
    }

    return 'Hot because: ${reasons.join(', ')}';
  }

  List<String> _hotSignalsFromCardData() {
    final signals = <String>[];

    if (widget.product?.isBestseller == true) {
      signals.add('bestseller');
    }
    if (widget.rating >= 4.5 && widget.numReviews >= 5) {
      signals.add('highly rated');
    }
    if (widget.numReviews >= 20) {
      signals.add('popular');
    }
    if (widget.isNew) {
      signals.add('new arrival');
    }
    if (widget.product?.isOnSale == true || (widget.discount ?? 0) > 0) {
      signals.add('on sale');
    }
    if (widget.countInStock > 0 && widget.countInStock <= 5) {
      signals.add('limited stock');
    }

    return signals;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 768;
    final hasMouse = RendererBinding.instance.mouseTracker.mouseIsConnected;
    final showQuickActions = !hasMouse || _isHovered;
    final hasDiscount = (widget.discount ?? 0) > 0;
    final businessName = _businessName;


    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) {
          _controller.forward();
          if (!_isHovered) {
            setState(() => _isHovered = true);
          }
        },
        onExit: (_) {
          _controller.reverse();
          if (_isHovered) {
            setState(() => _isHovered = false);
          }
        },
        child: Semantics(
          label: '${businessName}, ${widget.name}, ${AppLocalization.of(context)!.price}: ${widget.product?.currency ?? 'ETB'} ${widget.price.toStringAsFixed(2)}${widget.rating > 0 ? ", ${AppLocalization.of(context)!.rating}: ${widget.rating.toStringAsFixed(1)} / 5, ${widget.numReviews} ${AppLocalization.of(context)!.reviews}" : ""}${hasDiscount ? ", ${AppLocalization.of(context)!.onSale}" : ""}',
          button: true,
          hint: AppLocalization.of(context)!.openProductHint,
          child: GestureDetector(
            onTap: widget.onPress,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Card(
              elevation: _isHovered ? 4 : 0,
              surfaceTintColor: Colors.transparent,
              shadowColor: const Color(0xFF141310).withValues(alpha: 0.12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                side: BorderSide(
                  color: _isHovered
                      ? AppDesignSystem.outline
                      : AppDesignSystem.borderLight,
                  width: 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) => _buildImageSection(
                        constraints.maxWidth * 0.87 * widget.imageHeightMultiplier,
                        hasDiscount,
                        showQuickActions,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.category.trim().isNotEmpty
                                ? widget.category
                                : businessName,
                            style: AppDesignSystem.labelSmall.copyWith(
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                              color: AppDesignSystem.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.name,
                            style: AppDesignSystem.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.heading,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.description,
                              style: AppDesignSystem.bodySmall.copyWith(
                                color: AppDesignSystem.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 6),
                          _buildPriceSection(hasDiscount),
                          if (!isSmallScreen &&
                              widget.showTrustIndicators &&
                              widget.product != null &&
                              (widget.product!.rating > 0 ||
                                  widget.product!.isNewArrival ||
                                  widget.product!.isBestseller)) ...[
                            const SizedBox(height: 6),
                            ProductTrustIndicators(
                              rating: widget.product!.rating,
                              reviewCount: widget.product!.reviewCount,
                              isAuthentic: false,
                              hasWarranty: false,
                              isFastDelivery: false,
                              isNewArrival: widget.product!.isNewArrival,
                              isBestseller: widget.product!.isBestseller,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

  Widget _buildImageSection(
    double imageHeight,
    bool hasDiscount,
    bool showQuickActions,
  ) {
    final images = _imageList;
    final safeIndex =
        images.isEmpty ? 0 : _currentImageIndex.clamp(0, images.length - 1);

    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -120) {
              _nextImage();
            } else if (velocity > 120) {
              _previousImage();
            }
          },
          child: _buildProductImage(imageHeight, images, safeIndex),
        ),
        if (images.length > 1)
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (safeIndex > 0)
                  Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    child: _buildNavButton(
                      icon: Icons.chevron_left,
                      onTap: _previousImage,
                      semanticLabel: AppLocalization.of(context)!.previousImage,
                    ),
                  ),
                const Spacer(),
                if (safeIndex < images.length - 1)
                  Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    child: _buildNavButton(
                      icon: Icons.chevron_right,
                      onTap: _nextImage,
                      semanticLabel: AppLocalization.of(context)!.nextImage,
                    ),
                  ),
              ],
            ),
          ),
        if (images.length > 1)
          Positioned(
            bottom: showQuickActions ? 36 : AppDesignSystem.spaceXS,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                images.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: index == safeIndex ? 8 : 6,
                  height: index == safeIndex ? 8 : 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        index == safeIndex
                            ? AppDesignSystem.primary
                            : AppDesignSystem.outline.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: AppDesignSystem.spaceXS,
          left: AppDesignSystem.spaceXS,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showHotBadge)
                Tooltip(
                  message: _hotBadgeTooltip(),
                  child: _buildBadge('HOT', AppDesignSystem.warning),
                ),
              if (widget.isNew) _buildBadge('NEW', AppDesignSystem.primary),
              if (widget.product != null && !widget.product!.isInStock)
                _buildBadge(
                  widget.product!.availabilityStatus == 'sold'
                      ? 'SOLD'
                      : 'OUT OF STOCK',
                  AppDesignSystem.error,
                ),
              if (widget.product != null &&
                  widget.product!.availabilityStatus == 'limited' &&
                  widget.product!.countInStock > 0)
                _buildBadge('LIMITED STOCK', AppDesignSystem.warning),
            ],
          ),
        ),
        if (hasDiscount)
          Positioned(
            top: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            child: _buildBadge(
              '-${widget.discount!.toStringAsFixed(0)}%',
              AppDesignSystem.error,
            ),
          ),
        if (widget.onAddToCart != null || widget.onFavorite != null)
          Positioned(
            left: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            bottom: AppDesignSystem.spaceXS,
            child: _buildQuickActionsRow(showQuickActions),
          ),
      ],
    );
  }

  Widget _buildProductImage(
    double imageHeight,
    List<String> images,
    int index,
  ) {
    final imageUrl = images.isNotEmpty ? images[index] : '';
    final resolvedUrl = normalizeImageUrlForDisplay(imageUrl);

    return SizedBox(
      height: imageHeight,
      width: double.infinity,
      child:
          imageUrl.isEmpty
              ? _buildImagePlaceholder()
              : CachedNetworkImage(
                imageUrl: resolvedUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => _buildImageShimmer(),
                errorWidget: (context, url, error) => _buildImagePlaceholder(),
              ),
    );
  }

  Widget _buildImageShimmer() {
    // A static placeholder is less distracting during offline browsing.
    // Cached images bypass this builder and paint directly from disk.
    return Container(
      color: AppDesignSystem.surfaceVariant,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        color: AppDesignSystem.onSurfaceVariant.withValues(alpha: 0.65),
        size: AppDesignSystem.iconSizeXL,
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: AppDesignSystem.surfaceVariant,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppDesignSystem.onSurfaceVariant,
          size: AppDesignSystem.iconSizeXL,
        ),
      ),
    );
  }

  Widget _buildQuickActionsRow(bool visible) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      offset: visible ? Offset.zero : const Offset(0, 0.15),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        opacity: visible ? 1.0 : 0.0,
        child: IgnorePointer(
          ignoring: !visible,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.onAddToCart != null &&
                  (widget.product?.isInStock ?? true))
                _buildActionButton(
                  icon: Icons.shopping_bag_outlined,
                  onPressed: widget.onAddToCart,
                  color: AppDesignSystem.primary,
                  semanticLabel:
                          '${AppLocalization.of(context)!.addToCart}: ${widget.name}',
                )
              else
                const SizedBox(width: 28),
              if (widget.onFavorite != null)
                _buildActionButton(
                  icon:
                      widget.isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                  onPressed: widget.onFavorite,
                  color:
                      widget.isFavorite
                          ? AppDesignSystem.error
                          : AppDesignSystem.onSurfaceVariant,
                  semanticLabel: widget.isFavorite
                      ? '${AppLocalization.of(context)!.removeFromWishlist}: ${widget.name}'
                      : '${AppLocalization.of(context)!.wishlist}: ${widget.name}',
                )
              else
                const SizedBox(width: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required Color color,
    String? semanticLabel,
  }) {
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: color, size: 18),
        tooltip: semanticLabel,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        style: IconButton.styleFrom(
          backgroundColor: AppDesignSystem.surface.withValues(alpha: 0.95),
          side: BorderSide(
            color: AppDesignSystem.outline.withValues(alpha: 0.35),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.space1),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceSection(bool hasDiscount) {
    if (widget.product != null) {
      final productHasDiscount = widget.product!.discountPercentage > 0;
      final originalPrice = widget.product!.price;
      final discountedPrice =
          productHasDiscount
              ? originalPrice * (1 - widget.product!.discountPercentage / 100)
              : originalPrice;

      return Row(
        children: [
          PriceDisplay(
            discountedPrice,
            sourceCurrency: widget.product!.currency,
            style: AppDesignSystem.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color:
                  productHasDiscount
                      ? AppDesignSystem.error
                      : AppDesignSystem.onSurface,
            ),
          ),
          if (productHasDiscount) ...[
            SizedBox(width: AppDesignSystem.spaceXS),
            PriceDisplay(
              originalPrice,
              sourceCurrency: widget.product!.currency,
              style: AppDesignSystem.bodySmall.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        if (hasDiscount) ...[
          PriceDisplay(
            _calculateOriginalPrice(),
            sourceCurrency: widget.product?.currency ?? 'ETB',
            style: AppDesignSystem.bodySmall.copyWith(
              decoration: TextDecoration.lineThrough,
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
          SizedBox(width: AppDesignSystem.spaceXS),
        ],
        PriceDisplay(
          widget.price,
          sourceCurrency: widget.product?.currency ?? 'ETB',
          style: AppDesignSystem.bodyLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: AppDesignSystem.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required VoidCallback onTap,
    required String semanticLabel,
  }) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: Material(
          color: AppDesignSystem.surface.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: AppDesignSystem.primary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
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
            color: AppDesignSystem.onPrimary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}
