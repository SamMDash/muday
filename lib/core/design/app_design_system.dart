import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/core/utils/responsive_layout.dart';
import 'muday_brand_tokens.dart';

/// Central design system and theme configuration for the entire application.
/// This is the single source of truth for all design tokens, colors, typography,
/// spacing, and component styles.
class AppDesignSystem {
  // ===========================================================================
  // COLOR PALETTE
  // ===========================================================================

  /// Whether the app is currently rendering the dark theme. The root widget
  /// sets this from the theme-mode provider so the token getters below
  /// resolve to the right palette everywhere they are referenced.
  static bool _darkMode = false;
  static bool get isDark => _darkMode;
  static set darkMode(bool value) => _darkMode = value;

  // Light-palette constants (referenced by the getters below).
  static const Color _primaryLight = MudayBrandTokens.bronze;
  static const Color _primaryVariantLight = Color(0xFFB88D50);
  static const Color _primaryPressedLight = Color(0xFF755025);
  static const Color _headingLight = MudayBrandTokens.ink;

  /// Primary color palette - Ethiopian contemporary luxury (antique gold on warm ivory)
  static Color get primary => _darkMode ? darkPrimary : _primaryLight;
  static Color get primaryVariant => _darkMode ? darkPrimaryVariant : _primaryVariantLight;
  static Color get primaryPressed => _darkMode ? darkPrimaryVariant : _primaryPressedLight;
  static const Color secondary = MudayBrandTokens.mutedTeal;
  static const Color tertiary = MudayBrandTokens.copper;
  static const Color calm = Color(0xFF0F47AF); // Blue (Optional)

  /// Heading color (stronger than body ink)
  static Color get heading => _darkMode ? darkOnSurface : _headingLight;

  /// Surface colors
  static Color get surface => _darkMode ? darkSurface : MudayBrandTokens.porcelain;
  static Color get surfaceVariant => _darkMode ? darkSurfaceVariant : MudayBrandTokens.sand;
  static Color get surfaceContainer => _darkMode ? darkSurfaceContainer : const Color(0xFFF0E9DE);
  static Color get surfaceContainerHigh => _darkMode ? darkSurfaceContainerHigh : MudayBrandTokens.stone;

  /// Background colors
  // Keep light-mode page canvases transparent so the app-wide Ethiopian
  // photographic backdrop can show through every Scaffold. The root app
  // provides the warm ivory base; foreground cards retain opaque surfaces.
  static Color get background => Colors.transparent;
  static Color get backgroundVariant => _darkMode ? darkBackgroundVariant : const Color(0xFFF0E9DE);

  /// Border and outline colors
  static Color get outline => _darkMode ? darkOutline : const Color(0xFFD4C6B4);
  static Color get outlineVariant => _darkMode ? darkOutlineVariant : const Color(0xFFEBE2D5);
  static Color get border => _darkMode ? darkBorder : MudayBrandTokens.stone;
  static Color get borderLight => _darkMode ? darkBorderLight : const Color(0xFFEBE2D5);

  /// Text colors
  static Color get onPrimary => _darkMode ? darkOnPrimary : Colors.white;
  static Color get onSurface => _darkMode ? darkOnSurface : MudayBrandTokens.ink;
  static Color get onSurfaceVariant => _darkMode ? darkOnSurfaceVariant : MudayBrandTokens.mutedInk;
  static Color get onSurfaceSecondary => _darkMode ? darkOnSurfaceSecondary : const Color(0xFF8B7C6C);
  static Color get onBackground => _darkMode ? darkOnBackground : MudayBrandTokens.ink;

  /// Semantic colors
  static Color get success => _darkMode ? darkSuccess : const Color(0xFF2E7D32);
  static Color get successContainer => _darkMode ? darkSuccessContainer : const Color(0xFFE8F5E8);
  static Color get warning => _darkMode ? darkWarning : const Color(0xFFED6C02);
  static Color get warningContainer => _darkMode ? darkWarningContainer : const Color(0xFFFFF3E0);
  static Color get error => _darkMode ? darkError : const Color(0xFFD32F2F);
  static Color get errorContainer => _darkMode ? darkErrorContainer : const Color(0xFFFFEBEE);
  static Color get info => _darkMode ? darkInfo : const Color(0xFF1976D2);
  static Color get infoContainer => _darkMode ? darkInfoContainer : const Color(0xFFE3F2FD);

  /// On semantic colors
  static const Color onSuccess = Colors.white;
  static const Color onWarning = Colors.white;
  static const Color onError = Colors.white;
  static const Color onInfo = Colors.white;

  /// Interactive states
  static Color get hover => _darkMode ? darkHover : const Color(0xFFF5F5F5);
  static Color get pressed => _darkMode ? darkPressed : const Color(0xFFEEEEEE);
  static Color get focused => _darkMode ? darkFocused : const Color(0xFFE0E0E0);
  static Color get selected => _darkMode ? darkSelected : const Color(0xFFE8F4FD);
  static Color get disabled => _darkMode ? darkDisabled : const Color(0xFFBDBDBD);

  /// Overlay colors
  static Color get scrim => Colors.black.withValues(alpha: 0.6);
  static Color get overlay => _darkMode ? darkOverlay : Colors.black.withValues(alpha: 0.05);
  static Color get overlayLight => _darkMode ? darkOverlayLight : Colors.white.withValues(alpha: 0.8);
  static Color get shadow => Colors.black.withValues(alpha: 0.2);

  // ===========================================================================
  // DARK THEME COLORS
  // ===========================================================================

  /// Dark theme color palette (Adapted for marketplace theme)
  static const Color darkPrimary = MudayBrandTokens.champagne;
  static const Color darkPrimaryVariant = Color(0xFFD2B274);
  static const Color darkSecondary = MudayBrandTokens.mutedTeal;
  static const Color darkTertiary = MudayBrandTokens.copper;

  /// Dark surface colors
  static const Color darkSurface = MudayBrandTokens.darkSurface;
  static const Color darkSurfaceVariant = MudayBrandTokens.darkElevated;
  static const Color darkSurfaceContainer = Color(0xFF41362C);
  static const Color darkSurfaceContainerHigh = MudayBrandTokens.darkRaised;

  /// Dark background colors
  static const Color darkBackground = MudayBrandTokens.espresso;
  static const Color darkBackgroundVariant = Color(0xFF29221D);

  /// Dark border and outline colors
  static const Color darkOutline = Color(0xFF665541);
  static const Color darkOutlineVariant = Color(0xFF493D32);
  static const Color darkBorder = Color(0xFF514438);
  static const Color darkBorderLight = Color(0xFF40352B);

  /// Dark text colors
  static const Color darkOnPrimary = MudayBrandTokens.espresso;
  static const Color darkOnSurface = MudayBrandTokens.darkText;
  static const Color darkOnSurfaceVariant = MudayBrandTokens.darkMuted;
  static const Color darkOnSurfaceSecondary = Color(0xFFA99B8A);
  static const Color darkOnBackground = MudayBrandTokens.darkText;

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
  static const Color darkHover = Color(0xFF493D32);
  static const Color darkPressed = Color(0xFF554638);
  static const Color darkFocused = Color(0xFF665541);
  static const Color darkSelected = Color(0xFF4B3A27);
  static const Color darkDisabled = Color(0xFF555555);

  /// Dark overlay colors
  static Color get darkScrim => Colors.black.withValues(alpha: 0.8);
  static Color get darkOverlay => Colors.white.withValues(alpha: 0.05);
  static Color get darkOverlayLight => Colors.black.withValues(alpha: 0.3);

  // ===========================================================================
  // WARM ETHIOPIAN ACCENT COLORS (For home screen and highlights)
  // ===========================================================================

  /// Cultural Gradients
  static final LinearGradient ethiopianGradient = LinearGradient(
    colors: [MudayBrandTokens.mutedTeal, MudayBrandTokens.antiqueGold, MudayBrandTokens.copper],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static final LinearGradient ethiopianGradientHorizontal = LinearGradient(
    colors: [MudayBrandTokens.mutedTeal, MudayBrandTokens.antiqueGold, MudayBrandTokens.copper],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Warm accent palettes for heritage/cultural sections
  static const Color warmBeige = Color(0xFFC9A575);
  static const Color warmBeigeLight = Color(0xFFE8D5C4);
  static const Color warmBeigeDark = Color(0xFF9F7A55);

  // Legacy gold aliases remapped onto the marketplace accent scale so
  // existing usages inherit the current palette (theme-aware).
  static Color get warmGold => primary;
  static Color get warmGoldLight => primaryVariant;
  static Color get warmGoldDark => primaryPressed;

  static Color get warmBrown => MudayBrandTokens.bronze;
  static Color get warmBrownLight => const Color(0xFFB58B62);
  static Color get warmBrownDark => const Color(0xFF69472D);

  static Color get warmCream => background;
  static const Color warmOcher = Color(0xFFB88D50);

  /// Dark theme warm colors
  static const Color darkWarmBeige = Color(0xFFD4B5A0);
  static const Color darkWarmGold = MudayBrandTokens.champagne;
  static const Color darkWarmBrown = Color(0xFFA08860);
  static const Color darkWarmCream = Color(0xFFEBDDCE);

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
  static final TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallbacks,
    fontSize: 57,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    height: 1.1,
    color: onSurface,
  );

  static final TextStyle displayMedium = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallbacks,
    fontSize: 45,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
    color: onSurface,
  );

  static final TextStyle displaySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
    color: onSurface,
  );

  /// Headline text styles (for section headers)
  static final TextStyle headlineLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.25,
    color: onSurface,
  );

  static final TextStyle headlineMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
    color: onSurface,
  );

  static final TextStyle headlineSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
    color: onSurface,
  );

  /// Title text styles (for component headers)
  static final TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.4,
    color: onSurface,
  );

  static final TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
    height: 1.5,
    color: onSurface,
  );

  static final TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.4,
    color: onSurface,
  );

  /// Body text styles (for main content)
  static final TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
    height: 1.6,
    color: onSurface,
  );

  static final TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    height: 1.6,
    color: onSurface,
  );

  static final TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    height: 1.5,
    color: onSurfaceVariant,
  );

  /// Label text styles (for UI elements, buttons, etc.)
  static final TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.4,
    color: onSurface,
  );

  static final TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    height: 1.3,
    color: onSurface,
  );

  static final TextStyle labelSmall = TextStyle(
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
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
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
      color: Color(0xFF141310).withValues(alpha: 0.04),
      blurRadius: 1,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get shadowSM => [
    BoxShadow(
      color: Color(0xFF141310).withValues(alpha: 0.06),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get shadowMD => [
    BoxShadow(
      color: Color(0xFF141310).withValues(alpha: 0.08),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get shadowLG => [
    BoxShadow(
      color: Color(0xFF141310).withValues(alpha: 0.12),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get shadowXL => [
    BoxShadow(
      color: Color(0xFF141310).withValues(alpha: 0.16),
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

  /// Layout family follows the device/browser platform identity. Viewport
  /// width is reserved for sizing content, not deciding mobile vs desktop.
  static bool isMobile(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.mobile;

  static bool isTablet(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.tablet;

  static bool isDesktop(BuildContext context) =>
      ResponsiveLayout.getDeviceType(context) == DeviceType.desktop;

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
        mobile: 2.0,
        tablet: 6.0,
        desktop: 12.0,
      ),
    );
  }

  /// Shared horizontal gutter for every section on the Muday home screen.
  /// Uses the compact Material layout margin on phones and scales up on wider layouts.
  static double getHomeContentInset(BuildContext context) {
    // Compact storefront gutters: 75% less horizontal inset than the
    // previous 16/24/32 px spacing, while preserving a safe edge margin.
    return getResponsiveValue(
      context,
      mobile: 4.0,
      tablet: 6.0,
      desktop: 8.0,
    );
  }

  static EdgeInsets getHomeContentPadding(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: getHomeContentInset(context));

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

  /// Get currency symbol based on locale (currently fixed to ETB)
  static String getCurrencySymbol(BuildContext context) => 'ETB ';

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

  static ColorScheme get _lightColorScheme => ColorScheme.light(
    primary: primary,
    onPrimary: Colors.white, // White text on green primary
    secondary: secondary,
    onSecondary: Colors.white, // White text on Green secondary
    tertiary: tertiary,
    onTertiary: Colors.white, // White text on Red tertiary
    surface: surface,
    onSurface: onSurface,
    error: error,
    onError: Colors.white,
    outline: outline,
    outlineVariant: outlineVariant,
    onSurfaceVariant: onSurfaceVariant,
  );

  static AppBarTheme get _lightAppBarTheme => AppBarTheme(
    backgroundColor: background,
    foregroundColor: primary,
    elevation: 0,
    centerTitle: false,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: primary),
    titleTextStyle: headlineSmall.copyWith(
      color: primary,
      fontWeight: FontWeight.w600,
    ),
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark, // Dark icons for Android
      statusBarBrightness: Brightness.light, // Dark icons for iOS
    ),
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
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMD,
          vertical: spaceSM,
        ),
      );

  static IconThemeData get _lightIconTheme =>
      IconThemeData(color: onSurface, size: iconSizeMD);

  static IconThemeData get _lightPrimaryIconTheme =>
      IconThemeData(color: onPrimary, size: iconSizeMD);

  static CardThemeData get _lightCardTheme => CardThemeData(
    color: surface,
    elevation: cardElevation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLG),
    ),
  );

  static SnackBarThemeData get _lightSnackBarTheme => SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: onSurface,
    contentTextStyle: bodyMedium.copyWith(color: surface),
    actionTextColor: warmGold,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMD),
    ),
    elevation: 6,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    dismissDirection: DismissDirection.horizontal,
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
      snackBarTheme: _lightSnackBarTheme,
    );
  }

  /// Get TextTheme with proper font fallbacks using local Roboto fonts
  static TextTheme getTextTheme() {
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

  /// Get dark TextTheme with appropriate colors for dark mode using local Roboto fonts
  static TextTheme getDarkTextTheme() {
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

  // Dark theme helper methods
  static ColorScheme get _darkColorScheme => ColorScheme.dark(
    primary: darkPrimary,
    onPrimary: darkOnPrimary,
    secondary: darkSecondary,
    onSecondary: darkOnSurface,
    tertiary: darkTertiary,
    onTertiary: darkOnSurface,
    surface: darkSurface,
    onSurface: darkOnSurface,
    error: darkError,
    onError: darkBackground,
    outline: darkOutline,
    outlineVariant: darkOutlineVariant,
    onSurfaceVariant: darkOnSurfaceVariant,
    surfaceContainerHighest: darkSurfaceContainerHigh,
  );

  static AppBarTheme get _darkAppBarTheme => AppBarTheme(
    backgroundColor: darkBackground,
    foregroundColor: darkPrimary,
    elevation: 0,
    centerTitle: false,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: darkPrimary),
    titleTextStyle: headlineSmall.copyWith(
      color: darkPrimary,
      fontWeight: FontWeight.w600,
    ),
  );

  static ElevatedButtonThemeData get _darkElevatedButtonTheme =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkPrimary,
          foregroundColor: darkOnPrimary,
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
          borderSide: BorderSide(color: darkOutlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: BorderSide(color: darkOutlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMD),
          borderSide: BorderSide(color: darkPrimary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMD,
          vertical: spaceSM,
        ),
        fillColor: darkSurfaceVariant,
        filled: true,
      );

  static IconThemeData get _darkIconTheme =>
      IconThemeData(color: darkOnSurface, size: iconSizeMD);

  static IconThemeData get _darkPrimaryIconTheme =>
      IconThemeData(color: darkOnPrimary, size: iconSizeMD);

  static CardThemeData get _darkCardTheme => CardThemeData(
    color: darkSurface,
    elevation: cardElevation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLG),
    ),
  );

  static SnackBarThemeData get _darkSnackBarTheme => SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: darkSurfaceContainer,
    contentTextStyle: bodyMedium.copyWith(color: darkOnSurface),
    actionTextColor: warmGold,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMD),
    ),
    elevation: 6,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    dismissDirection: DismissDirection.horizontal,
  );

  /// Generate the warm, theme-aware Material 3 dark palette.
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
      snackBarTheme: _darkSnackBarTheme,
      scaffoldBackgroundColor: darkBackground,
      dividerColor: darkOutlineVariant,
      dialogTheme: DialogThemeData(backgroundColor: darkSurface),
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
