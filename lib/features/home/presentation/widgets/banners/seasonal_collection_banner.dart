import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'banner_base.dart';

/// SeasonalCollectionBanner replaces the old VacationBanner.
/// It displays a seasonal collection background image selected from on-sale products.
class SeasonalCollectionBanner extends StatefulWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;
  final String? activePrimaryCategory;

  const SeasonalCollectionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
    this.activePrimaryCategory,
  });

  @override
  State<SeasonalCollectionBanner> createState() =>
      _SeasonalCollectionBannerState();
}

class _SeasonalCollectionBannerState extends State<SeasonalCollectionBanner> {
  final ProductService _productService = ProductService();
  String? _backgroundImage;

  @override
  void initState() {
    super.initState();
    _loadBackgroundImage();
  }

  @override
  void didUpdateWidget(covariant SeasonalCollectionBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePrimaryCategory != widget.activePrimaryCategory) {
      _loadBackgroundImage();
    }
  }

  Future<void> _loadBackgroundImage() async {
    try {
      final selection = await fetchDailySelection(
        _productService,
        'seasonal_collection_banner_selected',
        activePrimaryCategory: widget.activePrimaryCategory,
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

      if (!mounted) return;
      setState(() {
        _backgroundImage = image;
      });
    } catch (_) {
      if (!mounted) return;
    }
  }

  @override
  Widget build(BuildContext context) {

    return BannerBase(
      title: widget.title,
      subtitle: widget.subtitle,
      buttonText: widget.buttonText,
      onTap: widget.onTap,
      imageUrl: _backgroundImage,
      backgroundColor: AppDesignSystem.surface,
      badgeText: null,
      heightScale: 2.5,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
