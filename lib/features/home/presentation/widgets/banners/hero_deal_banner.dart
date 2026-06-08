import 'package:flutter/material.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'banner_base.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// HeroDealBanner surfaces the top deal of the day with a prominent discount chip and CTA.
class HeroDealBanner extends StatefulWidget {
  final VoidCallback? onTap;
  final bool isDark;
  final String? activePrimaryCategory;

  const HeroDealBanner({
    super.key,
    this.onTap,
    this.isDark = false,
    this.activePrimaryCategory,
  });

  @override
  State<HeroDealBanner> createState() => _HeroDealBannerState();
}

class _HeroDealBannerState extends State<HeroDealBanner> {
  final ProductService _productService = ProductService();
  bool _isLoading = true;
  dynamic _product;

  @override
  void initState() {
    super.initState();
    _loadTopDeal();
  }

  Future<void> _loadTopDeal() async {
    setState(() => _isLoading = true);
    try {
      final selection = await fetchDailySelection(
        _productService,
        'hero_deal_banner_selected',
        limit: 30,
        activePrimaryCategory: widget.activePrimaryCategory,
      );

      // Prefer the product with the highest discount in the pool
      final pool = selection.pool.cast<dynamic>();
      pool.sort((a, b) {
        final da = (a.discount ?? 0) as num;
        final db = (b.discount ?? 0) as num;
        return db.compareTo(da);
      });

      setState(() {
        _product = pool.isNotEmpty ? pool.first : selection.product;
        _isLoading = false;
      });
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
      height = screenWidth * 1.69; // 1.3 * 1.3
    } else if (isTablet) {
      height = screenWidth * 1.04; // 0.8 * 1.3
    } else {
      height = screenWidth * 0.65; // 0.5 * 1.3
    }

    if (_isLoading) {
      return SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final image =
        (_product != null && (_product.images as List).isNotEmpty)
            ? _product.images.first
            : null;

    final title = _product?.name ?? '';
    final subtitle = _product?.category ?? _product?.brand ?? '';
    final badgeText =
        (_product != null && (_product.discount ?? 0) > 0)
            ? '${_product.discount}% OFF'
            : 'DEAL';
    final buttonText =
        (_product != null && (_product.discount ?? 0) > 0)
            ? 'Save ${_product.discount}%'
            : 'Shop Now';

    // Banners handle the image and CTA; overlays are managed by HomeScreen.
    return BannerBase(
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
      imageUrl: image,
      backgroundColor: AppDesignSystem.surface,
      isDark: widget.isDark,
      badgeText: badgeText,
    );
  }

  // Price formatting no longer needed here; parent provides overlays.
  // Price formatting handled elsewhere now.
}
