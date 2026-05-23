import 'package:flutter/material.dart';
import 'app_design_system.dart';

/// Reusable combinations of Tibeb-inspired geometric patterns.
/// These can be used as subtle background accents, borders, or dividers.
class TibebPatternPainter extends CustomPainter {
  final Color patternColor;
  final double strokeWidth;

  TibebPatternPainter({
    required this.patternColor,
    this.strokeWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = patternColor.withValues(alpha: 0.15)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = patternColor.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    // A more authentic pattern inspired by intricate Ethiopian Tibeb weaving
    // Consists of repeating Ethiopian Crosses (Masqal) with interlocking diamonds
    double stepSize = 36.0;
    double r = stepSize / 2;
    double w = stepSize / 6;

    for (double x = 0; x <= size.width + stepSize; x += stepSize) {
      for (double y = 0; y <= size.height + stepSize; y += stepSize) {
        // 1. Draw the traditional Ethiopian stepped Cross (Masqal motif)
        final crossPath = Path();
        crossPath.moveTo(x - w, y - r);
        crossPath.lineTo(x + w, y - r);
        crossPath.lineTo(x + w, y - w);
        crossPath.lineTo(x + r, y - w);
        crossPath.lineTo(x + r, y + w);
        crossPath.lineTo(x + w, y + w);
        crossPath.lineTo(x + w, y + r);
        crossPath.lineTo(x - w, y + r);
        crossPath.lineTo(x - w, y + w);
        crossPath.lineTo(x - r, y + w);
        crossPath.lineTo(x - r, y - w);
        crossPath.lineTo(x - w, y - w);
        crossPath.close();

        canvas.drawPath(crossPath, fillPaint);
        canvas.drawPath(crossPath, paint);

        // 2. Draw interlocking diamonds in the negative space
        // Center of the diamond is offset by radius vertically and horizontally
        final diamondPath = Path();
        diamondPath.moveTo(x + r, y + r - w * 1.5);
        diamondPath.lineTo(x + r + w * 1.5, y + r);
        diamondPath.lineTo(x + r, y + r + w * 1.5);
        diamondPath.lineTo(x + r - w * 1.5, y + r);
        diamondPath.close();

        canvas.drawPath(diamondPath, fillPaint);
        canvas.drawPath(diamondPath, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant TibebPatternPainter oldDelegate) {
    return oldDelegate.patternColor != patternColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// A horizontal divider that incorporates the Ethiopian gradient
class EthiopianGradientDivider extends StatelessWidget {
  final double height;
  final double? width;
  const EthiopianGradientDivider({
    super.key,
    this.height = 3.0,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: const BoxDecoration(
        gradient: AppDesignSystem.ethiopianGradientHorizontal,
      ),
    );
  }
}
