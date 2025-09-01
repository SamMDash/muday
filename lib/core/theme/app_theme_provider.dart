import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../design/app_design_system.dart';

/// Centralized theme management for the application
/// Handles theme state, persistence, and provides access to current theme

// ===========================================================================
// THEME PROVIDERS
// ===========================================================================

/// Theme mode provider (light/dark)
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(),
);

/// Current theme data provider
final themeDataProvider = Provider<ThemeData>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  return themeMode == ThemeMode.dark 
      ? AppAppDesignSystem.darkTheme 
      : AppAppDesignSystem.lightTheme;
});

/// Is dark mode active provider
final isDarkModeProvider = Provider<bool>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  return themeMode == ThemeMode.dark;
});

// ===========================================================================
// THEME MODE NOTIFIER
// ===========================================================================

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.light) {
    _loadThemeMode();
  }

  /// Load theme mode from storage
  Future<void> _loadThemeMode() async {
    try {
      // TODO: Implement proper storage when SharedPreferences is available
      // For now, default to light mode
      state = ThemeMode.light;
    } catch (e) {
      // If loading fails, default to light mode
      state = ThemeMode.light;
    }
  }

  /// Toggle between light and dark mode
  void toggleTheme() {
    final newMode = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    setThemeMode(newMode);
  }

  /// Set specific theme mode
  void setThemeMode(ThemeMode mode) {
    state = mode;
    _saveThemeMode(mode);
  }

  /// Save theme mode to storage
  Future<void> _saveThemeMode(ThemeMode mode) async {
    try {
      // TODO: Implement proper storage when SharedPreferences is available
      // await SharedPreferences.getInstance().then((prefs) {
      //   prefs.setString(AppConstants.themeKey, mode.name);
      // });
    } catch (e) {
      // Handle save error silently for now
    }
  }

  /// Set light mode
  void setLightMode() => setThemeMode(ThemeMode.light);

  /// Set dark mode
  void setDarkMode() => setThemeMode(ThemeMode.dark);

  /// Set system mode (follows device setting)
  void setSystemMode() => setThemeMode(ThemeMode.system);

  /// Check if current mode is light
  bool get isLight => state == ThemeMode.light;

  /// Check if current mode is dark
  bool get isDark => state == ThemeMode.dark;

  /// Check if current mode is system
  bool get isSystem => state == ThemeMode.system;
}

// ===========================================================================
// THEME EXTENSIONS
// ===========================================================================

/// Extension to easily access theme-related methods from BuildContext
extension ThemeExtension on BuildContext {
  /// Get current theme data
  ThemeData get theme => Theme.of(this);

  /// Get current color scheme
  ColorScheme get colorScheme => theme.colorScheme;

  /// Get current text theme
  TextTheme get textTheme => theme.textTheme;

  /// Check if current theme is dark
  bool get isDarkMode => theme.brightness == Brightness.dark;

  /// Check if current theme is light
  bool get isLightMode => theme.brightness == Brightness.light;

  /// Get responsive value based on screen size
  T responsive<T>({
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    return AppAppDesignSystem.getResponsiveValue(
      this,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
    );
  }

  /// Get responsive padding
  EdgeInsets get responsivePadding => AppAppDesignSystem.getResponsivePadding(this);

  /// Check if screen is mobile
  bool get isMobile => AppAppDesignSystem.isMobile(this);

  /// Check if screen is tablet
  bool get isTablet => AppAppDesignSystem.isTablet(this);

  /// Check if screen is desktop
  bool get isDesktop => AppAppDesignSystem.isDesktop(this);

  /// Get screen width
  double get screenWidth => MediaQuery.of(this).size.width;

  /// Get screen height
  double get screenHeight => MediaQuery.of(this).size.height;

  /// Get safe area padding
  EdgeInsets get safePadding => MediaQuery.of(this).padding;

  /// Get keyboard height
  double get keyboardHeight => MediaQuery.of(this).viewInsets.bottom;
}

// ===========================================================================
// THEME UTILITIES
// ===========================================================================

class AppTheme {  /// Get theme data for specific mode
  static ThemeData getThemeData(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return AppAppDesignSystem.darkTheme;
      case ThemeMode.light:
      case ThemeMode.system:
        return AppAppDesignSystem.lightTheme;
    }
  }

  /// Generate MaterialApp theme configuration
  static MaterialAppThemeConfig getMaterialAppTheme(ThemeMode mode) {
    return MaterialAppThemeConfig(
      theme: AppAppDesignSystem.lightTheme,
      darkTheme: AppAppDesignSystem.darkTheme,
      themeMode: mode,
    );
  }

  /// Create custom color scheme variations
  static ColorScheme createCustomColorScheme({
    required Color primaryColor,
    Brightness brightness = Brightness.light,
  }) {
    return ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    );
  }
  /// Apply theme to specific component
  static ThemeData applyComponentTheme(
    ThemeData baseTheme, {
    AppBarTheme? appBarTheme,
    ElevatedButtonThemeData? elevatedButtonTheme,
    InputDecorationTheme? inputDecorationTheme,
    CardThemeData? cardTheme,
  }) {
    return baseTheme.copyWith(
      appBarTheme: appBarTheme ?? baseTheme.appBarTheme,
      elevatedButtonTheme: elevatedButtonTheme ?? baseTheme.elevatedButtonTheme,
      inputDecorationTheme: inputDecorationTheme ?? baseTheme.inputDecorationTheme,
      cardTheme: cardTheme ?? baseTheme.cardTheme,
    );
  }

  /// Get contrast color for given background
  static Color getContrastColor(Color backgroundColor) {
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  /// Check if color is dark
  static bool isColorDark(Color color) {
    return color.computeLuminance() < 0.5;
  }

  /// Adjust color brightness
  static Color adjustBrightness(Color color, double factor) {
    assert(factor >= 0.0 && factor <= 2.0);
    
    final hsl = HSLColor.fromColor(color);
    final adjustedLightness = (hsl.lightness * factor).clamp(0.0, 1.0);
    
    return hsl.withLightness(adjustedLightness).toColor();
  }

  /// Create disabled color variant
  static Color createDisabledColor(Color color) {
    return color.withValues(alpha: 0.38);
  }

  /// Create hover color variant
  static Color createHoverColor(Color color) {
    return color.withValues(alpha: 0.08);
  }

  /// Create pressed color variant
  static Color createPressedColor(Color color) {
    return color.withValues(alpha: 0.12);
  }
}

// ===========================================================================
// THEME CONFIGURATION MODELS
// ===========================================================================

/// Material app theme configuration
class MaterialAppThemeConfig {
  final ThemeData theme;
  final ThemeData darkTheme;
  final ThemeMode themeMode;

  const MaterialAppThemeConfig({
    required this.theme,
    required this.darkTheme,
    required this.themeMode,
  });
}

/// Theme state for advanced theme management
class ThemeState {
  final ThemeMode mode;
  final bool isSystemMode;
  final Brightness systemBrightness;
  final ThemeData currentTheme;

  const ThemeState({
    required this.mode,
    required this.isSystemMode,
    required this.systemBrightness,
    required this.currentTheme,
  });

  ThemeState copyWith({
    ThemeMode? mode,
    bool? isSystemMode,
    Brightness? systemBrightness,
    ThemeData? currentTheme,
  }) {
    return ThemeState(
      mode: mode ?? this.mode,
      isSystemMode: isSystemMode ?? this.isSystemMode,
      systemBrightness: systemBrightness ?? this.systemBrightness,
      currentTheme: currentTheme ?? this.currentTheme,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ThemeState &&
        other.mode == mode &&
        other.isSystemMode == isSystemMode &&
        other.systemBrightness == systemBrightness &&
        other.currentTheme == currentTheme;
  }

  @override
  int get hashCode {
    return Object.hash(mode, isSystemMode, systemBrightness, currentTheme);
  }
}

// ===========================================================================
// THEME WIDGETS
// ===========================================================================

/// Widget that rebuilds when theme changes
class ThemeBuilder extends ConsumerWidget {
  final Widget Function(BuildContext context, ThemeData theme, bool isDark) builder;

  const ThemeBuilder({
    super.key,
    required this.builder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeDataProvider);
    final isDark = ref.watch(isDarkModeProvider);
    
    return builder(context, theme, isDark);
  }
}

/// Theme toggle button widget
class ThemeToggleButton extends ConsumerWidget {
  final bool showLabel;
  final IconData? lightIcon;
  final IconData? darkIcon;

  const ThemeToggleButton({
    super.key,
    this.showLabel = false,
    this.lightIcon,
    this.darkIcon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);

    if (showLabel) {
      return TextButton.icon(
        onPressed: themeNotifier.toggleTheme,
        icon: Icon(isDark 
            ? (lightIcon ?? Icons.light_mode) 
            : (darkIcon ?? Icons.dark_mode)),
        label: Text(isDark ? 'Light Mode' : 'Dark Mode'),
      );
    }

    return IconButton(
      onPressed: themeNotifier.toggleTheme,
      icon: Icon(isDark 
          ? (lightIcon ?? Icons.light_mode) 
          : (darkIcon ?? Icons.dark_mode)),
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
    );
  }
}
