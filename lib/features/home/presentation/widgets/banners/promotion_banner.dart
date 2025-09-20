import 'package:flutter/material.dart';
import '../../../../../core/design/app_design_system.dart';
import 'banner_base.dart';

class PromotionBanner extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return BannerBase(
      title: title,
      subtitle: subtitle,
      buttonText: buttonText,
      onTap: onTap,
      isDark: true,
      backgroundColor: AppDesignSystem.primary,
    );
  }
}
