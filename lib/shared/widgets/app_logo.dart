import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppLogo extends StatelessWidget {
  final double? height;
  final String? assetPath;
  final Color? color;

  const AppLogo({
    super.key,
    this.height,
    this.assetPath,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedAsset = assetPath ??
        (isDark
            ? 'assets/images/brand/muday-wordmark-gold.svg'
            : 'assets/images/brand/muday-wordmark-ink.svg');

    return SvgPicture.asset(
      resolvedAsset,
      height: height ?? 28,
      fit: BoxFit.contain,
      semanticsLabel: 'MUDAY',
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
      placeholderBuilder: (_) => SizedBox(
        height: height ?? 28,
        child: const Center(
          child: Text(
            'MUDAY',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2),
          ),
        ),
      ),
      errorBuilder: (_, __, ___) => SizedBox(
        height: height ?? 28,
        child: const Center(
          child: Text(
            'MUDAY',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2),
          ),
        ),
      ),
    );
  }
}
