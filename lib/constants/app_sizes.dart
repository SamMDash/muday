import 'package:flutter/material.dart';

/// Standard set of dimensions used throughout the app for consistent spacing
class AppSizes {
  // Edge insets
  static const EdgeInsets padding4 = EdgeInsets.all(4.0);
  static const EdgeInsets padding8 = EdgeInsets.all(8.0);
  static const EdgeInsets padding12 = EdgeInsets.all(12.0);
  static const EdgeInsets padding16 = EdgeInsets.all(16.0);
  static const EdgeInsets padding24 = EdgeInsets.all(24.0);
  static const EdgeInsets padding32 = EdgeInsets.all(32.0);

  // Horizontal edge insets
  static const EdgeInsets paddingH4 = EdgeInsets.symmetric(horizontal: 4.0);
  static const EdgeInsets paddingH8 = EdgeInsets.symmetric(horizontal: 8.0);
  static const EdgeInsets paddingH16 = EdgeInsets.symmetric(horizontal: 16.0);
  static const EdgeInsets paddingH24 = EdgeInsets.symmetric(horizontal: 24.0);

  // Vertical edge insets
  static const EdgeInsets paddingV4 = EdgeInsets.symmetric(vertical: 4.0);
  static const EdgeInsets paddingV8 = EdgeInsets.symmetric(vertical: 8.0);
  static const EdgeInsets paddingV16 = EdgeInsets.symmetric(vertical: 16.0);
  static const EdgeInsets paddingV24 = EdgeInsets.symmetric(vertical: 24.0);

  // Spacers
  static const SizedBox gapW4 = SizedBox(width: 4.0);
  static const SizedBox gapW8 = SizedBox(width: 8.0);
  static const SizedBox gapW12 = SizedBox(width: 12.0);
  static const SizedBox gapW16 = SizedBox(width: 16.0);
  static const SizedBox gapW24 = SizedBox(width: 24.0);
  static const SizedBox gapW32 = SizedBox(width: 32.0);

  static const SizedBox gapH4 = SizedBox(height: 4.0);
  static const SizedBox gapH8 = SizedBox(height: 8.0);
  static const SizedBox gapH12 = SizedBox(height: 12.0);
  static const SizedBox gapH16 = SizedBox(height: 16.0);
  static const SizedBox gapH24 = SizedBox(height: 24.0);
  static const SizedBox gapH32 = SizedBox(height: 32.0);

  // Border radius
  static const double radiusSmall = 4.0;
  static const double radiusMedium = 8.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;

  // Card dimensions
  static const double cardElevation = 2.0;
  static const double cardBorderRadius = 12.0;

  // Icon sizes
  static const double iconSmall = 16.0;
  static const double iconMedium = 24.0;
  static const double iconLarge = 32.0;
  static const double iconXLarge = 48.0;

  // Button height
  static const double buttonHeight = 48.0;
  static const double buttonSmallHeight = 36.0;

  // Input field height
  static const double inputFieldHeight = 56.0;
  static const double inputFieldSmallHeight = 40.0;

  // Divider height
  static const double dividerHeight = 1.0;
  static const double dividerThickHeight = 2.0;

  // Animation durations
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationMedium = Duration(milliseconds: 350);
  static const Duration animationSlow = Duration(milliseconds: 700);
}