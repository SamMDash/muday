import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A theme-aware woven-border accent based on documented Ethiopian
/// shemma/tibeb border construction. The SVG is an original interpretation,
/// not a reproduction of a named regional or family-owned textile pattern.
class TibebPatternStrip extends StatelessWidget {
  const TibebPatternStrip({
    super.key,
    this.height = 56,
    this.width,
    this.opacity = 1,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  final double height;
  final double? width;
  final double opacity;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asset = isDark
        ? 'assets/images/brand/tibeb-border-dark.svg'
        : 'assets/images/brand/tibeb-border-light.svg';

    return ClipRect(
      child: SizedBox(
        height: height,
        width: width,
        child: ExcludeSemantics(
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0).toDouble(),
            child: SvgPicture.asset(
              asset,
              fit: fit,
              alignment: alignment,
              width: width,
              height: height,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
