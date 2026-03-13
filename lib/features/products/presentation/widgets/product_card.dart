import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../core/utils/image_fallback_service.dart';
import '../../../../shared/services/logger_service.dart';
import '../../data/models/product.dart';
import '../../data/models/attribute_models.dart';
import '../../presentation/providers/attribute_provider.dart';
import '../../../sellers/presentation/widgets/trust_indicators.dart';

class ProductCard extends ConsumerStatefulWidget {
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
  final String manufacturer;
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

  // Attribute definitions for accurate color display
  final List<AttributeDefinition>? attributeDefinitions;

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
    required this.manufacturer,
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
    // Attribute definitions
    this.attributeDefinitions,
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
    List<AttributeDefinition>? attributeDefinitions,
    Key? key,
  }) : this(
         key: key,
         id: product.id,
         name: product.name,
         description: product.description,
         price: product.price,
         imageUrl: product.imageUrl,
         category: product.category,
         color:
           product.variantColors.isNotEmpty
             ? product.variantColors
             : const [],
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
         variants: variants,
         product: product,
         showTrustIndicators: showTrustIndicators,
         showSellerInfo: showSellerInfo,
         onFavorite: onFavorite,
         isFavorite: isFavorite,
         isNew: isNew,
         onAddToCart: onAddToCart,
         attributeDefinitions: attributeDefinitions,
       );

  @override
  ProductCardState createState() => ProductCardState();
}

class ProductCardState extends ConsumerState<ProductCard>
    with SingleTickerProviderStateMixin {
  int selectedColorIndex = 0;
  bool _isHovered = false;
  String? _selectedColorId;
  String? _selectedSizeId;
  String _currentImageUrl = '';
  int _currentImageIndex = 0; // Track which image in variant is shown
  List<String> _currentVariantImages = []; // All images for current variant
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  List<AttributeValue> _categoryColors =
      []; // Store category colors for color mapping

  // Cache for color mapping to avoid repeated expensive computations
  final Map<String, Color> _colorCache = {};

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
    _loadCategoryAttributes();
  }

  void _loadCategoryAttributes() {
    // Load category attributes asynchronously to avoid modifying provider during build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        try {
          // Use context.read instead of ref.watch to avoid build-time modifications
          final container = ProviderScope.containerOf(context);
          await container
              .read(categoryAttributesProvider.notifier)
              .loadCategoryAttributes(widget.category);

          // If no category colors were loaded, try to load general colors as fallback
          final categoryColors = container.read(categoryColorsProvider);
          if (categoryColors.isEmpty) {
            // Load general colors and store them for mapping
            final attributeService = container.read(attributeServiceProvider);
            final generalColors = await attributeService.getColors();
            if (generalColors.isNotEmpty) {
              setState(() {
                _categoryColors = generalColors;
              });
            }
          }
        } catch (e, stackTrace) {
          LoggerService.logError(
            'ProductCard: Error loading category attributes',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
    });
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
      _selectedSizeId = null;
      _updateImageForVariant();
    });
  }

  void _updateImageForVariant() {
    if (widget.variants == null || widget.variants!.isEmpty) {
      // Fallback to legacy images array
      if (widget.images.isNotEmpty) {
        _currentVariantImages = widget.images;
        _currentImageIndex =
            selectedColorIndex < widget.images.length ? selectedColorIndex : 0;
        _currentImageUrl = widget.images[_currentImageIndex];
      }
      return;
    }

    // Try exact color + size ID match first.
    final exactMatch =
        widget.variants!.where((variant) {
          final colorMatches =
              _selectedColorId == null ||
              variant.attributes['color'] == _selectedColorId;
          final sizeMatches =
              _selectedSizeId == null ||
              variant.attributes['size'] == _selectedSizeId ||
              variant.attributeLabels['size'] == _selectedSizeId;
          return colorMatches && sizeMatches;
        }).toList();

    ProductVariant matchingVariant;
    if (exactMatch.isNotEmpty) {
      matchingVariant = exactMatch.first;
    } else {
      // If size did not match, still switch to a variant that matches selected color.
      final colorOnly =
          widget.variants!.where((variant) {
            return _selectedColorId == null ||
                variant.attributes['color'] == _selectedColorId;
          }).toList();
      matchingVariant =
          colorOnly.isNotEmpty ? colorOnly.first : widget.variants!.first;
    }

    if (matchingVariant.images.isNotEmpty) {
      _currentVariantImages = matchingVariant.images;
      _currentImageIndex = 0; // Reset to first image of new variant
      _currentImageUrl = matchingVariant.images.first;
      _selectedSizeId = matchingVariant.attributes['size'] ?? _selectedSizeId;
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

  Color _mapColorNameToColor(
    String colorName,
    List<AttributeValue> categoryColors,
  ) {
    // Check cache first to avoid expensive computation
    if (_colorCache.containsKey(colorName)) {
      return _colorCache[colorName]!;
    }

    // First, try to find the color in category colors from provider
    for (final colorAttr in categoryColors) {
      // Match by id (for when product.colors contains IDs), display name, or value
      if (colorAttr.id == colorName ||
          colorAttr.displayName.toLowerCase() == colorName.toLowerCase() ||
          colorAttr.value.toLowerCase() == colorName.toLowerCase() ||
          colorAttr.value == colorName) {
        if (colorAttr.hexCode != null && colorAttr.hexCode!.isNotEmpty) {
          try {
            final hexCode =
                colorAttr.hexCode!.startsWith('#')
                    ? colorAttr.hexCode!.substring(1)
                    : colorAttr.hexCode!;
            final color = Color(int.parse(hexCode, radix: 16) + 0xFF000000);
            _colorCache[colorName] = color; // Cache the result
            return color;
          } catch (e) {
            // If parsing fails, continue to fallback
          }
        }
      }
    }

    // Then check attribute definitions passed as widget parameter
    if (widget.attributeDefinitions != null) {
      for (final definition in widget.attributeDefinitions!) {
        if (definition.type == AttributeType.color) {
          for (final value in definition.values) {
            // Match by display name or value
            if (value.displayName.toLowerCase() == colorName.toLowerCase() ||
                value.value.toLowerCase() == colorName.toLowerCase()) {
              if (value.hexCode != null && value.hexCode!.isNotEmpty) {
                try {
                  final hexCode =
                      value.hexCode!.startsWith('#')
                          ? value.hexCode!.substring(1)
                          : value.hexCode!;
                  final color = Color(
                    int.parse(hexCode, radix: 16) + 0xFF000000,
                  );
                  _colorCache[colorName] = color; // Cache the result
                  return color;
                } catch (e) {
                  // If parsing fails, continue to fallback
                }
              }
            }
          }
        }
      }
    }

    // Check if it's a direct hex color code
    if (colorName.startsWith('#') && colorName.length == 7) {
      try {
        final color = Color(
          int.parse(colorName.substring(1), radix: 16) + 0xFF000000,
        );
        _colorCache[colorName] = color; // Cache the result
        return color;
      } catch (e) {
        // If parsing fails, fall back to name mapping
      }
    }

    // Handle common hex code formats without #
    if (colorName.length == 6 && !colorName.contains(' ')) {
      try {
        final color = Color(int.parse(colorName, radix: 16) + 0xFF000000);
        _colorCache[colorName] = color; // Cache the result
        return color;
      } catch (e) {
        // If parsing fails, fall back to name mapping
      }
    }

    // Fall back to name-based color mapping
    switch (colorName.toLowerCase()) {
      case 'black':
      case 'jet black':
      case 'charcoal':
        return Colors.black;
      case 'white':
      case 'off white':
      case 'cream':
        return Colors.white;
      case 'blue':
      case 'navy':
      case 'royal blue':
      case 'sky blue':
      case 'ocean blue':
        return Colors.blue;
      case 'brown':
      case 'chocolate':
      case 'tan':
        return Colors.brown;
      case 'red':
      case 'crimson':
      case 'maroon':
      case 'burgundy':
        return Colors.red;
      case 'grey':
      case 'gray':
      case 'silver':
      case 'light grey':
        return Colors.grey;
      case 'green':
      case 'emerald':
      case 'forest green':
      case 'olive':
        return Colors.green;
      case 'purple':
      case 'lavender':
      case 'violet':
        return Colors.purple;
      case 'yellow':
      case 'gold':
      case 'mustard':
        return Colors.yellow;
      case 'orange':
      case 'peach':
      case 'coral':
        return Colors.orange;
      case 'pink':
      case 'hot pink':
      case 'rose':
        return Colors.pink;
      default:
        // For unknown color IDs or names, generate a consistent color based on hash
        final hash = colorName.hashCode;
        final hue = (hash % 360).toDouble();
        final color = HSVColor.fromAHSV(1.0, hue, 0.7, 0.8).toColor();
        _colorCache[colorName] = color; // Cache the result
        return color;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 768;
    final hasMouse = RendererBinding.instance.mouseTracker.mouseIsConnected;
    final showQuickActions = !hasMouse || _isHovered;
    final bool hasDiscount = widget.discount != null && widget.discount! > 0;

    final availableWidth = screenSize.width / (isSmallScreen ? 2 : 3);
    final calculatedCardHeight = availableWidth / 0.55;
    final imageHeight = calculatedCardHeight * 0.65;

    return RepaintBoundary(
      child: Consumer(
        builder: (context, ref, child) {
          _categoryColors = ref.watch(categoryColorsProvider);

          return MouseRegion(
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
            child: GestureDetector(
              onTap: widget.onPress,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Card(
                  elevation: 3,
                  shadowColor: AppDesignSystem.warmGold.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildImageSection(
                          imageHeight,
                          hasDiscount,
                          showQuickActions,
                        ),
                        Padding(
                          padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.brand.toUpperCase(),
                                      style: AppDesignSystem.labelSmall
                                          .copyWith(
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.5,
                                            color: AppDesignSystem.warmBrown,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 2),
                              Text(
                                widget.name,
                                style: AppDesignSystem.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2),
                              _buildPriceSection(hasDiscount),
                              if (!isSmallScreen &&
                                  widget.showTrustIndicators &&
                                  widget.product != null) ...[
                                SizedBox(height: 2),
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
                              if (widget.variants != null &&
                                  widget.variants!.isNotEmpty) ...[
                                SizedBox(height: 2),
                                _buildInteractiveColorSizeSelectors(),
                              ] else if (widget.color.isNotEmpty) ...[
                                SizedBox(height: 2),
                                _buildColorOptions(theme, isSmallScreen),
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
          );
        },
      ),
    );
  }

  Widget _buildImageSection(
    double imageHeight,
    bool hasDiscount,
    bool showQuickActions,
  ) {
    return Stack(
      children: [
        // Product Image with swipe navigation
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
          child: _buildProductImage(imageHeight),
        ),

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
            bottom: showQuickActions ? 36 : AppDesignSystem.spaceXS,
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
            ],
          ),
        ),

        // Discount Badge (top right)
        if (hasDiscount)
          Positioned(
            top: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            child: _buildBadge(
              '-${widget.discount!.toStringAsFixed(0)}%',
              AppDesignSystem.error,
            ),
          ),

        // Stock Badge - Enhanced version
        if (widget.product != null &&
            widget.product!.stock <= 5 &&
            widget.product!.stock > 0)
          Positioned(
            bottom: showQuickActions ? 34 : AppDesignSystem.spaceXS,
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

        // Bottom quick actions: add to cart (left) and wishlist (right)
        if (widget.onAddToCart != null || widget.onFavorite != null)
          Positioned(
            left: AppDesignSystem.spaceXS,
            right: AppDesignSystem.spaceXS,
            bottom: AppDesignSystem.spaceXS,
            child: _buildQuickActionsRow(showQuickActions),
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
              if (widget.onAddToCart != null)
                _buildActionButton(
                  icon: Icons.shopping_bag_outlined,
                  onPressed: widget.onAddToCart,
                  color: AppDesignSystem.primary,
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
  }) {
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: color, size: 16),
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
          PriceDisplay(
            discountedPrice,
            sourceCurrency: widget.product!.currency,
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
            PriceDisplay(
              originalPrice,
              sourceCurrency: widget.product!.currency,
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
      // Legacy pricing (defaults to ETB as most products are in ETB)
      return Row(
        children: [
          if (hasDiscount) ...[
            PriceDisplay(
              _calculateOriginalPrice(),
              sourceCurrency: 'ETB',
              style: AppDesignSystem.bodySmall.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceXS),
          ],
          PriceDisplay(
            widget.price,
            sourceCurrency: 'ETB',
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
          final color = _mapColorNameToColor(colorName, _categoryColors);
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
                            color: _mapColorNameToColor(
                              colorLabel,
                              _categoryColors,
                            ),
                          ),
                          child:
                              isSelected
                                  ? Icon(
                                    Icons.check,
                                    size: 12,
                                    color:
                                        _isLightColor(
                                              _mapColorNameToColor(
                                                colorLabel,
                                                _categoryColors,
                                              ),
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
    final resolvedSizeId = _resolveSizeIdFromLabel(sizeLabel);

    setState(() {
      _selectedSizeId = resolvedSizeId ?? sizeLabel;
      _updateImageForVariant();
    });
  }

  String? _resolveSizeIdFromLabel(String sizeLabel) {
    if (widget.variants == null || widget.variants!.isEmpty) return null;

    for (final variant in widget.variants!) {
      final colorMatches =
          _selectedColorId == null ||
          variant.attributes['color'] == _selectedColorId;
      if (!colorMatches) continue;

      if (variant.attributeLabels['size'] == sizeLabel) {
        return variant.attributes['size'];
      }
    }

    return null;
  }

  bool _isLightColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > 0.5;
  }

  // Helper method to build product image with or without Hero animation
  Widget _buildProductImage(double imageHeight) {
    final hasImage = _currentImageUrl.isNotEmpty;

    // Use original URL if valid, only fallback if it's unreliable
    final imageUrl =
        hasImage
            ? normalizeImageUrlForDisplay(
              ImageFallbackService.getReliableImageUrl(
                _currentImageUrl,
                productId: widget.id,
              ),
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
                    // Add memory cache constraints to reduce memory usage
                    memCacheHeight: (imageHeight * 2).toInt(),
                    memCacheWidth: 600,
                    maxHeightDiskCache: 1000,
                    maxWidthDiskCache: 800,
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
