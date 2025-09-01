import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central design system and theme configuration for the entire application.
/// This is the single source of truth for all design tokens, colors, typography,
/// spacing, and component styles.
class AppDesignSystem {
  // ===========================================================================
  // COLOR PALETTE
  // ===========================================================================
  
  /// Primary color palette - monochromatic black & white theme
  static const Color primary = Colors.black;
  static const Color primaryVariant = Color(0xFF1A1A1A);
  static const Color secondary = Color(0xFF666666);
  static const Color tertiary = Color(0xFF999999);
  
  /// Surface colors
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFFAFAFA);
  static const Color surfaceContainer = Color(0xFFF5F5F5);
  static const Color surfaceContainerHigh = Color(0xFFEEEEEE);
  
  /// Background colors
  static const Color background = Colors.white;
  static const Color backgroundVariant = Color(0xFFFCFCFC);
  
  /// Border and outline colors
  static const Color outline = Color(0xFFE0E0E0);
  static const Color outlineVariant = Color(0xFFF0F0F0);
  static const Color border = Color(0xFFDDDDDD);
  static const Color borderLight = Color(0xFFF0F0F0);
  
  /// Text colors
  static const Color onPrimary = Colors.white;
  static const Color onSurface = Colors.black;
  static const Color onSurfaceVariant = Color(0xFF666666);
  static const Color onSurfaceSecondary = Color(0xFF888888);
  static const Color onBackground = Colors.black;
  
  /// Semantic colors
  static const Color success = Color(0xFF2E7D32);
  static const Color successContainer = Color(0xFFE8F5E8);
  static const Color warning = Color(0xFFED6C02);
  static const Color warningContainer = Color(0xFFFFF3E0);
  static const Color error = Color(0xFFD32F2F);
  static const Color errorContainer = Color(0xFFFFEBEE);
  static const Color info = Color(0xFF1976D2);
  static const Color infoContainer = Color(0xFFE3F2FD);
  
  /// Interactive states
  static const Color hover = Color(0xFFF5F5F5);
  static const Color pressed = Color(0xFFEEEEEE);
  static const Color focused = Color(0xFFE0E0E0);
  static const Color selected = Color(0xFFE8F4FD);
  static const Color disabled = Color(0xFFBDBDBD);
  
  /// Overlay colors
  static Color get scrim => Colors.black.withValues(alpha: 0.6);
  static Color get overlay => Colors.black.withValues(alpha: 0.05);
  static Color get overlayLight => Colors.white.withValues(alpha: 0.8);
  
  // ===========================================================================
  // TYPOGRAPHY
  // ===========================================================================  
  static const String fontFamily = 'Inter';
  static const String fontFamilyFallback = 'system-ui';  static const List<String> fontFamilyFallbacks = [
    'Material Icons', // For Material Icons
    'Noto Color Emoji', // For emoji support
    'Noto Sans', // For missing characters
    'Noto Serif', // Additional fallback
    'system-ui',
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Roboto',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];
  
  /// Display text styles (for large headers and hero content)
  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallbacks,
    fontSize: 57,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    height: 1.1,
    color: onSurface,
  );
  
  static const TextStyle displayMedium = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallbacks,
    fontSize: 45,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
    color: onSurface,
  );
  
  static const TextStyle displaySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
    color: onSurface,
  );
  
  /// Headline text styles (for section headers)
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.25,
    color: onSurface,
  );
  
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
    color: onSurface,
  );
  
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
    color: onSurface,
  );
  
  /// Title text styles (for component headers)
  static const TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.4,
    color: onSurface,
  );
  
  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
    height: 1.5,
    color: onSurface,
  );
  
  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.4,
    color: onSurface,
  );
  
  /// Body text styles (for main content)
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
    height: 1.6,
    color: onSurface,
  );
  
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    height: 1.6,
    color: onSurface,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    height: 1.5,
    color: onSurfaceVariant,
  );
  
  /// Label text styles (for UI elements, buttons, etc.)
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.4,
    color: onSurface,
  );
  
  static const TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    height: 1.3,
    color: onSurface,
  );
  
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    height: 1.3,
    color: onSurfaceVariant,
  );
  
  // ===========================================================================
  // SPACING SYSTEM
  // ===========================================================================
  
  /// Base spacing unit (4px grid system)
  static const double spaceUnit = 4.0;
  
  /// Spacing values following 4px grid
  static const double space1 = spaceUnit;       // 4px
  static const double space2 = spaceUnit * 2;   // 8px
  static const double space3 = spaceUnit * 3;   // 12px
  static const double space4 = spaceUnit * 4;   // 16px
  static const double space5 = spaceUnit * 5;   // 20px
  static const double space6 = spaceUnit * 6;   // 24px
  static const double space8 = spaceUnit * 8;   // 32px
  static const double space10 = spaceUnit * 10; // 40px
  static const double space12 = spaceUnit * 12; // 48px
  static const double space16 = spaceUnit * 16; // 64px
  static const double space20 = spaceUnit * 20; // 80px
  
  /// Semantic spacing aliases
  static const double spaceXS = space1;   // 4px
  static const double spaceSM = space2;   // 8px
  static const double spaceMD = space4;   // 16px
  static const double spaceLG = space6;   // 24px
  static const double spaceXL = space8;   // 32px
  static const double space2XL = space12; // 48px
  static const double space3XL = space16; // 64px
  
  // ===========================================================================
  // BORDER RADIUS
  // ===========================================================================
  
  static const double radiusNone = 0.0;
  static const double radiusXS = 2.0;
  static const double radiusSM = 4.0;
  static const double radiusMD = 8.0;
  static const double radiusLG = 12.0;
  static const double radiusXL = 16.0;
  static const double radius2XL = 20.0;
  static const double radius3XL = 24.0;
  static const double radiusFull = 999.0;
  
  // ===========================================================================
  // ELEVATION & SHADOWS
  // ===========================================================================
  
  static List<BoxShadow> get shadowNone => [];
  
  static List<BoxShadow> get shadowXS => [
    BoxShadow(
      color: primary.withValues(alpha: 0.03),
      blurRadius: 1,
      offset: const Offset(0, 1),
    ),
  ];
  
  static List<BoxShadow> get shadowSM => [
    BoxShadow(
      color: primary.withValues(alpha: 0.05),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];
  
  static List<BoxShadow> get shadowMD => [
    BoxShadow(
      color: primary.withValues(alpha: 0.08),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> get shadowLG => [
    BoxShadow(
      color: primary.withValues(alpha: 0.1),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> get shadowXL => [
    BoxShadow(
      color: primary.withValues(alpha: 0.12),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
  
  // ===========================================================================
  // ANIMATION & MOTION
  // ===========================================================================
  
  static const Duration durationInstant = Duration(milliseconds: 0);
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationMedium = Duration(milliseconds: 300);
  static const Duration durationSlow = Duration(milliseconds: 500);
  static const Duration durationSlower = Duration(milliseconds: 750);
  
  /// Animation curves
  static const Curve curveDefault = Curves.easeInOut;
  static const Curve curveEaseOut = Curves.easeOut;
  static const Curve curveEaseIn = Curves.easeIn;
  static const Curve curveBounce = Curves.bounceOut;
  
  // ===========================================================================
  // BREAKPOINTS & RESPONSIVE DESIGN
  // ===========================================================================
  
  static const double breakpointXS = 480.0;   // Small phones
  static const double breakpointSM = 640.0;   // Large phones
  static const double breakpointMD = 768.0;   // Tablets
  static const double breakpointLG = 1024.0;  // Small laptops
  static const double breakpointXL = 1280.0;  // Laptops
  static const double breakpoint2XL = 1536.0; // Large screens
  
  /// Legacy breakpoints for compatibility
  static const double breakpointMobile = breakpointMD;
  static const double breakpointTablet = breakpointLG;
  static const double breakpointDesktop = breakpointXL;
  
  // ===========================================================================
  // COMPONENT DIMENSIONS
  // ===========================================================================
  
  /// Button dimensions
  static const double buttonHeightSM = 32.0;
  static const double buttonHeightMD = 40.0;
  static const double buttonHeightLG = 48.0;
  static const double buttonHeightXL = 56.0;
  
  /// Input field dimensions
  static const double inputHeight = 48.0;
  static const double inputHeightSM = 40.0;
  static const double inputHeightLG = 56.0;
  
  /// Icon sizes
  static const double iconSizeXS = 12.0;
  static const double iconSizeSM = 16.0;
  static const double iconSizeMD = 20.0;
  static const double iconSizeLG = 24.0;
  static const double iconSizeXL = 32.0;
  static const double iconSize2XL = 40.0;
  
  /// Avatar sizes
  static const double avatarSizeSM = 32.0;
  static const double avatarSizeMD = 40.0;
  static const double avatarSizeLG = 48.0;
  static const double avatarSizeXL = 64.0;
  
  /// Card dimensions
  static const double cardMinHeight = 120.0;
  static const double cardElevation = 2.0;
  
  /// App bar dimensions
  static const double appBarHeight = 56.0;
  static const double appBarHeightLG = 64.0;
  
  /// Navigation dimensions
  static const double navBarHeight = 60.0;
  static const double tabBarHeight = 48.0;
  static const double sidebarWidth = 280.0;
  
  /// Layout constraints
  static const double maxContentWidth = 1200.0;
  static const double maxMobileWidth = 480.0;
  static const double gridGutter = spaceMD;
  
  // ===========================================================================
  // RESPONSIVE HELPERS
  // ===========================================================================
  
  static bool isXS(BuildContext context) {
    return MediaQuery.of(context).size.width < breakpointXS;
  }
  
  static bool isSM(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= breakpointXS && width < breakpointSM;
  }
  
  static bool isMD(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= breakpointSM && width < breakpointMD;
  }
  
  static bool isLG(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= breakpointMD && width < breakpointLG;
  }
  
  static bool isXL(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= breakpointLG && width < breakpointXL;
  }
  
  static bool is2XL(BuildContext context) {
    return MediaQuery.of(context).size.width >= breakpointXL;
  }
  
  /// Legacy methods for compatibility
  static bool isMobile(BuildContext context) => 
      MediaQuery.of(context).size.width <= breakpointMobile;
  
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width > breakpointMobile && width <= breakpointTablet;
  }
  
  static bool isDesktop(BuildContext context) => 
      MediaQuery.of(context).size.width > breakpointTablet;
  
  /// Get responsive value based on screen size
  static T getResponsiveValue<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile;
  }
  
  /// Enhanced responsive value getter with all breakpoints
  static T getResponsiveValueEnhanced<T>(
    BuildContext context, {
    required T xs, // Small phones
    T? sm,         // Large phones  
    T? md,         // Small tablets
    T? lg,         // Large tablets/small laptops
    T? xl,         // Laptops
    T? xxl,        // Large screens
  }) {
    if (is2XL(context) && xxl != null) return xxl;
    if (isXL(context) && xl != null) return xl;
    if (isLG(context) && lg != null) return lg;
    if (isMD(context) && md != null) return md;
    if (isSM(context) && sm != null) return sm;
    return xs;
  }
  
  /// Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context) {
    return EdgeInsets.symmetric(
      horizontal: getResponsiveValue(
        context,
        mobile: spaceMD,
        tablet: spaceLG,
        desktop: spaceXL,
      ),
    );
  }
  
  /// Get responsive grid column count
  static int getGridColumns(BuildContext context, {
    int mobile = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    return getResponsiveValue(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
    );
  }

  /// Enhanced grid column count with all breakpoints
  static int getGridColumnsEnhanced(BuildContext context, {
    int xs = 1,    // Extra small phones
    int sm = 2,    // Small phones
    int md = 2,    // Large phones/small tablets  
    int lg = 3,    // Tablets
    int xl = 4,    // Small laptops
    int xxl = 6,   // Large screens
  }) {
    return getResponsiveValueEnhanced(
      context,
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      xxl: xxl,
    );
  }

  /// Get responsive font size multiplier
  static double getResponsiveFontScale(BuildContext context) {
    return getResponsiveValue(
      context,
      mobile: 1.0,
      tablet: 1.1,
      desktop: 1.2,
    );
  }

  /// Get responsive margin/padding for content
  static EdgeInsets getContentPadding(BuildContext context) {
    return EdgeInsets.symmetric(
      horizontal: getResponsiveValueEnhanced(
        context,
        xs: spaceSM,     // 8px on very small screens
        sm: spaceMD,     // 16px on small phones
        md: spaceLG,     // 24px on large phones
        lg: spaceXL,     // 32px on tablets  
        xl: space2XL,    // 48px on laptops
        xxl: space3XL,   // 64px on large screens
      ),
    );
  }

  /// Get responsive card width
  static double getCardWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return getResponsiveValueEnhanced(
      context,
      xs: screenWidth - (spaceSM * 2),          // Full width minus small margins
      sm: screenWidth - (spaceMD * 2),          // Full width minus medium margins
      md: screenWidth * 0.9,                    // 90% width
      lg: (screenWidth - (spaceLG * 3)) / 2,    // Half width minus margins
      xl: (screenWidth - (spaceXL * 4)) / 3,    // Third width minus margins
      xxl: (screenWidth - (space2XL * 5)) / 4,  // Quarter width minus margins
    );
  }

  /// Get responsive aspect ratio for images/cards
  static double getAspectRatio(BuildContext context, {
    double mobile = 0.75,    // 3:4 aspect ratio
    double tablet = 0.8,     // 4:5 aspect ratio 
    double desktop = 0.85,   // Closer to square
  }) {
    return getResponsiveValue(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
    );
  }

  /// Check if current context supports hover interactions
  static bool supportsHover(BuildContext context) {
    return isDesktop(context);
  }

  /// Get appropriate scroll physics based on platform
  static ScrollPhysics getScrollPhysics(BuildContext context) {
    return isMobile(context) 
        ? const BouncingScrollPhysics()
        : const ClampingScrollPhysics();
  }
      tablet: tablet,
      desktop: desktop,
    );
  }
  
  // ===========================================================================
  // THEME GENERATION
  // ===========================================================================
  /// Generate light theme data
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: const [
        'Material Icons', // For Material Icons
        'system-ui',
        '-apple-system',
        'BlinkMacSystemFont',
        'Segoe UI',
        'Roboto',
        'Helvetica Neue',
        'Arial',
        'sans-serif',
      ],
      colorScheme: const ColorScheme.light(
        primary: primary,        onPrimary: onPrimary,
        secondary: secondary,
        onSecondary: onPrimary,
        surface: surface,
        onSurface: onSurface,
        error: error,
        onError: onPrimary,
        outline: outline,
        outlineVariant: outlineVariant,
        onSurfaceVariant: onSurfaceVariant,      ),
      textTheme: getTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: titleLarge,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(88, buttonHeightMD),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMD),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: primary, width: 2),
        ),        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMD,
          vertical: spaceSM,
        ),
      ),
      iconTheme: const IconThemeData(
        color: onSurface,
        size: iconSizeMD,
      ),
      primaryIconTheme: const IconThemeData(
        color: onPrimary,
        size: iconSizeMD,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: cardElevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLG),
        ),
      ),
    );  }
  
  /// Get TextTheme with proper font fallbacks using GoogleFonts
  static TextTheme getTextTheme() {
    try {
      // Use GoogleFonts.inter for the base theme, which will handle fallbacks better
      return GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.inter(textStyle: displayLarge),
        displayMedium: GoogleFonts.inter(textStyle: displayMedium),
        displaySmall: GoogleFonts.inter(textStyle: displaySmall),
        headlineLarge: GoogleFonts.inter(textStyle: headlineLarge),
        headlineMedium: GoogleFonts.inter(textStyle: headlineMedium),
        headlineSmall: GoogleFonts.inter(textStyle: headlineSmall),
        titleLarge: GoogleFonts.inter(textStyle: titleLarge),
        titleMedium: GoogleFonts.inter(textStyle: titleMedium),
        titleSmall: GoogleFonts.inter(textStyle: titleSmall),
        bodyLarge: GoogleFonts.inter(textStyle: bodyLarge),
        bodyMedium: GoogleFonts.inter(textStyle: bodyMedium),
        bodySmall: GoogleFonts.inter(textStyle: bodySmall),
        labelLarge: GoogleFonts.inter(textStyle: labelLarge),
        labelMedium: GoogleFonts.inter(textStyle: labelMedium),
        labelSmall: GoogleFonts.inter(textStyle: labelSmall),
      );
    } catch (e) {
      // Fallback to local font with fallbacks if GoogleFonts fails
      return TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        displaySmall: displaySmall,
        headlineLarge: headlineLarge,
        headlineMedium: headlineMedium,
        headlineSmall: headlineSmall,
        titleLarge: titleLarge,
        titleMedium: titleMedium,
        titleSmall: titleSmall,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      );
    }
  }
  
  /// Generate dark theme data (placeholder for future implementation)
  static ThemeData get darkTheme {
    // TODO: Implement dark theme when needed
    return lightTheme;
  }
}
