// DEPRECATED: Use ../../../../core/design/app_design_system.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

/// Legacy design system - Use AppDesignSystem instead
/// This class is deprecated and will be removed in future versions
@Deprecated('Use AppDesignSystem from ../../../../core/design/app_design_system.dart instead')
class DesignSystem {
  // Color Palette - Forward to AppDesignSystem
  static const Color primary = AppAppDesignSystem.primary;
  static const Color secondary = AppAppDesignSystem.secondary;
  static const Color background = AppAppDesignSystem.background;
  static const Color surface = AppAppDesignSystem.surface;
  static const Color surfaceVariant = AppAppDesignSystem.surfaceVariant;
  static const Color outline = AppAppDesignSystem.outline;
  static const Color outlineVariant = AppAppDesignSystem.outlineVariant;
  static const Color onPrimary = AppAppDesignSystem.onPrimary;
  static const Color onBackground = AppAppDesignSystem.onBackground;
  static const Color onSurface = AppAppDesignSystem.onSurface;
  static const Color onSurfaceVariant = AppAppDesignSystem.onSurfaceVariant;
  
  // Semantic Colors
  static const Color success = AppAppDesignSystem.success;
  static const Color warning = AppAppDesignSystem.warning;
  static const Color error = AppAppDesignSystem.error;
  
  // Typography
  static const String fontFamily = AppAppDesignSystem.fontFamily;
  
  // Text Styles - Forward to AppDesignSystem
  static const TextStyle displayLarge = AppAppDesignSystem.displayLarge;
  static const TextStyle displayMedium = AppAppDesignSystem.displayMedium;
  static const TextStyle displaySmall = AppAppDesignSystem.displaySmall;
  static const TextStyle headlineLarge = AppAppDesignSystem.headlineLarge;
  static const TextStyle headlineMedium = AppAppDesignSystem.headlineMedium;
  static const TextStyle headlineSmall = AppAppDesignSystem.headlineSmall;
  static const TextStyle titleLarge = AppAppDesignSystem.titleLarge;
  static const TextStyle titleMedium = AppAppDesignSystem.titleMedium;
  static const TextStyle titleSmall = AppAppDesignSystem.titleSmall;
  static const TextStyle bodyLarge = AppAppDesignSystem.bodyLarge;
  static const TextStyle bodyMedium = AppAppDesignSystem.bodyMedium;
  static const TextStyle bodySmall = AppAppDesignSystem.bodySmall;
  static const TextStyle labelLarge = AppAppDesignSystem.labelLarge;
  static const TextStyle labelMedium = AppAppDesignSystem.labelMedium;
  static const TextStyle labelSmall = AppAppDesignSystem.labelSmall;
  
  // Spacing
  static const double spaceXS = AppAppDesignSystem.spaceXS;
  static const double spaceSM = AppAppDesignSystem.spaceSM;
  static const double spaceMD = AppAppDesignSystem.spaceMD;
  static const double spaceLG = AppAppDesignSystem.spaceLG;
  static const double spaceXL = AppAppDesignSystem.spaceXL;
  static const double space2XL = AppAppDesignSystem.space2XL;
  static const double space3XL = AppAppDesignSystem.space3XL;
  
  // Border Radius
  static const double radiusXS = AppAppDesignSystem.radiusXS;
  static const double radiusSM = AppAppDesignSystem.radiusSM;
  static const double radiusMD = AppAppDesignSystem.radiusMD;
  static const double radiusLG = AppAppDesignSystem.radiusLG;
  static const double radiusXL = AppAppDesignSystem.radiusXL;
  static const double radiusFull = AppAppDesignSystem.radiusFull;
  
  // Elevation/Shadows
  static List<BoxShadow> get shadowSM => AppAppDesignSystem.shadowSM;
  static List<BoxShadow> get shadowMD => AppAppDesignSystem.shadowMD;
  static List<BoxShadow> get shadowLG => AppAppDesignSystem.shadowLG;
  
  // Animation Durations
  static const Duration animationFast = AppAppDesignSystem.durationFast;
  static const Duration animationMedium = AppAppDesignSystem.durationMedium;
  static const Duration animationSlow = AppAppDesignSystem.durationSlow;
  
  // Breakpoints
  static const double breakpointMobile = AppAppDesignSystem.breakpointMobile;
  static const double breakpointTablet = AppAppDesignSystem.breakpointTablet;
  static const double breakpointDesktop = AppAppDesignSystem.breakpointDesktop;
  
  // Component Dimensions
  static const double buttonHeight = AppAppDesignSystem.buttonHeightMD;
  static const double buttonHeightSM = AppAppDesignSystem.buttonHeightSM;
  static const double searchBarHeight = AppAppDesignSystem.inputHeight;
  static const double chipHeight = AppAppDesignSystem.buttonHeightSM;
  static const double iconSize = AppAppDesignSystem.iconSizeLG;
  static const double iconSizeSM = AppAppDesignSystem.iconSizeMD;
  static const double iconSizeLG = AppAppDesignSystem.iconSizeXL;
  
  // Layout
  static const double maxContentWidth = AppAppDesignSystem.maxContentWidth;
  static const double sidebarWidth = AppAppDesignSystem.sidebarWidth;
  static const double appBarHeight = AppAppDesignSystem.appBarHeight;
  
  // Grid
  static const double gridGap = AppAppDesignSystem.gridGutter;
  static const double gridGapSM = AppAppDesignSystem.spaceSM;
  
  // Helper methods for responsive design
  static bool isMobile(BuildContext context) => AppAppDesignSystem.isMobile(context);
  static bool isTablet(BuildContext context) => AppAppDesignSystem.isTablet(context);
  static bool isDesktop(BuildContext context) => AppAppDesignSystem.isDesktop(context);
  
  static double getResponsiveValue(
    BuildContext context, {
    required double mobile,
    required double tablet,
    required double desktop,
  }) => AppAppDesignSystem.getResponsiveValue(
    context,
    mobile: mobile,
    tablet: tablet,
    desktop: desktop,
  );
  
  static EdgeInsets getResponsivePadding(BuildContext context) => 
      AppAppDesignSystem.getResponsivePadding(context);
}
