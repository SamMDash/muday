import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';
import '../../core/utils/responsive_layout.dart';

/// Responsive breakpoints and helpers
class ResponsiveTheme {
  static bool isMobile(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.mobile;

  static bool isTablet(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.tablet;

  static bool isDesktop(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.desktop;

  static double responsivePadding(BuildContext context) {
    if (isMobile(context)) return AppDesignSystem.spaceSM;
    if (isTablet(context)) return AppDesignSystem.spaceMD;
    return AppDesignSystem.spaceLG;
  }
}
