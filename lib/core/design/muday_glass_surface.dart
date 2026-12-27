import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';

/// Reusable translucent champagne-glass surface for Muday's interface chrome.
///
/// Use for navigation, section containers, category/account cards, sheets and
/// floating controls. Keep product photography and information-dense content
/// on solid surfaces for legibility.
class MudayGlassSurface extends StatelessWidget {
  const MudayGlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 16,
    this.blur = 14,
    this.tintOpacity,
    this.tintColor,
    this.borderColor,
    this.borderOpacity,
    this.shadow = true,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blur;
  final double? tintOpacity;
  final Color? tintColor;
  final Color? borderColor;
  final double? borderOpacity;
  final bool shadow;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = tintColor ??
        (isDark ? const Color(0xFF5A4934) : const Color(0xFFFFFAF1));
    final fillAlpha = tintOpacity ?? (isDark ? 0.48 : 0.68);
    final edgeAlpha = borderOpacity ?? (isDark ? 0.34 : 0.42);
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: (isDark ? AppDesignSystem.primary : Colors.white)
                      .withValues(alpha: isDark ? 0.07 : 0.52),
                  blurRadius: 1,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tint.withValues(alpha: fillAlpha),
              borderRadius: radius,
              border: Border.all(
                color: (borderColor ?? AppDesignSystem.primary).withValues(alpha: edgeAlpha),
                width: 1,
              ),
            ),
            child: Padding(
              padding: padding ?? EdgeInsets.zero,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
