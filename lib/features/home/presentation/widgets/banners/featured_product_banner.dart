import 'package:flutter/material.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:intl/intl.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'banner_base.dart';

/// FeaturedProductBanner highlights a selected featured product with image, name, price and discount.
class FeaturedProductBanner extends StatefulWidget {
  final VoidCallback? onTap;

  const FeaturedProductBanner({super.key, this.onTap});

  @override
  State<FeaturedProductBanner> createState() => _FeaturedProductBannerState();
}

class _FeaturedProductBannerState extends State<FeaturedProductBanner> {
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
