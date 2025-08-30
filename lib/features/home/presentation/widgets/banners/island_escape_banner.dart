import 'package:flutter/material.dart';
import 'banner_base.dart';

class IslandEscapeBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;

  const IslandEscapeBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return BannerBase(
      title: title,
      subtitle: subtitle,
      buttonText: buttonText,
      onTap: onTap,
      backgroundColor: Colors.grey[100],
    );
  }
}
