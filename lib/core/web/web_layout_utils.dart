import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';

/// Web-specific layout constants and helpers.
/// All sizing decisions for the desktop web layout live here.
class WebLayout {
  WebLayout._();

  /// Width of the persistent left sidebar on desktop web.
  static const double sidebarWidth = 220.0;

  /// Maximum content width (centered gutters on very wide monitors).
  static const double contentMaxWidth = 1440.0;

  /// Breakpoint above which we show the desktop sidebar + top header.
  static const double desktopBreakpoint = 1024.0;

  /// Breakpoint for tablet (3-column grid, no sidebar).
  static const double tabletBreakpoint = 768.0;

  /// Selects the desktop *website layout*.
  ///
  /// Web-vs-native is decided exclusively by [kIsWeb] in the application
  /// shell. This helper only chooses between desktop and mobile website
  /// presentations. Desktop-site mode in mobile browsers commonly exposes a
  /// desktop-sized CSS viewport, so the viewport is intentionally considered
  /// alongside the browser platform identity.
  static bool isDesktopWeb(BuildContext context) {
    if (!kIsWeb) return false;
    final platform = defaultTargetPlatform;
    final isDesktopPlatform = platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux;
    return isDesktopPlatform ||
        MediaQuery.sizeOf(context).width >= desktopBreakpoint;
  }

  /// Tablet classification is based on a mobile platform plus available width.
  static bool isTabletWeb(BuildContext context) =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  /// Returns the number of product grid columns appropriate for the current width.
  static int gridColumnCount(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (kIsWeb) {
      if (w >= 1440) return 5;
      if (w >= 1200) return 4;
      if (w >= desktopBreakpoint) return 4;
      if (w >= tabletBreakpoint) return 3;
    }
    return w >= tabletBreakpoint ? 3 : 2;
  }

  /// Wraps [child] in a centered, max-width constraint for desktop web.
  static Widget constrain(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: contentMaxWidth),
          child: child,
        ),
      );
}
