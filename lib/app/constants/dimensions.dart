// DEPRECATED: Use ../../core/design/app_design_system.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';

/// Legacy dimensions - Use AppDesignSystem instead
/// This class is deprecated and will be removed in future versions
@Deprecated(
  'Use AppDesignSystem from core/design/app_design_system.dart instead',
)
class AppSizes {
  // Edge insets - Forward to design system
  static EdgeInsets get padding4 =>
      const EdgeInsets.all(AppDesignSystem.spaceXS);
  static EdgeInsets get padding8 =>
      const EdgeInsets.all(AppDesignSystem.spaceSM);
  static EdgeInsets get padding12 =>
      const EdgeInsets.all(12.0); // Custom value, no direct equivalent
  static EdgeInsets get padding16 =>
      const EdgeInsets.all(AppDesignSystem.spaceMD);
  static EdgeInsets get padding24 =>
      const EdgeInsets.all(AppDesignSystem.spaceLG);
  static EdgeInsets get padding32 =>
      const EdgeInsets.all(AppDesignSystem.spaceXL);

  // Horizontal edge insets
  static EdgeInsets get paddingH4 =>
      const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS);
  static EdgeInsets get paddingH8 =>
      const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceSM);
  static EdgeInsets get paddingH16 =>
      const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD);
  static EdgeInsets get paddingH24 =>
      const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceLG);

  // Vertical edge insets
  static EdgeInsets get paddingV4 =>
      const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceXS);
  static EdgeInsets get paddingV8 =>
      const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceSM);
  static EdgeInsets get paddingV16 =>
      const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceMD);
  static EdgeInsets get paddingV24 =>
      const EdgeInsets.symmetric(vertical: AppDesignSystem.spaceLG);

  // Spacers
  static const SizedBox gapW4 = SizedBox(width: AppDesignSystem.spaceXS);
  static const SizedBox gapW8 = SizedBox(width: AppDesignSystem.spaceSM);
  static const SizedBox gapW12 = SizedBox(width: 12.0); // Custom value
  static const SizedBox gapW16 = SizedBox(width: AppDesignSystem.spaceMD);
  static const SizedBox gapW24 = SizedBox(width: AppDesignSystem.spaceLG);
  static const SizedBox gapW32 = SizedBox(width: AppDesignSystem.spaceXL);

  static const SizedBox gapH4 = SizedBox(height: AppDesignSystem.spaceXS);
  static const SizedBox gapH8 = SizedBox(height: AppDesignSystem.spaceSM);
  static const SizedBox gapH12 = SizedBox(height: 12.0); // Custom value
  static const SizedBox gapH16 = SizedBox(height: AppDesignSystem.spaceMD);
  static const SizedBox gapH24 = SizedBox(height: AppDesignSystem.spaceLG);
  static const SizedBox gapH32 = SizedBox(height: AppDesignSystem.spaceXL);

  // Border radius
  static const double radiusSmall = AppDesignSystem.radiusXS;
  static const double radiusMedium = AppDesignSystem.radiusSM;
  static const double radiusLarge = AppDesignSystem.radiusLG;
  static const double radiusXLarge = AppDesignSystem.radiusXL;

  // Card dimensions
  static const double cardElevation = 2.0; // Custom value
  static const double cardBorderRadius = AppDesignSystem.radiusMD;

  // Icon sizes
  static const double iconSmall = AppDesignSystem.iconSizeSM;
  static const double iconMedium = AppDesignSystem.iconSizeMD;
  static const double iconLarge = AppDesignSystem.iconSizeLG;
  static const double iconXLarge = AppDesignSystem.iconSizeXL;

  // Button height
  static const double buttonHeight = AppDesignSystem.buttonHeightMD;
  static const double buttonSmallHeight = AppDesignSystem.buttonHeightSM;

  // Input field height
  static const double inputFieldHeight = AppDesignSystem.inputHeight;
  static const double inputFieldSmallHeight = AppDesignSystem.buttonHeightSM;

  // Divider height
  static const double dividerHeight = 1.0; // Custom value
  static const double dividerThickHeight = 2.0; // Custom value

  // Animation durations
  static const Duration animationFast = AppDesignSystem.durationFast;
  static const Duration animationMedium = AppDesignSystem.durationMedium;
  static const Duration animationSlow = AppDesignSystem.durationSlow;
}
