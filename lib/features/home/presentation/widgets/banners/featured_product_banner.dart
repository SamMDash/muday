import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'banner_base.dart';

/// FeaturedProductBanner intelligently displays either:
/// - Subscription prompt with Ethiopian styling (if user is not subscribed)
/// - Featured product with server-rendered data (if user is subscribed)
class FeaturedProductBanner extends ConsumerStatefulWidget {
  final VoidCallback? onTap;

  const FeaturedProductBanner({super.key, this.onTap});

  @override
  ConsumerState<FeaturedProductBanner> createState() => _FeaturedProductBannerState();
}

class _FeaturedProductBannerState extends ConsumerState<FeaturedProductBanner> {
  final ProductService _productService = ProductService();
  bool _isLoading = true;
  dynamic _product;
  List<String> _images = [];

  @override
  void initState() {
    super.initState();
    _loadFeaturedProduct();
  }

  Future<void> _loadFeaturedProduct() async {
    setState(() => _isLoading = true);
    try {
      final selection = await fetchDailySelection(
        _productService,
        'featured_product_banner_selected',
        limit: 10,
      );
      final product = selection.product;
      if (product != null) {
        setState(() {
          _product = product;
          _images = (product.images as List<dynamic>).cast<String>();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isSubscribed = authState.user != null && !authState.pendingRegistrationFee;
    
    // If NOT subscribed, show subscription prompt banner
    if (!isSubscribed) {
      return _buildSubscriptionPrompt(context);
    }
    
    // If subscribed, show featured product banner (existing behavior)
    return _buildFeaturedProduct(context);
  }

  /// Builds subscription prompt banner with Ethiopian styling
  Widget _buildSubscriptionPrompt(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 600;

    return Container(
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Main content area with image and text
          Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: isMobile
                ? _buildMobileSubscriptionLayout(context)
                : _buildDesktopSubscriptionLayout(context),
          ),

          // Decorative Ethiopian pattern border
          _buildDecorativeBorder(),
        ],
      ),
    );
  }

  /// Mobile layout: stacked vertically
  Widget _buildMobileSubscriptionLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildSubscriptionText(),
        SizedBox(height: AppDesignSystem.spaceMD),
        _buildSubscriptionImage(context, 120),
        SizedBox(height: AppDesignSystem.spaceMD),
        _buildSubscriptionButton(context),
      ],
    );
  }

  /// Desktop layout: text left, image right
  Widget _buildDesktopSubscriptionLayout(BuildContext context) {
    return Row(
      children: [
        // Left side: text
        Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.only(right: AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSubscriptionText(),
                SizedBox(height: AppDesignSystem.spaceLG),
                _buildSubscriptionButton(context),
              ],
            ),
          ),
        ),

        // Right side: image
        Expanded(
          flex: 2,
          child: _buildSubscriptionImage(context, 180),
        ),
      ],
    );
  }

  /// Subscription text content
  Widget _buildSubscriptionText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Explore Authentic\nEthiopian Products',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppDesignSystem.warmBrown,
            height: 1.3,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'Discover the culture of Ethiopia, buy authentic goods',
          style: TextStyle(
            fontSize: 14,
            color: AppDesignSystem.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  /// Subscription button
  Widget _buildSubscriptionButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: () {
          context.push('/register');
        },
        style: FilledButton.styleFrom(
          backgroundColor: AppDesignSystem.warmBrown,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          ),
        ),
        child: Text(
          'Become a Member - \$10/Year',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  /// Circular image using local asset
  Widget _buildSubscriptionImage(BuildContext context, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppDesignSystem.warmGold,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.25),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/habesha_kemis/weg_design/weg_design_2.jpg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: AppDesignSystem.warmGoldLight,
              child: Icon(
                Icons.shopping_bag,
                size: size * 0.5,
                color: AppDesignSystem.warmBrown,
              ),
            );
          },
        ),
      ),
    );
  }

  /// Decorative Ethiopian pattern border
  Widget _buildDecorativeBorder() {
    return Column(
      children: [
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
        Container(
          height: 16,
          color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.3),
          child: Row(
            children: List.generate(
              20,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: index % 2 == 0
                        ? AppDesignSystem.warmGold
                        : AppDesignSystem.warmOcher,
                    border: Border.symmetric(
                      vertical: BorderSide(
                        color: Colors.white,
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          height: 2,
          color: AppDesignSystem.warmGold,
        ),
      ],
    );
  }

  /// Builds featured product banner (existing behavior for subscribed users)
  Widget _buildFeaturedProduct(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    double height;
    if (isMobile) {
      height = screenWidth * 1.3;
    } else if (isTablet) {
      height = screenWidth * 0.8;
    } else {
      height = screenWidth * 0.5;
    }

    if (_isLoading) {
      return SizedBox(
        height: height,
        child: Center(
          child: SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(AppDesignSystem.primary),
            ),
          ),
        ),
      );
    }

    final backgroundImage = _images.isNotEmpty ? _images.first : null;

    // Derive display values from the fetched product and render overlay here.
    final title = _product?.name ?? '';
    final subtitle = _product?.category ?? _product?.brand ?? '';
    final discount = (_product != null && (_product.discount ?? 0) > 0)
      ? (_product.discount as num)
      : 0;
    final price = _product != null && _product.price != null
        ? _product.price
        : null;
    // Format price in Ethiopian Birr (ETB)
    String? priceLabel;
    if (price != null) {
      try {
        // Format number and put the ETB symbol after the value: "1,234.00 Br"
        final nf = NumberFormat.currency(locale: 'en_ET', symbol: '', decimalDigits: 2);
        priceLabel = '${nf.format(num.parse(price.toString()))} Br';
      } catch (_) {
        priceLabel = '${price.toString()} Br';
      }
    }
    final buttonText = discount > 0 ? 'Save $discount%' : 'Shop';

    // Banner handles image and CTA; overlays are managed by HomeScreen now.
    // Stack the base banner and add small affordances: discount badge and price chip
    return Stack(
      clipBehavior: Clip.none,
      children: [
        BannerBase(
          title: title,
          subtitle: subtitle,
          buttonText: buttonText,
          onTap: () {
            if (_product != null && _product.id != null) {
              Navigator.of(context).pushNamed('/product/${_product.id}');
            } else {
              widget.onTap?.call();
            }
          },
          imageUrl: backgroundImage,
          backgroundColor: AppDesignSystem.surface,
          isDark: false,
        ),

        // Discount badge (top-left)
        if (discount > 0)
          Positioned(
            top: 12,
            left: 12,
            child: Semantics(
              label: 'Discount $discount percent',
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppDesignSystem.error,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '-${discount.toString()}%',
                  style: AppDesignSystem.labelLarge.copyWith(
                    color: AppDesignSystem.onError,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),

        // Price chip (bottom-left) - with warm gold background
        if (price != null)
          Positioned(
            bottom: 24,
            left: 24,
            child: Semantics(
              label: priceLabel ?? 'Price ${price.toString()}',
                child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  priceLabel ?? 'Br ${price.toString()}',
                  style: AppDesignSystem.titleSmall.copyWith(
                    color: AppDesignSystem.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // price formatting handled elsewhere now
}
