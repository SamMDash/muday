// DEPRECATED: Use ../../core/design/app_design_system.dart and ../../core/theme/app_theme_provider.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design/app_design_system.dart';
import '../../core/theme/app_theme_provider.dart';

/// Legacy theme constants - Use AppDesignSystem and AppThemeProvider instead
/// This class is deprecated and will be removed in future versions
@Deprecated('Use AppDesignSystem and AppThemeProvider instead')
class ThemeConstants {
  // UI Padding and margin values - Forward to design system
  static const double paddingXS = AppAppDesignSystem.spaceXS;
  static const double paddingS = AppAppDesignSystem.spaceSM;
  static const double paddingM = AppAppDesignSystem.spaceMD;
  static const double paddingL = AppAppDesignSystem.spaceLG;
  static const double paddingXL = AppAppDesignSystem.spaceXL;
  
  // Border radius values - Forward to design system
  static const double radiusXS = AppAppDesignSystem.radiusXS;
  static const double radiusS = AppAppDesignSystem.radiusSM;
  static const double radiusM = AppAppDesignSystem.radiusMD;
  static const double radiusL = AppAppDesignSystem.radiusLG;
  static const double radiusXL = AppAppDesignSystem.radiusXL;
  
  // Animation durations - Forward to design system
  static const int animFast = 150; // AppAppDesignSystem.durationFast.inMilliseconds
  static const int animNormal = 300; // AppAppDesignSystem.durationMedium.inMilliseconds
  static const int animSlow = 500; // AppAppDesignSystem.durationSlow.inMilliseconds
  
  // Theme colors - Forward to design system
  static const Color primaryColor = AppAppDesignSystem.primary;
  static const Color accentColor = AppAppDesignSystem.secondary;
  static const Color backgroundColor = AppAppDesignSystem.background;
  static const Color errorColor = AppAppDesignSystem.error;
  static const Color textColor = AppAppDesignSystem.onSurface;
  static const Color secondaryTextColor = AppAppDesignSystem.onSurfaceVariant;
  static const Color dividerColor = AppAppDesignSystem.outline;

  // Dark theme colors - Forward to design system (same for monochromatic theme)
  static const Color darkPrimaryColor = AppAppDesignSystem.primary;
  static const Color darkAccentColor = AppAppDesignSystem.secondary;
  static const Color darkBackgroundColor = AppAppDesignSystem.background;
  static const Color darkTextColor = AppAppDesignSystem.onSurface;
  static const Color darkSecondaryTextColor = AppAppDesignSystem.onSurfaceVariant;

  // Text styles - Forward to design system
  static const TextStyle headingStyle = AppAppDesignSystem.headlineLarge;
  static const TextStyle subheadingStyle = AppAppDesignSystem.headlineMedium;
  static const TextStyle bodyStyle = AppAppDesignSystem.bodyLarge;
}

// Legacy theme data - Use AppTheme.getThemeData() instead
@Deprecated('Use AppTheme.getThemeData() instead')
final ThemeData lightTheme = AppTheme.getThemeData(ThemeMode.light);

@Deprecated('Use AppTheme.getThemeData() instead')
final ThemeData darkTheme = AppTheme.getThemeData(ThemeMode.dark);

// Legacy theme provider - Use themeModeProvider instead
@Deprecated('Use themeModeProvider instead')
final themeProvider = StateProvider<bool>((ref) => false);