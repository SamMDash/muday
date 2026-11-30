import 'package:flutter/foundation.dart' show kIsWeb;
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
  static const double desktopBreakpoint = 900.0;

  /// Breakpoint for tablet (3-column grid, no sidebar).
  static const double tabletBreakpoint = 768.0;

  /// Selects the desktop *website layout* using the browser's CSS viewport.
  ///
  /// The app-vs-website decision is made separately with [kIsWeb]. Once in
  /// the website, responsive breakpoints are viewport-based, as on normal
  /// ecommerce sites. Chrome's "Desktop site" mode expands the CSS viewport,
  /// allowing a phone browser to request the desktop website presentation.
  static bool isDesktopWeb(BuildContext context) =>
      kIsWeb && MediaQuery.sizeOf(context).width >= desktopBreakpoint;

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
