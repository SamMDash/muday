import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Modern, fully-featured product detail information section
/// Features:
/// - Responsive design for mobile, tablet, and desktop
/// - Variant selection (colors & sizes) with visual feedback
/// - Quantity selector with stock validation
/// - Modern action buttons (Add to Cart, Buy Now, Wishlist, Share)
/// - Expandable sections (Description, Specifications, Shipping)
/// - Trust indicators and badges
/// - Related products carousel
/// - Integrated reviews section
class ProductDetailRightSection extends ConsumerStatefulWidget {
  final Product product;
  final Function(Product, int) createCartItemCallback;
  final Function(Product) shareProductCallback;
  final VoidCallback? onCallSeller;
  final VoidCallback? onChatSeller;

  const ProductDetailRightSection({
    super.key,
    required this.product,
    required this.createCartItemCallback,
    required this.shareProductCallback,
    this.onCallSeller,
    this.onChatSeller,
  });

  @override
  ConsumerState<ProductDetailRightSection> createState() =>
      _ProductDetailRightSectionState();
}

class _ProductDetailRightSectionState
    extends ConsumerState<ProductDetailRightSection>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isDescriptionExpanded = false;
  bool _isSpecsExpanded = false;
  bool _isShippingExpanded = false;
  String? _selectedSize;
  String? _selectedColor;
  int _quantity = 1;
  bool _addingToCart = false;
  bool _addingToWishlist = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Pre-select first available size and color if variants exist
    try {
      final sizes = widget.product.variantSizes;
      if (sizes.isNotEmpty) {
        _selectedSize = sizes.first;
      }
    } catch (e) {
      // Fallback to regular sizes if variants fail
      if (widget.product.sizes.isNotEmpty) {
        _selectedSize = widget.product.sizes.first;
      }
    }

    try {
      final colors = widget.product.variantColors;
      if (colors.isNotEmpty) {
        _selectedColor = colors.first;
      }
    } catch (e) {
      // Fallback to regular colors if variants fail
      if (widget.product.colors.isNotEmpty) {
        _selectedColor = widget.product.colors.first;
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Helper method to safely check if product has variants
  bool _hasVariants() {
    try {
      return widget.product.variantColors.isNotEmpty ||
          widget.product.variantSizes.isNotEmpty;
    } catch (e) {
      return widget.product.colors.isNotEmpty ||
          widget.product.sizes.isNotEmpty;
    }
  }

  // Safely get variant colors
  List<String> _getColors() {
    try {
      final colors = widget.product.variantColors;
      if (colors.isNotEmpty) return colors;
    } catch (e) {
      // Fallback to regular colors
    }
    return widget.product.colors;
  }

  // Safely get variant sizes
  List<String> _getSizes() {
    try {
      final sizes = widget.product.variantSizes;
      if (sizes.isNotEmpty) return sizes;
    } catch (e) {
      // Fallback to regular sizes
    }
    return widget.product.sizes;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isDesktop = screenWidth > 1024;
    final authState = ref.watch(authServiceProvider);
    final isPreview =
      !authState.isAuthenticated || authState.pendingRegistrationFee;

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Header with Title, Rating, and Price
          _buildModernProductHeader(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Stock Status & Delivery Info
          _buildStockAndDeliveryBadges(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Variant Selection (Color & Size)
          if (_hasVariants()) ...[
            _buildVariantSelection(theme),
            SizedBox(height: AppDesignSystem.spaceLG),
          ],

          // Quantity Selector
          _buildQuantitySelector(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          if (isDesktop) ...[
            _buildSellerContactSection(isPreview: isPreview),
            SizedBox(height: AppDesignSystem.spaceLG),
          ],

          // Action Buttons (Add to Cart, Buy Now, Wishlist)
          _buildActionButtons(theme),
          SizedBox(height: AppDesignSystem.spaceXL),

          // Product Features/Highlights
          if (widget.product.features.isNotEmpty) _buildProductFeatures(theme),

          // Expandable Sections
          _buildExpandableDescription(theme),
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildExpandableSpecifications(theme),
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildExpandableShipping(theme),
          SizedBox(height: AppDesignSystem.spaceXL),

          // Trust Indicators
          _buildTrustIndicators(theme),
          SizedBox(height: AppDesignSystem.spaceXL),

          // Style It With Section (Related Products)
          _buildStyleItWithSection(widget.product, theme),
          SizedBox(height: AppDesignSystem.spaceXL),

          // Reviews Section - only show on non-desktop screens
          if (!isDesktop) ReviewsSection(productId: widget.product.id),
        ],
      ),
    );
  }

  // ========== MODERN UI COMPONENTS ==========

  Widget _buildModernProductHeader(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.product.brand.isNotEmpty)
          Text(
            widget.product.brand.toUpperCase(),
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              letterSpacing: 1.5,
            ),
          ),
        SizedBox(height: AppDesignSystem.spaceXS),

        // Title and price on one line for a cleaner, modern hierarchy.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                widget.product.name,
                style: AppDesignSystem.headlineSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),
            PriceDisplay(
              widget.product.finalPrice,
              sourceCurrency: 'USD',
              style: AppDesignSystem.headlineMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppDesignSystem.warmBrown,
              ),
            ),
          ],
        ),
        SizedBox(height: AppDesignSystem.spaceXS),

        Text(
          widget.product.isVerifiedSeller
              ? 'By Verified Seller - Ethiopia'
              : 'By Seller - Ethiopia',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceSM),

        Row(
          children: [
            _buildStarRating(widget.product.rating),
            SizedBox(width: AppDesignSystem.spaceXS),
            Text(
              '${widget.product.rating.toStringAsFixed(1)} (${widget.product.numReviews} reviews)',
              style: AppDesignSystem.labelMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),

        if (widget.product.discount != null && widget.product.discount! > 0) ...[
          SizedBox(height: AppDesignSystem.spaceSM),
          Row(
            children: [
              PriceDisplay(
                widget.product.price,
                sourceCurrency: 'USD',
                style: AppDesignSystem.bodyMedium.copyWith(
                  decoration: TextDecoration.lineThrough,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceXS,
                  vertical: AppDesignSystem.space1,
                ),
                decoration: BoxDecoration(
                  color: AppDesignSystem.error,
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                ),
                child: Text(
                  '-${widget.product.discountPercentage.toStringAsFixed(0)}%',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.onError,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],

        if (widget.product.isOnSale)
          Padding(
            padding: EdgeInsets.only(top: AppDesignSystem.spaceXS),
            child: Text(
              '30-90% Off Sitewide! Prices as Marked',
              style: AppDesignSystem.labelMedium.copyWith(
                color: AppDesignSystem.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerContactSection({required bool isPreview}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.warmBeigeLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isPreview) ...[
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                  ),
                  child: Icon(
                    Icons.lock_outline,
                    size: 16,
                    color: AppDesignSystem.warmBrown,
                  ),
                ),
                SizedBox(width: AppDesignSystem.spaceXS),
                Text(
                  'Contact This Seller - Members Only',
                  style: AppDesignSystem.titleSmall.copyWith(
                    color: AppDesignSystem.warmBrown,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              'Join to connect directly with verified Ethiopian sellers.',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
          ],
          
          // Call and Chat buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isPreview ? null : widget.onCallSeller,
                  icon: Icon(
                    isPreview ? Icons.lock_outline : Icons.call,
                  ),
                  label: Text(isPreview ? 'Call - Members Only' : 'Call'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.warmBrown,
                    side: BorderSide(
                      color: isPreview
                          ? AppDesignSystem.warmBeigeLight
                          : AppDesignSystem.warmBrown,
                    ),
                  ),
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isPreview ? null : widget.onChatSeller,
                  icon: Icon(
                    isPreview ? Icons.lock_outline : Icons.chat_bubble_outline,
                  ),
                  label: Text(isPreview ? 'Chat - Members Only' : 'Chat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.warmBrown,
                    side: BorderSide(
                      color: isPreview
                          ? AppDesignSystem.warmBeigeLight
                          : AppDesignSystem.warmBrown,
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          if (isPreview) ...[
            SizedBox(height: AppDesignSystem.spaceMD),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final authState = ref.read(authServiceProvider);
                  final isLoggedInPendingPayment =
                      authState.user != null && authState.pendingRegistrationFee;
                  context.push(
                    isLoggedInPendingPayment ? '/registration-fee' : '/register',
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmBrown,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Become a Member - \$10/Year'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return Icon(Icons.star, color: Colors.amber[700], size: 18);
        } else if (index < rating) {
          return Icon(Icons.star_half, color: Colors.amber[700], size: 18);
        } else {
          return Icon(Icons.star_border, color: Colors.amber[700], size: 18);
        }
      }),
    );
  }

  Widget _buildStockAndDeliveryBadges(ThemeData theme) {
    return Wrap(
      spacing: AppDesignSystem.spaceSM,
      runSpacing: AppDesignSystem.spaceSM,
      children: [
        // Stock Status
        _buildInfoBadge(
          icon: Icons.inventory_2_outlined,
          label:
              widget.product.isInStock
                  ? 'In Stock (${widget.product.countInStock})'
                  : 'Out of Stock',
          color:
              widget.product.isInStock
                  ? AppDesignSystem.success
                  : AppDesignSystem.error,
          backgroundColor:
              widget.product.isInStock
                  ? AppDesignSystem.successContainer
                  : AppDesignSystem.errorContainer,
        ),

        // Fast Delivery
        if (widget.product.isFastDelivery)
          _buildInfoBadge(
            icon: Icons.local_shipping_outlined,
            label: 'Fast Delivery',
            color: AppDesignSystem.info,
            backgroundColor: AppDesignSystem.infoContainer,
          ),

        // Free Shipping
        if (widget.product.isFreeShipping)
          _buildInfoBadge(
            icon: Icons.card_giftcard_outlined,
            label: 'Free Shipping',
            color: AppDesignSystem.success,
            backgroundColor: AppDesignSystem.successContainer,
          ),

        // New Arrival
        if (widget.product.isNewArrival)
          _buildInfoBadge(
            icon: Icons.fiber_new,
            label: 'New Arrival',
            color: AppDesignSystem.warning,
            backgroundColor: AppDesignSystem.warningContainer,
          ),
      ],
    );
  }

  Widget _buildInfoBadge({
    required IconData icon,
    required String label,
    required Color color,
    required Color backgroundColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceSM,
        vertical: AppDesignSystem.spaceXS,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            label,
            style: AppDesignSystem.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantSelection(ThemeData theme) {
    final colors = _getColors();
    final sizes = _getSizes();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color Selection
        if (colors.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Color: ${_selectedColor ?? "Select"}',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: () {
                  // Show color guide or more colors
                },
                child: Text(
                  'View Guide',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceSM,
            children:
                colors.map((color) {
                  final isSelected = _selectedColor == color;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedColor = color;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceMD,
                        vertical: AppDesignSystem.spaceSM,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? AppDesignSystem.primary
                                : AppDesignSystem.surface,
                        border: Border.all(
                          color:
                              isSelected
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusSM,
                        ),
                      ),
                      child: Text(
                        color,
                        style: AppDesignSystem.labelMedium.copyWith(
                          color:
                              isSelected
                                  ? AppDesignSystem.onPrimary
                                  : AppDesignSystem.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
        ],

        // Size Selection
        if (sizes.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Size: ${_selectedSize ?? "Select"}',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: () {
                  _showSizeGuide(context);
                },
                child: Text(
                  'Size Guide',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Wrap(
            spacing: AppDesignSystem.spaceXS,
            runSpacing: AppDesignSystem.spaceXS,
            children:
                sizes.map((size) {
                  final isSelected = _selectedSize == size;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedSize = size;
                      });
                    },
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 48),
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.spaceSM,
                        vertical: AppDesignSystem.spaceSM,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? AppDesignSystem.primary
                                : AppDesignSystem.surface,
                        border: Border.all(
                          color:
                              isSelected
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusSM,
                        ),
                      ),
                      child: Text(
                        size,
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.labelMedium.copyWith(
                          color:
                              isSelected
                                  ? AppDesignSystem.onPrimary
                                  : AppDesignSystem.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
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

  void _showSizeGuide(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppDesignSystem.radiusLG),
                topRight: Radius.circular(AppDesignSystem.radiusLG),
              ),
            ),
            child: Column(
              children: [
                // Handle bar
                Container(
                  margin: EdgeInsets.symmetric(
                    vertical: AppDesignSystem.spaceSM,
                  ),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.outline,
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusFull,
                    ),
                  ),
                ),
                // Title
                Padding(
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: Text(
                    'Size Guide',
                    style: AppDesignSystem.headlineSmall.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Size chart content
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Standard Sizing',
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                        _buildSizeTable(),
                        SizedBox(height: AppDesignSystem.spaceLG),
                        Text(
                          'How to Measure',
                          style: AppDesignSystem.titleMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          'Use a flexible measuring tape and measure around the fullest part of your body. Keep the tape snug but not tight.',
                          style: AppDesignSystem.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildSizeTable() {
    return Table(
      border: TableBorder.all(color: AppDesignSystem.outline),
      children: [
        TableRow(
          decoration: BoxDecoration(color: AppDesignSystem.surfaceContainer),
          children: [
            _buildTableCell('Size', isHeader: true),
            _buildTableCell('Bust', isHeader: true),
            _buildTableCell('Waist', isHeader: true),
            _buildTableCell('Hips', isHeader: true),
          ],
        ),
        TableRow(
          children: [
            _buildTableCell('XS'),
            _buildTableCell('32-34"'),
            _buildTableCell('24-26"'),
            _buildTableCell('34-36"'),
          ],
        ),
        TableRow(
          children: [
            _buildTableCell('S'),
            _buildTableCell('34-36"'),
            _buildTableCell('26-28"'),
            _buildTableCell('36-38"'),
          ],
        ),
        TableRow(
          children: [
            _buildTableCell('M'),
            _buildTableCell('36-38"'),
            _buildTableCell('28-30"'),
            _buildTableCell('38-40"'),
          ],
        ),
        TableRow(
          children: [
            _buildTableCell('L'),
            _buildTableCell('38-40"'),
            _buildTableCell('30-32"'),
            _buildTableCell('40-42"'),
          ],
        ),
      ],
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: EdgeInsets.all(AppDesignSystem.spaceXS),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style:
            isHeader
                ? AppDesignSystem.labelMedium.copyWith(
                  fontWeight: FontWeight.bold,
                )
                : AppDesignSystem.bodySmall,
      ),
    );
  }

  Widget _buildQuantitySelector(ThemeData theme) {
    return Row(
      children: [
        Text(
          'Quantity:',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(width: AppDesignSystem.spaceMD),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppDesignSystem.outline),
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 18),
                onPressed:
                    _quantity > 1
                        ? () {
                          setState(() {
                            _quantity--;
                          });
                        }
                        : null,
                padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                constraints: const BoxConstraints(),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 40),
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceSM,
                ),
                child: Text(
                  _quantity.toString(),
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add, size: 18),
                onPressed:
                    _quantity < widget.product.countInStock
                        ? () {
                          setState(() {
                            _quantity++;
                          });
                        }
                        : null,
                padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
        const Spacer(),
        Text(
          '${widget.product.countInStock} available',
          style: AppDesignSystem.labelSmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    final isInWishlist = ref
        .watch(wishlistProvider)
        .isInWishlist(widget.product.id);

    return Column(
      children: [
        // Add to Cart Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed:
                widget.product.isInStock && !_addingToCart
                    ? _handleAddToCart
                    : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.primary,
              foregroundColor: AppDesignSystem.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              elevation: 0,
            ),
            child:
                _addingToCart
                    ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: const AlwaysStoppedAnimation(
                          AppDesignSystem.onPrimary,
                        ),
                      ),
                    )
                    : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 20),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Text(
                          'Add to Cart',
                          style: AppDesignSystem.titleMedium.copyWith(
                            color: AppDesignSystem.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceSM),

        // Secondary Actions Row
        Row(
          children: [
            // Buy Now Button
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: widget.product.isInStock ? _handleBuyNow : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                    side: const BorderSide(color: AppDesignSystem.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                    ),
                  ),
                  child: Text(
                    'Buy Now',
                    style: AppDesignSystem.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),

            // Wishlist Button
            SizedBox(
              height: 52,
              width: 52,
              child: OutlinedButton(
                onPressed: !_addingToWishlist ? _handleToggleWishlist : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      isInWishlist
                          ? AppDesignSystem.error
                          : AppDesignSystem.primary,
                  side: BorderSide(
                    color:
                        isInWishlist
                            ? AppDesignSystem.error
                            : AppDesignSystem.outline,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusMD,
                    ),
                  ),
                  padding: EdgeInsets.zero,
                ),
                child:
                    _addingToWishlist
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_border,
                          size: 22,
                        ),
              ),
            ),

            // Share Button
            SizedBox(width: AppDesignSystem.spaceXS),
            SizedBox(
              height: 52,
              width: 52,
              child: OutlinedButton(
                onPressed: () => widget.shareProductCallback(widget.product),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppDesignSystem.primary,
                  side: const BorderSide(color: AppDesignSystem.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusMD,
                    ),
                  ),
                  padding: EdgeInsets.zero,
                ),
                child: const Icon(Icons.share_outlined, size: 22),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _handleAddToCart() async {
    // Validate selections
    final sizes = _getSizes();
    final colors = _getColors();

    if (sizes.isNotEmpty && _selectedSize == null) {
      _showSelectionError('Please select a size');
      return;
    }
    if (colors.isNotEmpty && _selectedColor == null) {
      _showSelectionError('Please select a color');
      return;
    }

    setState(() {
      _addingToCart = true;
    });

    try {
      final cartItem = widget.createCartItemCallback(widget.product, _quantity);
      await ref.read(cartProviderNotifier.notifier).addToCart(cartItem);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added $_quantity item(s) to cart'),
            backgroundColor: AppDesignSystem.success,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'View Cart',
              textColor: AppDesignSystem.onSuccess,
              onPressed: () {
                // Navigate to cart
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to add to cart'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _addingToCart = false;
        });
      }
    }
  }

  void _handleBuyNow() {
    // Implement buy now logic
    _handleAddToCart().then((_) {
      // Navigate to checkout
    });
  }

  Future<void> _handleToggleWishlist() async {
    setState(() {
      _addingToWishlist = true;
    });

    try {
      final wishlistNotifier = ref.read(wishlistProvider.notifier);
      final isInWishlist = ref
          .read(wishlistProvider)
          .isInWishlist(widget.product.id);

      if (isInWishlist) {
        await wishlistNotifier.removeFromWishlist(widget.product.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Removed from wishlist'),
              backgroundColor: AppDesignSystem.info,
            ),
          );
        }
      } else {
        final cartItem = widget.createCartItemCallback(widget.product, 1);
        await wishlistNotifier.addToWishlist(cartItem);

        final authState = ref.read(authServiceProvider);
        if (!authState.isAuthenticated && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              LoginPromotionalSheet.show(context);
            }
          });
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Added to wishlist'),
              backgroundColor: AppDesignSystem.success,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update wishlist'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _addingToWishlist = false;
        });
      }
    }
  }

  void _showSelectionError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppDesignSystem.warning,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildProductFeatures(ThemeData theme) {
    return Container(
      margin: EdgeInsets.only(bottom: AppDesignSystem.spaceLG),
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_outline, size: 20),
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                'Key Features',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          // Show features if available, otherwise show "no data" message
          if (widget.product.features.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppDesignSystem.spaceSM),
              child: Text(
                'No feature information available',
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            ...widget.product.features
                .take(5)
                .map(
                  (feature) => Padding(
                    padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppDesignSystem.success,
                        ),
                        SizedBox(width: AppDesignSystem.spaceXS),
                        Expanded(
                          child: Text(
                            feature,
                            style: AppDesignSystem.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildExpandableDescription(ThemeData theme) {
    return _buildExpandableSection(
      title: 'Description',
      icon: Icons.description_outlined,
      isExpanded: _isDescriptionExpanded,
      onTap: () {
        setState(() {
          _isDescriptionExpanded = !_isDescriptionExpanded;
        });
      },
      child: Text(
        widget.product.description,
        style: AppDesignSystem.bodyMedium.copyWith(height: 1.6),
      ),
    );
  }

  Widget _buildExpandableSpecifications(ThemeData theme) {
    // Check if there's any specification data available
    final hasSpecs =
        widget.product.material.isNotEmpty ||
        widget.product.style.isNotEmpty ||
        widget.product.brand.isNotEmpty ||
        widget.product.category.isNotEmpty ||
        widget.product.sku != null ||
        widget.product.specifications.isNotEmpty;

    return _buildExpandableSection(
      title: 'Specifications',
      icon: Icons.list_alt,
      isExpanded: _isSpecsExpanded,
      onTap: () {
        setState(() {
          _isSpecsExpanded = !_isSpecsExpanded;
        });
      },
      child:
          hasSpecs
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.product.material.isNotEmpty)
                    _buildSpecRow('Material', widget.product.material),
                  if (widget.product.style.isNotEmpty)
                    _buildSpecRow('Style', widget.product.style),
                  if (widget.product.brand.isNotEmpty)
                    _buildSpecRow('Brand', widget.product.brand),
                  if (widget.product.category.isNotEmpty)
                    _buildSpecRow('Category', widget.product.category),
                  if (widget.product.sku != null)
                    _buildSpecRow('SKU', widget.product.sku!),
                  ...widget.product.specifications.map(
                    (spec) => Padding(
                      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check,
                            size: 16,
                            color: AppDesignSystem.success,
                          ),
                          SizedBox(width: AppDesignSystem.spaceXS),
                          Expanded(child: Text(spec)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
              : Padding(
                padding: EdgeInsets.symmetric(
                  vertical: AppDesignSystem.spaceSM,
                ),
                child: Text(
                  'No specification information available',
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppDesignSystem.bodyMedium)),
        ],
      ),
    );
  }

  Widget _buildExpandableShipping(ThemeData theme) {
    return _buildExpandableSection(
      title: 'Shipping & Returns',
      icon: Icons.local_shipping_outlined,
      isExpanded: _isShippingExpanded,
      onTap: () {
        setState(() {
          _isShippingExpanded = !_isShippingExpanded;
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Show free shipping info if available
          if (widget.product.isFreeShipping)
            Row(
              children: [
                const Icon(
                  Icons.local_shipping,
                  color: AppDesignSystem.success,
                  size: 20,
                ),
                SizedBox(width: AppDesignSystem.spaceXS),
                Expanded(
                  child: Text(
                    'FREE Shipping Available',
                    style: AppDesignSystem.labelLarge.copyWith(
                      color: AppDesignSystem.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          if (widget.product.isFreeShipping)
            SizedBox(height: AppDesignSystem.spaceMD),

          // Generic shipping message (no hardcoded data)
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceContainer,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              border: Border.all(color: AppDesignSystem.outline),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppDesignSystem.primary,
                  size: 20,
                ),
                SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(
                  child: Text(
                    'Contact us for shipping estimates and delivery times',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          const Divider(height: 1),
          SizedBox(height: AppDesignSystem.spaceMD),
          Row(
            children: [
              const Icon(
                Icons.cached,
                color: AppDesignSystem.success,
                size: 20,
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
              Expanded(
                child: Text(
                  'Returns Policy Available - Contact Support',
                  style: AppDesignSystem.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            'Items must be unworn and in original packaging with tags attached.',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppDesignSystem.outline),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, size: 22),
            title: Text(
              title,
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Icon(
              isExpanded ? Icons.expand_less : Icons.expand_more,
              size: 24,
            ),
            onTap: onTap,
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceMD,
              vertical: AppDesignSystem.spaceXS,
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: child,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrustIndicators(ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.infoContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.info.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user,
                color: AppDesignSystem.info,
                size: 20,
              ),
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                'Why Shop With Us',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Row(
            children: [
              Expanded(
                child: _buildTrustItem(
                  icon: Icons.security,
                  label: 'Secure\nPayment',
                ),
              ),
              Expanded(
                child: _buildTrustItem(
                  icon: Icons.local_shipping,
                  label: 'Fast\nDelivery',
                ),
              ),
              Expanded(
                child: _buildTrustItem(
                  icon: Icons.verified,
                  label: 'Authentic\nProducts',
                ),
              ),
              Expanded(
                child: _buildTrustItem(
                  icon: Icons.support_agent,
                  label: '24/7\nSupport',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrustItem({required IconData icon, required String label}) {
    return Column(
      children: [
        Icon(icon, color: AppDesignSystem.info, size: 28),
        SizedBox(height: AppDesignSystem.spaceXS),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppDesignSystem.labelSmall.copyWith(height: 1.3),
        ),
      ],
    );
  }

  Widget _buildStyleItWithSection(Product product, ThemeData theme) {
    return FutureBuilder<List<Product>>(
      future: _fetchRelatedProducts(product.category),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonLoading.productGrid(
            crossAxisCount: 1,
            itemCount: 4,
            aspectRatio: 1.5,
          );
        } else if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final relatedProducts = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You May Also Like',
              style: AppDesignSystem.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            SizedBox(
              height: 220,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: relatedProducts.length,
                itemBuilder: (context, index) {
                  final relatedProduct = relatedProducts[index];
                  return Padding(
                    padding: EdgeInsets.only(right: AppDesignSystem.spaceMD),
                    child: SizedBox(
                      width: 160,
                      child: ProductCard(
                        id: relatedProduct.id,
                        name: relatedProduct.name,
                        description: relatedProduct.description,
                        price: relatedProduct.price,
                        imageUrl:
                            relatedProduct.images.isNotEmpty
                                ? relatedProduct.images.first
                                : relatedProduct.imageUrl,
                        category: relatedProduct.category,
                        color: relatedProduct.colors,
                        images: relatedProduct.images,
                        brand: relatedProduct.brand,
                        countInStock: relatedProduct.stock,
                        rating: relatedProduct.rating,
                        numReviews: relatedProduct.reviewCount,
                        material: relatedProduct.material,
                        discount: relatedProduct.discount ?? 0,
                        isNew: false,
                        isFavorite: ref
                            .read(wishlistProvider)
                            .isInWishlist(relatedProduct.id),
                        onPress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => ProductDetailScreen(
                                    productId: relatedProduct.id,
                                  ),
                            ),
                          );
                        },
                        onFavorite: () async {
                          final wishlistNotifier = ref.read(
                            wishlistProvider.notifier,
                          );
                          final isInWishlist = ref
                              .read(wishlistProvider)
                              .isInWishlist(relatedProduct.id);

                          if (isInWishlist) {
                            wishlistNotifier.removeFromWishlist(
                              relatedProduct.id,
                            );
                          } else {
                            wishlistNotifier.addToWishlist(
                              _createCartItem(relatedProduct, 1),
                            );
                          }
                        },
                        onAddToCart: () {
                          final cartItem = _createCartItem(relatedProduct, 1);
                          ref
                              .read(cartProviderNotifier.notifier)
                              .addToCart(cartItem);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Added to cart')),
                            );
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<List<Product>> _fetchRelatedProducts(String category) async {
    final productService = ProductService();
    final products = await productService.fetchProductsByCategory(category);
    return products.take(10).toList();
  }

  CartItem _createCartItem(Product product, int quantity) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: quantity,
      imageUrl: product.imageUrl,
      description: product.description,
      category: product.category,
      color: product.colors,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );
  }
}
