import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';
import 'typography.dart';

/// Central Material 3 theme configuration for the app
final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: AppDesignSystem.lightTheme.colorScheme,
  textTheme: appTypography,
  scaffoldBackgroundColor: AppDesignSystem.background,
  dividerColor: AppDesignSystem.outline,
  fontFamily: AppDesignSystem.fontFamily,
  visualDensity: VisualDensity.adaptivePlatformDensity,
  // Add more theme customizations as needed
);

/// Optionally, add dark theme support if required
final ThemeData appDarkTheme = ThemeData(
  useMaterial3: true,
  colorScheme: AppDesignSystem.darkTheme.colorScheme,
  textTheme: appTypography,
  scaffoldBackgroundColor: AppDesignSystem.darkBackground,
  dividerColor: AppDesignSystem.darkOutlineVariant,
  fontFamily: AppDesignSystem.fontFamily,
  visualDensity: VisualDensity.adaptivePlatformDensity,
);
