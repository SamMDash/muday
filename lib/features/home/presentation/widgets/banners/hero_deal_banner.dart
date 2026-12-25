import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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

  @override
  void didUpdateWidget(covariant HeroDealBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePrimaryCategory != widget.activePrimaryCategory) {
      _loadTopDeal();
    }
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

      if (!mounted) return;
      setState(() {
        _product = pool.isNotEmpty ? pool.first : selection.product;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);
    final isTablet = AppDesignSystem.isTablet(context);

    double height;
    if (isMobile) {
      height = (screenWidth * 0.68).clamp(220.0, 280.0);
    } else if (isTablet) {
      height = (screenWidth * 0.32).clamp(250.0, 310.0);
    } else {
      height = (screenWidth * 0.22).clamp(280.0, 340.0);
    }
    height *= 1.55;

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

    final title = _product?.name ?? 'Discover today’s finds';
    final subtitle = _product?.category ?? _product?.brand ?? 'Fresh picks from Ethiopian makers';
    final badgeText =
        (_product != null && (_product.discount ?? 0) > 0)
            ? '${_product.discount}% OFF'
            : null;
    final buttonText =
        (_product != null && (_product.discount ?? 0) > 0)
            ? 'Save ${_product.discount}%'
            : 'Shop Now';

    // Banners handle the image and CTA; overlays are managed by HomeScreen.
    return BannerBase(
      title: title,
      subtitle: subtitle,
      buttonText: _product == null ? 'Explore collection' : buttonText,
      onTap: () {
        if (widget.onTap != null) {
          widget.onTap!();
          return;
        }
        final productId = _product?.id ?? _product?.sId;
        if (productId != null && productId.toString().isNotEmpty) {
          context.push('/product/$productId');
        } else {
          context.push('/products/flash-sales');
        }
      },
      imageUrl: image,
      backgroundColor: AppDesignSystem.surface,
      isDark: widget.isDark,
      badgeText: badgeText,
      heightScale: 1.55,
    );
  }

  // Price formatting no longer needed here; parent provides overlays.
  // Price formatting handled elsewhere now.
}
