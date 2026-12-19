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

  /// Minimal page-edge gutter used by responsive screen content.
  static double responsivePadding(BuildContext context) {
    if (isMobile(context)) return 4.0;
    if (isTablet(context)) return 8.0;
    return 12.0;
  }
}
