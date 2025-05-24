import 'package:flutter/material.dart';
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
      onTap: () {
        Navigator.pushNamed(context, routePath);
      },
      imageUrl: 'https://images.pexels.com/photos/2325447/pexels-photo-2325447.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    );
  }
}