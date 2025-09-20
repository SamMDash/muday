import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'banner_base.dart';

class VacationBanner extends StatefulWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;

  const VacationBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
  });

  @override
  State<VacationBanner> createState() => _VacationBannerState();
}

class _VacationBannerState extends State<VacationBanner> {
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
        'vacation_banner_selected',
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
      return SizedBox(
        height: AppDesignSystem.getResponsiveValue(
          context,
          mobile: 280.0,
          tablet: 320.0,
          desktop: 360.0,
        ),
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
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
