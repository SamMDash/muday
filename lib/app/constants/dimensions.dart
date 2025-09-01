// DEPRECATED: Use ../../core/design/app_design_system.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';

/// Legacy dimensions - Use AppDesignSystem instead
/// This class is deprecated and will be removed in future versions
@Deprecated('Use AppDesignSystem from core/design/app_design_system.dart instead')
class AppSizes {
  // Edge insets - Forward to design system
  static EdgeInsets get padding4 => const EdgeInsets.all(AppAppDesignSystem.spaceXS);
  static EdgeInsets get padding8 => const EdgeInsets.all(AppAppDesignSystem.spaceSM);
  static EdgeInsets get padding12 => const EdgeInsets.all(12.0); // Custom value, no direct equivalent
  static EdgeInsets get padding16 => const EdgeInsets.all(AppAppDesignSystem.spaceMD);
  static EdgeInsets get padding24 => const EdgeInsets.all(AppAppDesignSystem.spaceLG);
  static EdgeInsets get padding32 => const EdgeInsets.all(AppAppDesignSystem.spaceXL);

  // Horizontal edge insets
  static EdgeInsets get paddingH4 => const EdgeInsets.symmetric(horizontal: AppAppDesignSystem.spaceXS);
  static EdgeInsets get paddingH8 => const EdgeInsets.symmetric(horizontal: AppAppDesignSystem.spaceSM);
  static EdgeInsets get paddingH16 => const EdgeInsets.symmetric(horizontal: AppAppDesignSystem.spaceMD);
  static EdgeInsets get paddingH24 => const EdgeInsets.symmetric(horizontal: AppAppDesignSystem.spaceLG);

  // Vertical edge insets
  static EdgeInsets get paddingV4 => const EdgeInsets.symmetric(vertical: AppAppDesignSystem.spaceXS);
  static EdgeInsets get paddingV8 => const EdgeInsets.symmetric(vertical: AppAppDesignSystem.spaceSM);
  static EdgeInsets get paddingV16 => const EdgeInsets.symmetric(vertical: AppAppDesignSystem.spaceMD);
  static EdgeInsets get paddingV24 => const EdgeInsets.symmetric(vertical: AppAppDesignSystem.spaceLG);

  // Spacers
  static const SizedBox gapW4 = SizedBox(width: AppAppDesignSystem.spaceXS);
  static const SizedBox gapW8 = SizedBox(width: AppAppDesignSystem.spaceSM);
  static const SizedBox gapW12 = SizedBox(width: 12.0); // Custom value
  static const SizedBox gapW16 = SizedBox(width: AppAppDesignSystem.spaceMD);
  static const SizedBox gapW24 = SizedBox(width: AppAppDesignSystem.spaceLG);
  static const SizedBox gapW32 = SizedBox(width: AppAppDesignSystem.spaceXL);

  static const SizedBox gapH4 = SizedBox(height: AppAppDesignSystem.spaceXS);
  static const SizedBox gapH8 = SizedBox(height: AppAppDesignSystem.spaceSM);
  static const SizedBox gapH12 = SizedBox(height: 12.0); // Custom value
  static const SizedBox gapH16 = SizedBox(height: AppAppDesignSystem.spaceMD);
  static const SizedBox gapH24 = SizedBox(height: AppAppDesignSystem.spaceLG);
  static const SizedBox gapH32 = SizedBox(height: AppAppDesignSystem.spaceXL);

  // Border radius
  static const double radiusSmall = AppAppDesignSystem.radiusXS;
  static const double radiusMedium = AppAppDesignSystem.radiusSM;
  static const double radiusLarge = AppAppDesignSystem.radiusLG;
  static const double radiusXLarge = AppAppDesignSystem.radiusXL;

  // Card dimensions
  static const double cardElevation = 2.0; // Custom value
  static const double cardBorderRadius = AppAppDesignSystem.radiusMD;

  // Icon sizes
  static const double iconSmall = AppAppDesignSystem.iconSizeSM;
  static const double iconMedium = AppAppDesignSystem.iconSizeMD;
  static const double iconLarge = AppAppDesignSystem.iconSizeLG;
  static const double iconXLarge = AppAppDesignSystem.iconSizeXL;

  // Button height
  static const double buttonHeight = AppAppDesignSystem.buttonHeightMD;
  static const double buttonSmallHeight = AppAppDesignSystem.buttonHeightSM;

  // Input field height
  static const double inputFieldHeight = AppAppDesignSystem.inputHeight;
  static const double inputFieldSmallHeight = AppAppDesignSystem.buttonHeightSM;

  // Divider height
  static const double dividerHeight = 1.0; // Custom value
  static const double dividerThickHeight = 2.0; // Custom value

  // Animation durations
  static const Duration animationFast = AppAppDesignSystem.durationFast;
  static const Duration animationMedium = AppAppDesignSystem.durationMedium;
  static const Duration animationSlow = AppAppDesignSystem.durationSlow;
}