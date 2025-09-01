// DEPRECATED: Use ../../../../core/design/app_design_system.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

/// Legacy design system - Use AppDesignSystem instead
/// This class is deprecated and will be removed in future versions
@Deprecated('Use AppDesignSystem from ../../../../core/design/app_design_system.dart instead')
class DesignSystem {
  // Color Palette - Forward to AppDesignSystem
  static const Color primary = AppDesignSystem.primary;
  static const Color secondary = AppDesignSystem.secondary;
  static const Color background = AppDesignSystem.background;
  static const Color surface = AppDesignSystem.surface;
  static const Color surfaceVariant = AppDesignSystem.surfaceVariant;
  static const Color outline = AppDesignSystem.outline;
  static const Color outlineVariant = AppDesignSystem.outlineVariant;
  static const Color onPrimary = AppDesignSystem.onPrimary;
  static const Color onBackground = AppDesignSystem.onBackground;
  static const Color onSurface = AppDesignSystem.onSurface;
  static const Color onSurfaceVariant = AppDesignSystem.onSurfaceVariant;
  
  // Semantic Colors
  static const Color success = AppDesignSystem.success;
  static const Color warning = AppDesignSystem.warning;
  static const Color error = AppDesignSystem.error;
  
  // Typography
  static const String fontFamily = AppDesignSystem.fontFamily;
  
  // Text Styles - Forward to AppDesignSystem
  static const TextStyle displayLarge = AppDesignSystem.displayLarge;
  static const TextStyle displayMedium = AppDesignSystem.displayMedium;
  static const TextStyle displaySmall = AppDesignSystem.displaySmall;
  static const TextStyle headlineLarge = AppDesignSystem.headlineLarge;
  static const TextStyle headlineMedium = AppDesignSystem.headlineMedium;
  static const TextStyle headlineSmall = AppDesignSystem.headlineSmall;
  static const TextStyle titleLarge = AppDesignSystem.titleLarge;
  static const TextStyle titleMedium = AppDesignSystem.titleMedium;
  static const TextStyle titleSmall = AppDesignSystem.titleSmall;
  static const TextStyle bodyLarge = AppDesignSystem.bodyLarge;
  static const TextStyle bodyMedium = AppDesignSystem.bodyMedium;
  static const TextStyle bodySmall = AppDesignSystem.bodySmall;
  static const TextStyle labelLarge = AppDesignSystem.labelLarge;
  static const TextStyle labelMedium = AppDesignSystem.labelMedium;
  static const TextStyle labelSmall = AppDesignSystem.labelSmall;
  
  // Spacing
  static const double spaceXS = AppDesignSystem.spaceXS;
  static const double spaceSM = AppDesignSystem.spaceSM;
  static const double spaceMD = AppDesignSystem.spaceMD;
  static const double spaceLG = AppDesignSystem.spaceLG;
  static const double spaceXL = AppDesignSystem.spaceXL;
  static const double space2XL = AppDesignSystem.space2XL;
  static const double space3XL = AppDesignSystem.space3XL;
  
  // Border Radius
  static const double radiusXS = AppDesignSystem.radiusXS;
  static const double radiusSM = AppDesignSystem.radiusSM;
  static const double radiusMD = AppDesignSystem.radiusMD;
  static const double radiusLG = AppDesignSystem.radiusLG;
  static const double radiusXL = AppDesignSystem.radiusXL;
  static const double radiusFull = AppDesignSystem.radiusFull;
  
  // Elevation/Shadows
  static List<BoxShadow> get shadowSM => AppDesignSystem.shadowSM;
  static List<BoxShadow> get shadowMD => AppDesignSystem.shadowMD;
  static List<BoxShadow> get shadowLG => AppDesignSystem.shadowLG;
  
  // Animation Durations
  static const Duration animationFast = AppDesignSystem.durationFast;
  static const Duration animationMedium = AppDesignSystem.durationMedium;
  static const Duration animationSlow = AppDesignSystem.durationSlow;
  
  // Breakpoints
  static const double breakpointMobile = AppDesignSystem.breakpointMobile;
  static const double breakpointTablet = AppDesignSystem.breakpointTablet;
  static const double breakpointDesktop = AppDesignSystem.breakpointDesktop;
  
  // Component Dimensions
  static const double buttonHeight = AppDesignSystem.buttonHeightMD;
  static const double buttonHeightSM = AppDesignSystem.buttonHeightSM;
  static const double searchBarHeight = AppDesignSystem.inputHeight;
  static const double chipHeight = AppDesignSystem.buttonHeightSM;
  static const double iconSize = AppDesignSystem.iconSizeLG;
  static const double iconSizeSM = AppDesignSystem.iconSizeMD;
  static const double iconSizeLG = AppDesignSystem.iconSizeXL;
  
  // Layout
  static const double maxContentWidth = AppDesignSystem.maxContentWidth;
  static const double sidebarWidth = AppDesignSystem.sidebarWidth;
  static const double appBarHeight = AppDesignSystem.appBarHeight;
  
  // Grid
  static const double gridGap = AppDesignSystem.gridGutter;
  static const double gridGapSM = AppDesignSystem.spaceSM;
  
  // Helper methods for responsive design
  static bool isMobile(BuildContext context) => AppDesignSystem.isMobile(context);
  static bool isTablet(BuildContext context) => AppDesignSystem.isTablet(context);
  static bool isDesktop(BuildContext context) => AppDesignSystem.isDesktop(context);
  
  static double getResponsiveValue(
    BuildContext context, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) => AppDesignSystem.getResponsiveValue(
    context,
    mobile: mobile,
    tablet: tablet,
    desktop: desktop,
  );
  
  static EdgeInsets getResponsivePadding(BuildContext context) => 
      AppDesignSystem.getResponsivePadding(context);
}
