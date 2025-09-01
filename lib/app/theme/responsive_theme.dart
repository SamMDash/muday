import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';

/// Responsive breakpoints and helpers
class ResponsiveTheme {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < AppDesignSystem.breakpointSM;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= AppDesignSystem.breakpointSM &&
      MediaQuery.of(context).size.width < AppDesignSystem.breakpointLG;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= AppDesignSystem.breakpointLG;

  static double responsivePadding(BuildContext context) {
    if (isMobile(context)) return AppDesignSystem.spaceSM;
    if (isTablet(context)) return AppDesignSystem.spaceMD;
    return AppDesignSystem.spaceLG;
  }
}
