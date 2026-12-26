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
  bool _isLoading = true;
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
    setState(() => _isLoading = true);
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
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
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
      height *= 1.25;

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
      backgroundColor: AppDesignSystem.surface,
      badgeText: null,
      heightScale: 1.25,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
