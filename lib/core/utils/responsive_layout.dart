import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class ResponsiveLayout {
  // Screen size breakpoints (following common breakpoints)
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;

  // Web is always treated as a website, regardless of the operating
  // system hosting the browser. Width selects the responsive website layout:
  // mobile browser, tablet-sized site, or desktop-site viewport. This also
  // handles Chrome's "Desktop site" mode on Android/iOS.
  //
  // Native Android/iOS apps retain their platform-specific layout family.
  static DeviceType getDeviceType(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (kIsWeb) {
      if (width < mobileBreakpoint) return DeviceType.mobile;
      if (width < tabletBreakpoint) return DeviceType.tablet;
      return DeviceType.desktop;
    }

    final platform = defaultTargetPlatform;
    if (platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux) {
      return DeviceType.desktop;
    }
    if (platform == TargetPlatform.android ||
        platform == TargetPlatform.iOS ||
        platform == TargetPlatform.fuchsia) {
      return width >= tabletBreakpoint ? DeviceType.tablet : DeviceType.mobile;
    }
    if (width < mobileBreakpoint) return DeviceType.mobile;
    if (width < tabletBreakpoint) return DeviceType.tablet;
    return DeviceType.desktop;
  }

  // Get appropriate grid count based on screen width
  static int getCrossAxisCount(BuildContext context, {int defaultCount = 2}) {
    final width = MediaQuery.of(context).size.width;

    if (width < mobileBreakpoint) {
      return defaultCount; // Usually 2 for mobile
    } else if (width < tabletBreakpoint) {
      return defaultCount + 1; // Usually 3 for tablet
    } else if (width < desktopBreakpoint) {
      return defaultCount + 2; // Usually 4 for small desktop
    } else {
      return defaultCount + 3; // Usually 5 for large desktop
    }
  }

  // Get appropriate child aspect ratio for product cards based on device
  static double getChildAspectRatio(BuildContext context) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.mobile:
        return 0.55; // Taller cards for mobile
      case DeviceType.tablet:
        return 0.65; // Slightly wider cards for tablet
      case DeviceType.desktop:
        return 0.75; // Wider cards for desktop
    }
  }

  // Get appropriate horizontal padding based on device
  static EdgeInsets getHorizontalPadding(BuildContext context) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.mobile:
        return const EdgeInsets.symmetric(horizontal: 16);
      case DeviceType.tablet:
        return const EdgeInsets.symmetric(horizontal: 24);
      case DeviceType.desktop:
        return const EdgeInsets.symmetric(horizontal: 32);
    }
  }

  // Get appropriate spacing between grid items
  static double getGridSpacing(BuildContext context) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.mobile:
        return 16;
      case DeviceType.tablet:
        return 20;
      case DeviceType.desktop:
        return 24;
    }
  }

  // Check if the current platform is web
  static bool isWebPlatform() {
    return kIsWeb;
  }

  // Method to get font size based on device type
  static double getFontSize(BuildContext context, double baseFontSize) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.mobile:
        return baseFontSize;
      case DeviceType.tablet:
        return baseFontSize * 1.1;
      case DeviceType.desktop:
        return baseFontSize * 1.2;
    }
  }
}

// Enum to represent different device types
enum DeviceType { mobile, tablet, desktop }

// Extension methods for responsive UI
extension ResponsiveUI on BuildContext {
  // Get screen size
  Size get screenSize => MediaQuery.of(this).size;

  // Check if current device is mobile
  bool get isMobile =>
      ResponsiveLayout.getDeviceType(this) == DeviceType.mobile;

  // Check if current device is tablet
  bool get isTablet =>
      ResponsiveLayout.getDeviceType(this) == DeviceType.tablet;

  // Check if current device is desktop
  bool get isDesktop =>
      ResponsiveLayout.getDeviceType(this) == DeviceType.desktop;

  // Get appropriate font size
  double responsiveFontSize(double size) =>
      ResponsiveLayout.getFontSize(this, size);
}

// Custom responsive grid delegate
class ResponsiveGridDelegate extends SliverGridDelegateWithFixedCrossAxisCount {
  ResponsiveGridDelegate({
    required BuildContext context,
    int defaultCrossAxisCount = 2,
    double? childAspectRatio,
    double? mainAxisSpacing,
    double? crossAxisSpacing,
  }) : super(
         crossAxisCount: ResponsiveLayout.getCrossAxisCount(
           context,
           defaultCount: defaultCrossAxisCount,
         ),
         childAspectRatio:
             childAspectRatio ?? ResponsiveLayout.getChildAspectRatio(context),
         mainAxisSpacing:
             mainAxisSpacing ?? ResponsiveLayout.getGridSpacing(context),
         crossAxisSpacing:
             crossAxisSpacing ?? ResponsiveLayout.getGridSpacing(context),
       );
}
