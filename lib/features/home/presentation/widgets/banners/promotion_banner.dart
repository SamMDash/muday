import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'banner_base.dart';

class PromotionBanner extends StatefulWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final String routePath;

  const PromotionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    required this.routePath,
  });

  @override
  State<PromotionBanner> createState() => _PromotionBannerState();
}

class _PromotionBannerState extends State<PromotionBanner> {
  final ProductService _productService = ProductService();
  List<dynamic> _products = [];
  bool _isLoading = true;
  // BannerCarousel handles image rotation internally

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final selection = await fetchDailySelection(
        _productService,
        'promotion_banner_selected',
      );
      final pool = selection.pool;
      final product = selection.product;

      if (product != null) {
        final images = <String>[];
        if (product.images.isNotEmpty) {
          images.addAll(List<String>.from(product.images));
        }

        if (images.length < 4) {
          for (final p in pool) {
            if (p == product) continue;
            if ((p.images as List).isNotEmpty) {
              images.addAll(List<String>.from(p.images));
            }
            if (images.length >= 5) break;
          }
        }
        images.take(5).toList();
        setState(() {
          _products = [product];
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
    // Use the first product's images as the banner background and show only the central overlay
    final product = _products.isNotEmpty ? _products.first : null;
    final backgroundImage =
        (product != null && product.images is List && product.images.isNotEmpty)
            ? product.images.first as String
            : null;

    // If still loading, show a compact loader where the banner would be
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
      imageUrl: backgroundImage,
      isDark: true,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// Lightweight overlay which mirrors BannerBase content but without external padding or margins
// Overlay replaced by centralized BannerOverlay (in banner_base.dart)
