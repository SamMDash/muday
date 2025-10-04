import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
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

  /// On semantic colors
  static const Color onSuccess = Colors.white;
  static const Color onWarning = Colors.white;
  static const Color onError = Colors.white;
  static const Color onInfo = Colors.white;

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
  static Color get shadow => Colors.black.withValues(alpha: 0.2);

  // ===========================================================================
  // DARK THEME COLORS
  // ===========================================================================

  /// Dark theme color palette
  static const Color darkPrimary = Color(0xFFE8E8E8);
  static const Color darkPrimaryVariant = Color(0xFFB0B0B0);
  static const Color darkSecondary = Color(0xFFB0B0B0);
  static const Color darkTertiary = Color(0xFF808080);

  /// Dark surface colors
  static const Color darkSurface = Color(0xFF121212);
  static const Color darkSurfaceVariant = Color(0xFF1E1E1E);
  static const Color darkSurfaceContainer = Color(0xFF2A2A2A);
  static const Color darkSurfaceContainerHigh = Color(0xFF353535);

  /// Dark background colors
  static const Color darkBackground = Color(0xFF0F0F0F);
  static const Color darkBackgroundVariant = Color(0xFF151515);

  /// Dark border and outline colors
  static const Color darkOutline = Color(0xFF404040);
  static const Color darkOutlineVariant = Color(0xFF2A2A2A);
  static const Color darkBorder = Color(0xFF353535);
  static const Color darkBorderLight = Color(0xFF2A2A2A);

  /// Dark text colors
  static const Color darkOnPrimary = Color(0xFF1A1A1A);
  static const Color darkOnSurface = Color(0xFFE8E8E8);
  static const Color darkOnSurfaceVariant = Color(0xFFB0B0B0);
  static const Color darkOnSurfaceSecondary = Color(0xFF999999);
  static const Color darkOnBackground = Color(0xFFE8E8E8);

  /// Dark semantic colors
  static const Color darkSuccess = Color(0xFF4CAF50);
  static const Color darkSuccessContainer = Color(0xFF1B5E20);
  static const Color darkWarning = Color(0xFFFF9800);
  static const Color darkWarningContainer = Color(0xFFE65100);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkErrorContainer = Color(0xFF690005);
  static const Color darkInfo = Color(0xFF2196F3);
  static const Color darkInfoContainer = Color(0xFF0D47A1);

  /// Dark interactive states
  static const Color darkHover = Color(0xFF2A2A2A);
  static const Color darkPressed = Color(0xFF353535);
  static const Color darkFocused = Color(0xFF404040);
  static const Color darkSelected = Color(0xFF1A2332);
  static const Color darkDisabled = Color(0xFF555555);

  /// Dark overlay colors
  static Color get darkScrim => Colors.black.withValues(alpha: 0.8);
  static Color get darkOverlay => Colors.white.withValues(alpha: 0.05);
  static Color get darkOverlayLight => Colors.black.withValues(alpha: 0.3);

  // ===========================================================================
  // TYPOGRAPHY
  // ===========================================================================
  static const String fontFamily = 'Roboto';
  static const String fontFamilyFallback = 'system-ui';
  static const List<String> fontFamilyFallbacks = [
    'Material Icons', // For Material Icons
    'Noto Color Emoji', // For emoji support
    'Noto Sans', // For missing characters
    'Noto Serif', // Additional fallback
    'system-ui',
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Inter', // Fallback to Inter if Roboto fails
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
  static const double space1 = spaceUnit; // 4px
  static const double space2 = spaceUnit * 2; // 8px
  static const double space3 = spaceUnit * 3; // 12px
  static const double space4 = spaceUnit * 4; // 16px
  static const double space5 = spaceUnit * 5; // 20px
  static const double space6 = spaceUnit * 6; // 24px
  static const double space8 = spaceUnit * 8; // 32px
  static const double space10 = spaceUnit * 10; // 40px
  static const double space12 = spaceUnit * 12; // 48px
  static const double space16 = spaceUnit * 16; // 64px
  static const double space20 = spaceUnit * 20; // 80px

  /// Semantic spacing aliases
  static const double spaceXS = space1; // 4px
  static const double spaceSM = space2; // 8px
  static const double spaceMD = space4; // 16px
  static const double spaceLG = space6; // 24px
  static const double spaceXL = space8; // 32px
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

  static const double breakpointXS = 480.0; // Small phones
  static const double breakpointSM = 640.0; // Large phones
  static const double breakpointMD = 768.0; // Tablets
  static const double breakpointLG = 1024.0; // Small laptops
  static const double breakpointXL = 1280.0; // Laptops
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
  static int getGridColumns(
    BuildContext context, {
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

  // ===========================================================================
  // THEME UTILITIES
  // ===========================================================================

  /// Check if the current theme is dark
  static bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  /// Get theme-aware color based on current brightness
  static Color getThemeAwareColor(
    BuildContext context, {
    required Color light,
    required Color dark,
  }) {
    return isDarkMode(context) ? dark : light;
  }

  /// Get adaptive surface color
  static Color getSurfaceColor(BuildContext context) {
    return getThemeAwareColor(context, light: surface, dark: darkSurface);
  }

  /// Get adaptive text color
  static Color getTextColor(BuildContext context) {
    return getThemeAwareColor(context, light: onSurface, dark: darkOnSurface);
  }

  /// Get adaptive border color
  static Color getBorderColor(BuildContext context) {
    return getThemeAwareColor(context, light: outline, dark: darkOutline);
  }

  // ===========================================================================
  // THEME GENERATION
  // ===========================================================================

  // Helper methods to build theme components
  static List<String> get _fontFallbacks => const [
    'Material Icons', // For Material Icons
    'system-ui',
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Roboto',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];

  static ColorScheme get _lightColorScheme => const ColorScheme.light(
    primary: primary,
    onPrimary: onPrimary,
    secondary: secondary,
    onSecondary: onPrimary,
    surface: surface,
    onSurface: onSurface,
    error: error,
    onError: onPrimary,
    outline: outline,
    outlineVariant: outlineVariant,
    onSurfaceVariant: onSurfaceVariant,
  );

  static AppBarTheme get _lightAppBarTheme => AppBarTheme(
    backgroundColor: surface,
    foregroundColor: onSurface,
    elevation: 0,
    centerTitle: true,
    titleTextStyle: titleLarge,
  );

  static ElevatedButtonThemeData get _lightElevatedButtonTheme =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(88, buttonHeightMD),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMD),
          ),
        ),
      );

  static InputDecorationTheme get _lightInputDecorationTheme =>
      InputDecorationTheme(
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
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMD,
          vertical: spaceSM,
        ),
      );

  static IconThemeData get _lightIconTheme =>
      const IconThemeData(color: onSurface, size: iconSizeMD);

  static IconThemeData get _lightPrimaryIconTheme =>
      const IconThemeData(color: onPrimary, size: iconSizeMD);

  static CardThemeData get _lightCardTheme => CardThemeData(
    color: surface,
    elevation: cardElevation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLG),
    ),
  );

  /// Generate light theme data
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: _fontFallbacks,
      colorScheme: _lightColorScheme,
      textTheme: getTextTheme(),
      appBarTheme: _lightAppBarTheme,
      elevatedButtonTheme: _lightElevatedButtonTheme,
      inputDecorationTheme: _lightInputDecorationTheme,
      iconTheme: _lightIconTheme,
      primaryIconTheme: _lightPrimaryIconTheme,
      cardTheme: _lightCardTheme,
    );
  }

  /// Get TextTheme with proper font fallbacks using GoogleFonts
  static TextTheme getTextTheme() {
    // On web, avoid GoogleFonts asset lookup to prevent AssetManifest errors
    if (kIsWeb) {
      return const TextTheme(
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

    try {
      // Use GoogleFonts.roboto for non-web platforms
      return GoogleFonts.robotoTextTheme().copyWith(
        displayLarge: GoogleFonts.roboto(textStyle: displayLarge),
        displayMedium: GoogleFonts.roboto(textStyle: displayMedium),
        displaySmall: GoogleFonts.roboto(textStyle: displaySmall),
        headlineLarge: GoogleFonts.roboto(textStyle: headlineLarge),
        headlineMedium: GoogleFonts.roboto(textStyle: headlineMedium),
        headlineSmall: GoogleFonts.roboto(textStyle: headlineSmall),
        titleLarge: GoogleFonts.roboto(textStyle: titleLarge),
        titleMedium: GoogleFonts.roboto(textStyle: titleMedium),
        titleSmall: GoogleFonts.roboto(textStyle: titleSmall),
        bodyLarge: GoogleFonts.roboto(textStyle: bodyLarge),
        bodyMedium: GoogleFonts.roboto(textStyle: bodyMedium),
        bodySmall: GoogleFonts.roboto(textStyle: bodySmall),
        labelLarge: GoogleFonts.roboto(textStyle: labelLarge),
        labelMedium: GoogleFonts.roboto(textStyle: labelMedium),
        labelSmall: GoogleFonts.roboto(textStyle: labelSmall),
      );
    } catch (e) {
      // Fallback to local font with fallbacks if GoogleFonts fails
      return const TextTheme(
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

  /// Get dark TextTheme with appropriate colors for dark mode
  static TextTheme getDarkTextTheme() {
    // On web, avoid GoogleFonts to prevent AssetManifest errors
    if (kIsWeb) {
      // Dark theme text colors
      const Color darkOnSurface = Color(0xFFE8E8E8);
      const Color darkOnSurfaceVariant = Color(0xFFB0B0B0);

      // Create dark versions of text styles
      final darkDisplayLarge = displayLarge.copyWith(color: darkOnSurface);
      final darkDisplayMedium = displayMedium.copyWith(color: darkOnSurface);
      final darkDisplaySmall = displaySmall.copyWith(color: darkOnSurface);
      final darkHeadlineLarge = headlineLarge.copyWith(color: darkOnSurface);
      final darkHeadlineMedium = headlineMedium.copyWith(color: darkOnSurface);
      final darkHeadlineSmall = headlineSmall.copyWith(color: darkOnSurface);
      final darkTitleLarge = titleLarge.copyWith(color: darkOnSurface);
      final darkTitleMedium = titleMedium.copyWith(color: darkOnSurface);
      final darkTitleSmall = titleSmall.copyWith(color: darkOnSurface);
      final darkBodyLarge = bodyLarge.copyWith(color: darkOnSurface);
      final darkBodyMedium = bodyMedium.copyWith(color: darkOnSurface);
      final darkBodySmall = bodySmall.copyWith(color: darkOnSurfaceVariant);
      final darkLabelLarge = labelLarge.copyWith(color: darkOnSurface);
      final darkLabelMedium = labelMedium.copyWith(color: darkOnSurface);
      final darkLabelSmall = labelSmall.copyWith(color: darkOnSurfaceVariant);

      return TextTheme(
        displayLarge: darkDisplayLarge,
        displayMedium: darkDisplayMedium,
        displaySmall: darkDisplaySmall,
        headlineLarge: darkHeadlineLarge,
        headlineMedium: darkHeadlineMedium,
        headlineSmall: darkHeadlineSmall,
        titleLarge: darkTitleLarge,
        titleMedium: darkTitleMedium,
        titleSmall: darkTitleSmall,
        bodyLarge: darkBodyLarge,
        bodyMedium: darkBodyMedium,
        bodySmall: darkBodySmall,
        labelLarge: darkLabelLarge,
        labelMedium: darkLabelMedium,
        labelSmall: darkLabelSmall,
      );
    }
    // Dark theme text colors
    const Color darkOnSurface = Color(0xFFE8E8E8);
    const Color darkOnSurfaceVariant = Color(0xFFB0B0B0);

    // Create dark versions of text styles
    final darkDisplayLarge = displayLarge.copyWith(color: darkOnSurface);
    final darkDisplayMedium = displayMedium.copyWith(color: darkOnSurface);
    final darkDisplaySmall = displaySmall.copyWith(color: darkOnSurface);
    final darkHeadlineLarge = headlineLarge.copyWith(color: darkOnSurface);
    final darkHeadlineMedium = headlineMedium.copyWith(color: darkOnSurface);
    final darkHeadlineSmall = headlineSmall.copyWith(color: darkOnSurface);
    final darkTitleLarge = titleLarge.copyWith(color: darkOnSurface);
    final darkTitleMedium = titleMedium.copyWith(color: darkOnSurface);
    final darkTitleSmall = titleSmall.copyWith(color: darkOnSurface);
    final darkBodyLarge = bodyLarge.copyWith(color: darkOnSurface);
    final darkBodyMedium = bodyMedium.copyWith(color: darkOnSurface);
    final darkBodySmall = bodySmall.copyWith(color: darkOnSurfaceVariant);
    final darkLabelLarge = labelLarge.copyWith(color: darkOnSurface);
    final darkLabelMedium = labelMedium.copyWith(color: darkOnSurface);
    final darkLabelSmall = labelSmall.copyWith(color: darkOnSurfaceVariant);

    try {
      // Use GoogleFonts.roboto for the dark theme as well
      return GoogleFonts.robotoTextTheme().copyWith(
        displayLarge: GoogleFonts.roboto(textStyle: darkDisplayLarge),
        displayMedium: GoogleFonts.roboto(textStyle: darkDisplayMedium),
        displaySmall: GoogleFonts.roboto(textStyle: darkDisplaySmall),
        headlineLarge: GoogleFonts.roboto(textStyle: darkHeadlineLarge),
        headlineMedium: GoogleFonts.roboto(textStyle: darkHeadlineMedium),
        headlineSmall: GoogleFonts.roboto(textStyle: darkHeadlineSmall),
        titleLarge: GoogleFonts.roboto(textStyle: darkTitleLarge),
        titleMedium: GoogleFonts.roboto(textStyle: darkTitleMedium),
        titleSmall: GoogleFonts.roboto(textStyle: darkTitleSmall),
        bodyLarge: GoogleFonts.roboto(textStyle: darkBodyLarge),
        bodyMedium: GoogleFonts.roboto(textStyle: darkBodyMedium),
        bodySmall: GoogleFonts.roboto(textStyle: darkBodySmall),
        labelLarge: GoogleFonts.roboto(textStyle: darkLabelLarge),
        labelMedium: GoogleFonts.roboto(textStyle: darkLabelMedium),
        labelSmall: GoogleFonts.roboto(textStyle: darkLabelSmall),
      );
    } catch (e) {
      // Fallback to local font with fallbacks if GoogleFonts fails
      return TextTheme(
        displayLarge: darkDisplayLarge,
        displayMedium: darkDisplayMedium,
        displaySmall: darkDisplaySmall,
        headlineLarge: darkHeadlineLarge,
        headlineMedium: darkHeadlineMedium,
        headlineSmall: darkHeadlineSmall,
        titleLarge: darkTitleLarge,
        titleMedium: darkTitleMedium,
        titleSmall: darkTitleSmall,
        bodyLarge: darkBodyLarge,
        bodyMedium: darkBodyMedium,
        bodySmall: darkBodySmall,
        labelLarge: darkLabelLarge,
        labelMedium: darkLabelMedium,
        labelSmall: darkLabelSmall,
      );
    }
  }

  // Dark theme helper methods
  static ColorScheme get _darkColorScheme => const ColorScheme.dark(
    primary: Color(0xFFE8E8E8), // Light gray for primary in dark theme
    onPrimary: Color(0xFF1A1A1A), // Dark text on light primary
    secondary: Color(0xFFB0B0B0), // Lighter secondary for dark mode
    onSecondary: Color(0xFF1A1A1A),
    surface: Color(0xFF121212), // Material 3 dark surface
    onSurface: Color(0xFFE8E8E8),
    error: Color(0xFFFFB4AB), // Material 3 dark error color
    onError: Color(0xFF690005),
    outline: Color(0xFF404040), // Darker outline for dark mode
    outlineVariant: Color(0xFF2A2A2A), // Subtle outline variant
    onSurfaceVariant: Color(0xFFB0B0B0), // Muted text in dark mode
    surfaceContainerHighest: Color(0xFF1E1E1E), // Slightly lighter surface
  );

  static AppBarTheme get _darkAppBarTheme => const AppBarTheme(
    backgroundColor: Color(0xFF121212),
    foregroundColor: Color(0xFFE8E8E8),
    elevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(
      fontFamily: fontFamily,
      fontSize: 22,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.4,
      color: Color(0xFFE8E8E8),
    ),
  );

  static ElevatedButtonThemeData get _darkElevatedButtonTheme =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(
            0xFFE8E8E8,
          ), // Light button on dark theme
          foregroundColor: const Color(0xFF1A1A1A), // Dark text on light button
          minimumSize: const Size(88, buttonHeightMD),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMD),
          ),
        ),
      );

  static InputDecorationTheme get _darkInputDecorationTheme =>
      InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: Color(0xFF404040)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: Color(0xFF404040)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: const BorderSide(color: Color(0xFFE8E8E8), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMD,
          vertical: spaceSM,
        ),
        fillColor: const Color(0xFF1E1E1E),
        filled: true,
      );

  static IconThemeData get _darkIconTheme =>
      const IconThemeData(color: Color(0xFFE8E8E8), size: iconSizeMD);

  static IconThemeData get _darkPrimaryIconTheme => const IconThemeData(
    color: Color(0xFF1A1A1A), // Dark icons on light primary
    size: iconSizeMD,
  );

  static CardThemeData get _darkCardTheme => CardThemeData(
    color: const Color(0xFF1E1E1E), // Dark card surface
    elevation: cardElevation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLG),
    ),
  );

  /// Generate dark theme data with proper Material 3 dark colors
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: _fontFallbacks,
      colorScheme: _darkColorScheme,
      textTheme: getDarkTextTheme(),
      appBarTheme: _darkAppBarTheme,
      elevatedButtonTheme: _darkElevatedButtonTheme,
      inputDecorationTheme: _darkInputDecorationTheme,
      iconTheme: _darkIconTheme,
      primaryIconTheme: _darkPrimaryIconTheme,
      cardTheme: _darkCardTheme,
      scaffoldBackgroundColor: const Color(0xFF0F0F0F),
      dividerColor: const Color(0xFF2A2A2A),
      dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF1E1E1E)),
    );
  } // ===========================================================================
  // LEGACY ALIASES FOR BACKWARD COMPATIBILITY
  // ===========================================================================

  /// Animation duration aliases
  static const Duration animationFast = durationFast;
  static const Duration animationMedium = durationMedium;
  static const Duration animationSlow = durationSlow;

  /// Button height aliases
  static const double buttonHeight = buttonHeightMD;

  /// Icon size aliases
  static const double iconSize = iconSizeMD;
}
