import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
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

      setState(() {
        _backgroundImage = image;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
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
      badgeText: 'NEW',
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
