import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'banner_base.dart';

class TopPromotionBanner extends StatefulWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final String? imageUrl;
  final bool isDark;

  const TopPromotionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.imageUrl,
    this.isDark = false,
  });

  @override
  State<TopPromotionBanner> createState() => _TopPromotionBannerState();
}

class _TopPromotionBannerState extends State<TopPromotionBanner> {
  final ProductService _productService = ProductService();
  bool _isLoading = true;
  String? _backgroundImage;

  @override
  void initState() {
    super.initState();
    if (widget.imageUrl != null) {
      _backgroundImage = widget.imageUrl;
      _isLoading = false;
    } else {
      _loadBackgroundImage();
    }
  }

  Future<void> _loadBackgroundImage() async {
    setState(() => _isLoading = true);
    try {
      final selection = await fetchDailySelection(
        _productService,
        'top_promotion_banner_selected',
      );
      final pool = selection.pool;
      final product = selection.product;

      String? image;
      if (product != null &&
          product.images is List &&
          product.images.isNotEmpty) {
        image = product.images.first;
      }

      if (image == null) {
        for (final p in pool) {
          if ((p.images as List).isNotEmpty) {
            image = p.images.first;
            break;
          }
        }
      }

      setState(() {
        _backgroundImage = image;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // selection logic factored into banner_base.fetchDailySelection

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      final screenWidth = MediaQuery.of(context).size.width;
      final isMobile = screenWidth <= 768;
      final isTablet = screenWidth > 768 && screenWidth <= 1024;

      // Calculate height based on width with different ratios for different screen sizes
      double height;
      if (isMobile) {
        height = screenWidth * 1.3;
      } else if (isTablet) {
        height = screenWidth * 0.8;
      } else {
        height = screenWidth * 0.5;
      }

      return SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return BannerBase(
      title: widget.title,
      subtitle: widget.subtitle,
      buttonText: widget.buttonText,
      onTap: widget.onTap,
      imageUrl: _backgroundImage,
      isDark: widget.isDark,
      backgroundColor: AppDesignSystem.surface,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
