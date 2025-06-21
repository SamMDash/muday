import 'design_system.dart';

class HomeScreenConstants {
  // Scroll thresholds
  static const double scrollToTopThreshold = 800.0;
  static const double stickyHeaderThreshold = 80.0;
  
  // Animation durations - Using design system
  static const Duration fadeAnimationDuration = DesignSystem.animationFast;
  static const Duration scrollAnimationDuration = DesignSystem.animationSlow;
  static const Duration filterAnimationDuration = DesignSystem.animationMedium;
  
  // UI constants - Using design system
  static const double searchBarHeight = DesignSystem.searchBarHeight;
  static const double sectionSpacing = DesignSystem.spaceLG;
  static const double bottomPadding = 90.0;
  static const double mobileBottomPadding = 70.0;
  static const double scrollToTopButtonBottom = 90.0;
  static const double scrollToTopButtonRight = DesignSystem.spaceMD;
  
  // Dynamic positions
  static const double defaultTopOffset = 100.0;
  static const double stickyTopOffset = 144.0;
  
  // Breakpoints - Using design system
  static const double mobileBreakpoint = DesignSystem.breakpointMobile;
  static const double tabletBreakpoint = DesignSystem.breakpointTablet;
  static const double desktopBreakpoint = DesignSystem.breakpointDesktop;
  
  // Content dimensions
  static const double maxContentWidth = DesignSystem.maxContentWidth;
  
  // Grid and layout
  static const double gridSpacing = DesignSystem.gridGap;
  static const double cardElevation = 2.0;
  
  // Banner dimensions
  static const double bannerAspectRatio = 2.5;
  static const double mobileBannerAspectRatio = 1.2;
}