import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/reviews/presentation/reviews/reviews_section.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/widgets/auth_action_buttons.dart';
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
  {
  static const double _sizeGuideHeightFactor = 0.7;

  static const Map<String, Color> _namedColorMap = {
    'black': Colors.black,
    'white': Colors.white,
    'red': Colors.red,
    'blue': Colors.blue,
    'green': Colors.green,
    'yellow': Colors.yellow,
    'gray': Colors.grey,
    'grey': Colors.grey,
    'brown': Colors.brown,
    'pink': Colors.pink,
    'orange': Colors.orange,
    'purple': Colors.purple,
    'teal': Colors.teal,
  };

  static const List<List<String>> _sizeGuideRows = [
    ['XS', '32-34"', '24-26"', '34-36"'],
    ['S', '34-36"', '26-28"', '36-38"'],
    ['M', '36-38"', '28-30"', '38-40"'],
    ['L', '38-40"', '30-32"', '40-42"'],
  ];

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
    // Pre-select first available size and color if variants exist
    final sizes = _getSizes();
    if (sizes.isNotEmpty) {
      _selectedSize = sizes.first;
    }

    final colors = _getColors();
    if (colors.isNotEmpty) {
      _selectedColor = colors.first;
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Helper method to safely check if product has variants
  bool _hasVariants() {
    return _getColors().isNotEmpty || _getSizes().isNotEmpty;
  }

  // Returns normalized color options from variants.
  List<String> _getColors() {
    return const <String>[];
  }

  // Returns normalized size options from variants.
  List<String> _getSizes() {
    return const <String>[];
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
          // Product summary: title, rating, price
          _buildModernProductHeader(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Seller information card
          _buildSellerInfoCard(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Product details
          _buildProductDetailsCard(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Customer reviews preview
          _buildReviewsPreviewCard(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Shop information
          _buildShopInfoCard(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Stock Status & Delivery Info
          _buildStockAndDeliveryBadges(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Variant Selection (Color & Size)
          if (_hasVariants()) ...[
            _buildVariantSelection(theme),
            SizedBox(height: AppDesignSystem.spaceLG),
          ],

          // Quantity selector + purchase actions
          _buildQuantitySelector(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Action Buttons (Add to Cart, Buy Now, Wishlist)
          _buildActionButtons(theme),
          SizedBox(height: AppDesignSystem.spaceLG),

          _buildSellerContactSection(isPreview: isPreview),
          SizedBox(height: AppDesignSystem.spaceXL),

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

          // Reviews Section - only show on non-desktop screens
          if (!isDesktop) ReviewsSection(productId: widget.product.id),
        ],
      ),
    );
  }

  // ========== MODERN UI COMPONENTS ==========

  Widget _buildModernProductHeader(ThemeData theme) {
    final ratingText =
        '${widget.product.rating.toStringAsFixed(1)} (${widget.product.numReviews} reviews)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Brand label
        if (widget.product.brand.isNotEmpty)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceSM,
              vertical: AppDesignSystem.space1,
            ),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            ),
            child: Text(
              widget.product.brand.toUpperCase(),
              style: AppDesignSystem.labelSmall.copyWith(
                color: AppDesignSystem.primary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Title only (larger, cleaner)
        Text(
          widget.product.name,
          style: AppDesignSystem.headlineMedium.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.3,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Rating directly below title
        Row(
          children: [
            _buildStarRating(widget.product.rating),
            SizedBox(width: AppDesignSystem.spaceXS),
            Text(
              ratingText,
              style: AppDesignSystem.labelLarge.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Price emphasized
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            PriceDisplay(
              widget.product.finalPrice,
              sourceCurrency: widget.product.currency,
              style: AppDesignSystem.displaySmall.copyWith(
                fontWeight: FontWeight.bold,
                color: AppDesignSystem.primary,
              ),
            ),
            if (widget.product.discount != null &&
                widget.product.discount! > 0) ...[
              SizedBox(width: AppDesignSystem.spaceMD),
              PriceDisplay(
                widget.product.price,
                sourceCurrency: widget.product.currency,
                style: AppDesignSystem.titleLarge.copyWith(
                  decoration: TextDecoration.lineThrough,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceSM,
                  vertical: AppDesignSystem.spaceXS,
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
          ],
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Verified seller badge
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceSM,
            vertical: AppDesignSystem.spaceXS,
          ),
          decoration: BoxDecoration(
            color: AppDesignSystem.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            border: Border.all(
              color: AppDesignSystem.success.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified, size: 16, color: AppDesignSystem.success),
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                widget.product.isVerifiedSeller ? 'Verified Seller' : 'Trusted Seller',
                style: AppDesignSystem.labelMedium.copyWith(
                  color: AppDesignSystem.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),

        if (widget.product.isOnSale)
          Padding(
            padding: EdgeInsets.only(top: AppDesignSystem.spaceSM),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceSM,
                vertical: AppDesignSystem.spaceXS,
              ),
              decoration: BoxDecoration(
                color: AppDesignSystem.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                border: Border.all(
                  color: AppDesignSystem.error.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '⚡ Limited Time Offer - Prices as Marked',
                style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerInfoCard(ThemeData theme) {
    final phone = (widget.product.sellerPhone?.isNotEmpty ?? false)
        ? widget.product.sellerPhone!
        : '0911121314';
    final instagramHandle = _normalizedInstagramHandle();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Seller Information',
            style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildDetailRow('Brand / Maker', widget.product.manufacturer.isNotEmpty ? widget.product.manufacturer : widget.product.brand),
          _buildDetailRow('Verification', widget.product.isVerifiedSeller ? 'Verified Seller' : 'Trusted Seller'),
          _buildContactRow(icon: Icons.phone_outlined, label: 'Contact phone', value: phone, onTap: widget.onCallSeller),
          if (instagramHandle != null)
            _buildContactRow(
              icon: Icons.alternate_email,
              label: 'Instagram',
              value: '@$instagramHandle',
              onTap: () => _openInstagram(instagramHandle),
            ),
          if ((widget.product.sellerWebsite?.isNotEmpty ?? false))
            _buildContactRow(
              icon: Icons.language_outlined,
              label: 'Website',
              value: widget.product.sellerWebsite!,
              onTap: () => _openWebsite(widget.product.sellerWebsite!),
            ),
        ],
      ),
    );
  }

  Widget _buildProductDetailsCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Product Details', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildDetailRow('Material', widget.product.material.isNotEmpty ? widget.product.material : 'Not specified'),
          _buildDetailRow('Style', widget.product.style.isNotEmpty ? widget.product.style : 'Not specified'),
          _buildDetailRow('Occasion', widget.product.occasion.isNotEmpty ? widget.product.occasion.join(', ') : 'Not specified'),
          _buildDetailRow('Shop Description', widget.product.description),
        ],
      ),
    );
  }

  Widget _buildReviewsPreviewCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Customer Reviews', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: AppDesignSystem.spaceSM),
          Row(
            children: [
              _buildStarRating(widget.product.rating),
              SizedBox(width: AppDesignSystem.spaceXS),
              Text(
                '${widget.product.rating.toStringAsFixed(1)} average • ${widget.product.numReviews} reviews',
                style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          ..._reviewPreviewTexts().map(_buildReviewPreviewItem),
          SizedBox(height: AppDesignSystem.spaceSM),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _openAllReviewsSheet,
              icon: const Icon(Icons.reviews_outlined, size: 18),
              label: const Text('View All Reviews'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopInfoCard(ThemeData theme) {
    final shopName = (widget.product.sellerName?.isNotEmpty ?? false)
        ? widget.product.sellerName!
        : 'Semasew Design Shop';
    final phone = (widget.product.sellerPhone?.isNotEmpty ?? false)
        ? widget.product.sellerPhone!
        : '0911121314';
    final instagramHandle = _normalizedInstagramHandle();
    final shopDescription = widget.product.description;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Shop Information', style: AppDesignSystem.titleMedium.copyWith(fontWeight: FontWeight.w700)),
          SizedBox(height: AppDesignSystem.spaceSM),
          _buildDetailRow('Shop name', shopName),
          _buildDetailRow('Shop description', shopDescription),
          if (instagramHandle != null)
            _buildContactRow(
              icon: Icons.alternate_email,
              label: 'Instagram',
              value: '@$instagramHandle',
              onTap: () => _openInstagram(instagramHandle),
            ),
          if ((widget.product.sellerWebsite?.isNotEmpty ?? false))
            _buildContactRow(
              icon: Icons.language_outlined,
              label: 'Website',
              value: widget.product.sellerWebsite!,
              onTap: () => _openWebsite(widget.product.sellerWebsite!),
            ),
          _buildContactRow(icon: Icons.phone_outlined, label: 'Contact phone', value: phone, onTap: widget.onCallSeller),
        ],
      ),
    );
  }

  String? _normalizedInstagramHandle() {
    final raw = widget.product.sellerInstagram?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw.startsWith('@') ? raw.substring(1) : raw;
  }

  List<String> _reviewPreviewTexts() {
    final reviewTexts = widget.product.reviews
        .map((r) => r.comment.trim())
        .where((c) => c.isNotEmpty)
        .take(2)
        .toList();
    if (reviewTexts.isNotEmpty) {
      return reviewTexts;
    }
    return const ['No written reviews yet. Be the first to review this product.'];
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppDesignSystem.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppDesignSystem.primary),
            SizedBox(width: AppDesignSystem.spaceXS),
            Text('$label: ', style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
            Expanded(
              child: Text(
                value,
                style: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.primary,
                  decoration: onTap != null ? TextDecoration.underline : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewPreviewItem(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.chat_bubble_outline, size: 16, color: AppDesignSystem.onSurfaceVariant),
          SizedBox(width: AppDesignSystem.spaceXS),
          Expanded(child: Text(text, style: AppDesignSystem.bodySmall)),
        ],
      ),
    );
  }

  void _openAllReviewsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: ReviewsSection(productId: widget.product.id),
        );
      },
    );
  }

  Future<void> _openInstagram(String handle) async {
    final uri = Uri.parse('https://instagram.com/$handle');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openWebsite(String website) async {
    final normalized = website.startsWith('http') ? website : 'https://$website';
    final uri = Uri.parse(normalized);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  bool _isFreeShipping() {
    return widget.product.discountPercentage >= 20;
  }

  bool _isFastDelivery() {
    return widget.product.isNewArrival || widget.product.isBestseller;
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
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusSM,
                    ),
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
                  icon: Icon(isPreview ? Icons.lock_outline : Icons.call),
                  label: Text(isPreview ? 'Call - Members Only' : 'Call'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.warmBrown,
                    side: BorderSide(
                      color:
                          isPreview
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
                      color:
                          isPreview
                              ? AppDesignSystem.warmBeigeLight
                              : AppDesignSystem.warmBrown,
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (isPreview) ...[const AuthActionButtons()],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main status card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
          decoration: BoxDecoration(
            color:
                widget.product.isInStock
                    ? AppDesignSystem.successContainer
                    : AppDesignSystem.errorContainer,
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
            border: Border.all(
              color:
                  widget.product.isInStock
                      ? AppDesignSystem.success
                      : AppDesignSystem.error,
            ),
          ),
          child: Row(
            children: [
              Icon(
                widget.product.isInStock
                    ? Icons.check_circle
                    : Icons.cancel_outlined,
                color:
                    widget.product.isInStock
                        ? AppDesignSystem.success
                        : AppDesignSystem.error,
                size: 24,
              ),
              SizedBox(width: AppDesignSystem.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.product.isInStock ? 'In Stock' : 'Out of Stock',
                      style: AppDesignSystem.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color:
                            widget.product.isInStock
                                ? AppDesignSystem.onSurface
                                : AppDesignSystem.error,
                      ),
                    ),
                    if (widget.product.isInStock)
                      Text(
                        '${widget.product.countInStock} units available - Order before they\'re gone!',
                        style: AppDesignSystem.bodySmall.copyWith(
                          color:
                              widget.product.isInStock
                                  ? AppDesignSystem.onSurface
                                  : AppDesignSystem.error,
                        ),
                      )
                    else
                      Text(
                        'Notify me when back in stock',
                        style: AppDesignSystem.bodySmall.copyWith(
                          color:
                              widget.product.isInStock
                                  ? AppDesignSystem.onSurface
                                  : AppDesignSystem.error,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Shipping & Delivery Info
        if (_isFastDelivery() ||
          _isFreeShipping() ||
            widget.product.isNewArrival) ...[
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceSM,
            children: [
              if (_isFastDelivery())
                _buildDeliveryBadge(
                  icon: Icons.local_shipping_outlined,
                  label: 'Fast Delivery',
                  color: AppDesignSystem.info,
                ),
              if (_isFreeShipping())
                _buildDeliveryBadge(
                  icon: Icons.card_giftcard_outlined,
                  label: 'Free Shipping',
                  color: AppDesignSystem.success,
                ),
              if (widget.product.isNewArrival)
                _buildDeliveryBadge(
                  icon: Icons.fiber_new,
                  label: 'New Arrival',
                  color: AppDesignSystem.warning,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDeliveryBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceMD,
        vertical: AppDesignSystem.spaceSM,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            label,
            style: AppDesignSystem.labelMedium.copyWith(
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
                'Color',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_selectedColor != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppDesignSystem.radiusSM,
                    ),
                  ),
                  child: Text(
                    _selectedColor!,
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Wrap(
            spacing: AppDesignSystem.spaceMD,
            runSpacing: AppDesignSystem.spaceMD,
            children:
                colors.map((color) {
                  final isSelected = _selectedColor == color;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedColor = color;
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Color circle
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  isSelected
                                      ? AppDesignSystem.primary
                                      : AppDesignSystem.outline,
                              width: isSelected ? 3 : 2,
                            ),
                            boxShadow:
                                isSelected
                                    ? [
                                      BoxShadow(
                                        color: AppDesignSystem.primary
                                            .withValues(alpha: 0.3),
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                    : null,
                          ),
                          child: Container(
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _getColorFromString(color),
                            ),
                            child:
                                isSelected
                                    ? Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 24,
                                    )
                                    : null,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceXS),
                        Text(
                          color,
                          style: AppDesignSystem.labelSmall.copyWith(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }).toList(),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),
        ],

        // Size Selection
        if (sizes.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Size',
                style: AppDesignSystem.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () {
                  _showSizeGuide(context);
                },
                child: Text(
                  'Size Guide',
                  style: AppDesignSystem.labelMedium.copyWith(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          Wrap(
            spacing: AppDesignSystem.spaceMD,
            runSpacing: AppDesignSystem.spaceMD,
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
                      constraints: BoxConstraints(minWidth: 56, minHeight: 56),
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
                          width: isSelected ? 2 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.radiusMD,
                        ),
                        boxShadow:
                            isSelected
                                ? [
                                  BoxShadow(
                                    color: AppDesignSystem.primary.withValues(
                                      alpha: 0.2,
                                    ),
                                    blurRadius: 8,
                                    spreadRadius: 0,
                                  ),
                                ]
                                : null,
                      ),
                      child: Text(
                        size,
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.labelLarge.copyWith(
                          color:
                              isSelected
                                  ? AppDesignSystem.onPrimary
                                  : AppDesignSystem.onSurface,
                          fontWeight: FontWeight.w700,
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

  // Helper function to convert color names to Color objects
  Color _getColorFromString(String colorName) {
    final normalized = colorName.trim().toLowerCase();
    final namedColor = _namedColorMap[normalized];
    if (namedColor != null) {
      return namedColor;
    }

    if (normalized.startsWith('#')) {
      final hex = normalized.substring(1);
      final withAlpha =
          hex.length == 6
              ? 'ff$hex'
              : hex.length == 8
              ? hex
              : '';
      if (withAlpha.isNotEmpty) {
        final value = int.tryParse(withAlpha, radix: 16);
        if (value != null) {
          return Color(value);
        }
      }
    }

    return Colors.grey;
  }

  void _showSizeGuide(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            height: MediaQuery.of(context).size.height * _sizeGuideHeightFactor,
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
        ..._sizeGuideRows.map(
          (row) => TableRow(children: row.map(_buildTableCell).toList()),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quantity',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),
        Row(
          children: [
            // Modern quantity selector with + and - buttons
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppDesignSystem.outline),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap:
                            _quantity > 1
                                ? () {
                                  setState(() {
                                    _quantity--;
                                  });
                                }
                                : null,
                        child: Icon(
                          Icons.remove_rounded,
                          size: 20,
                          color:
                              _quantity > 1
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 56),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppDesignSystem.outline),
                        right: BorderSide(color: AppDesignSystem.outline),
                      ),
                    ),
                    child: Text(
                      _quantity.toString(),
                      style: AppDesignSystem.headlineSmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppDesignSystem.primary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap:
                            _quantity < widget.product.countInStock
                                ? () {
                                  setState(() {
                                    _quantity++;
                                  });
                                }
                                : null,
                        child: Icon(
                          Icons.add_rounded,
                          size: 20,
                          color:
                              _quantity < widget.product.countInStock
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.outline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceLG),
            // Stock availability info
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceMD,
                vertical: AppDesignSystem.spaceSM,
              ),
              decoration: BoxDecoration(
                color: AppDesignSystem.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              child: Text(
                '${widget.product.countInStock} in stock',
                style: AppDesignSystem.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ),
          ],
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
        // Primary Add to Cart Button - Full Width
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed:
                widget.product.isInStock && !_addingToCart
                    ? _handleAddToCart
                    : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.primary,
              foregroundColor: AppDesignSystem.onPrimary,
              disabledBackgroundColor: AppDesignSystem.outline.withValues(
                alpha: 0.5,
              ),
              disabledForegroundColor: AppDesignSystem.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              ),
              elevation: 2,
            ),
            icon:
                _addingToCart
                    ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation(
                          AppDesignSystem.onPrimary,
                        ),
                      ),
                    )
                    : const Icon(Icons.shopping_bag_outlined, size: 22),
            label: Text(
              _addingToCart ? 'Adding to Cart...' : 'Add to Cart',
              style: AppDesignSystem.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Secondary Action Buttons Row - Quick Actions
        Row(
          children: [
            // Buy Now Button
            Expanded(
              child: SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  onPressed:
                      widget.product.isInStock && !_addingToCart
                          ? () async {
                            await _handleAddToCart();
                            if (mounted) {
                              context.push('/checkout/shipping');
                            }
                          }
                          : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                    side: BorderSide(
                      color:
                          widget.product.isInStock
                              ? AppDesignSystem.primary
                              : AppDesignSystem.outline,
                    ),
                    disabledForegroundColor: AppDesignSystem.onSurfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusMD,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.flash_on_outlined, size: 18),
                  label: const Text('Buy Now'),
                ),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),

            // Wishlist Button
            SizedBox(
              height: 56,
              width: 56,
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
                        ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(
                              isInWishlist
                                  ? AppDesignSystem.error
                                  : AppDesignSystem.primary,
                            ),
                          ),
                        )
                        : Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                        ),
              ),
            ),

            // Share Button
            SizedBox(width: AppDesignSystem.spaceSM),
            SizedBox(
              height: 56,
              width: 56,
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
                child: const Icon(Icons.share_outlined, size: 20),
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

  void _handleToggleWishlist() async {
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
        widget.product.manufacturer.isNotEmpty ||
        widget.product.pricingStrategy.isNotEmpty ||
        widget.product.brand.isNotEmpty ||
        widget.product.category.isNotEmpty ||
        widget.product.sku != null;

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
                  if (widget.product.manufacturer.isNotEmpty)
                    _buildSpecRow('Manufacturer', widget.product.manufacturer),
                  if (widget.product.pricingStrategy.isNotEmpty)
                    _buildSpecRow(
                      'Pricing Strategy',
                      widget.product.pricingStrategy,
                    ),
                  if (widget.product.brand.isNotEmpty)
                    _buildSpecRow('Brand', widget.product.brand),
                  if (widget.product.category.isNotEmpty)
                    _buildSpecRow('Category', widget.product.category),
                  if (widget.product.sku != null)
                    _buildSpecRow('SKU', widget.product.sku!),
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
          if (_isFreeShipping())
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
          if (_isFreeShipping())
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

  // Removed: _buildStyleItWithSection was generating duplicate "You May Also Like"
  // The main detail screen (product_detail_screen.dart) handles this section
  // This prevents redundant network requests and UI clutter
}
