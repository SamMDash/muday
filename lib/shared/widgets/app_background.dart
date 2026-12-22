import 'package:flutter/material.dart';

/// The single app-wide Ethiopian textile backdrop.
///
/// Keep this widget in the root app builder, behind the router, rather than
/// creating a background image inside individual screens. AssetImage uses
/// Flutter's shared image cache; the static providers keep the same cache key
/// across route changes. RepaintBoundary isolates this static layer from
/// repaints caused by scrolling and page content.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.isDark});

  final bool isDark;

  static const AssetImage _lightAsset =
      AssetImage('assets/images/ethiopian_pattern_bg.jpg');
  static const AssetImage _darkAsset =
      AssetImage('assets/images/ethiopian_pattern_bg_dark.png');

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: isDark
                  ? const Color(0xFF211A15)
                  : const Color(0xFFF9F7F2),
            ),
            Opacity(
              opacity: 0.24,
              child: Image(
                image: isDark ? _darkAsset : _lightAsset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
