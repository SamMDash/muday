import 'package:flutter/material.dart';
import 'package:zemen/features/products/services/product_service.dart';
// AppDesignSystem not required by this banner now; overlays handled by HomeScreen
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
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final backgroundImage = _images.isNotEmpty ? _images.first : null;

    // Derive display values from the fetched product and render overlay here.
    final title = _product?.name ?? '';
    final subtitle = _product?.category ?? _product?.brand ?? '';
    final buttonText =
        (_product != null && (_product.discount ?? 0) > 0)
            ? 'Save ${_product.discount}%'
            : 'Shop';

    // Banner handles image and CTA; overlays are managed by HomeScreen now.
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
      imageUrl: backgroundImage,
      isDark: true,
    );
  }

  // price formatting handled elsewhere now
}
