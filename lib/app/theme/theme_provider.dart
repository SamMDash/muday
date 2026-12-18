import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/design/app_design_system.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/app_logger.dart';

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
  final systemBrightness = ref.watch(systemBrightnessProvider);
  switch (themeMode) {
    case ThemeMode.dark:
      return AppDesignSystem.darkTheme;
    case ThemeMode.light:
      return AppDesignSystem.lightTheme;
    case ThemeMode.system:
      return systemBrightness == Brightness.dark
          ? AppDesignSystem.darkTheme
          : AppDesignSystem.lightTheme;
  }
});

/// Is dark mode active provider (considers system mode)
final isDarkModeProvider = Provider<bool>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  final systemBrightness = ref.watch(systemBrightnessProvider);

  switch (themeMode) {
    case ThemeMode.dark:
      return true;
    case ThemeMode.light:
      return false;
    case ThemeMode.system:
      // Follow the OS/browser setting (prefers-color-scheme on web).
      return systemBrightness == Brightness.dark;
  }
});

/// System brightness provider for detecting system theme changes
final systemBrightnessProvider = StateProvider<Brightness>(
  (ref) => Brightness.light,
);

/// Enhanced theme data provider that considers system brightness for system mode
final enhancedThemeDataProvider = Provider<ThemeData>((ref) {
  final themeMode = ref.watch(themeModeProvider);
  final systemBrightness = ref.watch(systemBrightnessProvider);

  switch (themeMode) {
    case ThemeMode.dark:
      return AppDesignSystem.darkTheme;
    case ThemeMode.light:
      return AppDesignSystem.lightTheme;
    case ThemeMode.system:
      return systemBrightness == Brightness.dark
          ? AppDesignSystem.darkTheme
          : AppDesignSystem.lightTheme;
  }
});

// ===========================================================================
// THEME MODE NOTIFIER
// ===========================================================================

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadThemeMode();
  }

  /// Load theme mode from storage
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeModeString = prefs.getString(AppConstants.themeKey);

      if (themeModeString != null) {
        switch (themeModeString) {
          case 'dark':
            state = ThemeMode.dark;
            break;
          case 'light':
            state = ThemeMode.light;
            break;
          case 'system':
            state = ThemeMode.system;
            break;
          default:
            state = ThemeMode.system;
        }
      } else {
        // Follow the device theme until the user chooses a preference.
        state = ThemeMode.system;
      }
    } catch (e) {
      // Follow the device theme if local preference loading fails.
      state = ThemeMode.system;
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.themeKey, mode.name);
    } catch (e, stackTrace) {
      // Handle save error silently for now
      AppLogger.error('Failed to save theme mode', e, stackTrace);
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

  /// Clear saved theme preference (reset to default)
  Future<void> clearThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.themeKey);
      state = ThemeMode.system; // Reset to system default
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear theme preference', e, stackTrace);
    }
  }

  /// Get current theme mode as string
  String get currentThemeName {
    switch (state) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  /// Check if a theme preference is stored
  Future<bool> hasStoredPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(AppConstants.themeKey);
    } catch (e) {
      return false;
    }
  }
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
  T responsive<T>({required T mobile, T? tablet, T? desktop}) {
    return AppDesignSystem.getResponsiveValue(
      this,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
    );
  }

  /// Get responsive padding
  EdgeInsets get responsivePadding =>
      AppDesignSystem.getResponsivePadding(this);

  /// Check if screen is mobile
  bool get isMobile => AppDesignSystem.isMobile(this);

  /// Check if screen is tablet
  bool get isTablet => AppDesignSystem.isTablet(this);

  /// Check if screen is desktop
  bool get isDesktop => AppDesignSystem.isDesktop(this);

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

class AppTheme {
  /// Get theme data for specific mode
  static ThemeData getThemeData(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return AppDesignSystem.darkTheme;
      case ThemeMode.light:
      case ThemeMode.system:
        return AppDesignSystem.lightTheme;
    }
  }

  /// Generate MaterialApp theme configuration
  static MaterialAppThemeConfig getMaterialAppTheme(ThemeMode mode) {
    return MaterialAppThemeConfig(
      theme: AppDesignSystem.lightTheme,
      darkTheme: AppDesignSystem.darkTheme,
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
      inputDecorationTheme:
          inputDecorationTheme ?? baseTheme.inputDecorationTheme,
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
  final Widget Function(BuildContext context, ThemeData theme, bool isDark)
  builder;

  const ThemeBuilder({super.key, required this.builder});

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
        icon: Icon(
          isDark
              ? (lightIcon ?? Icons.light_mode)
              : (darkIcon ?? Icons.dark_mode),
        ),
        label: Text(isDark ? 'Light Mode' : 'Dark Mode'),
      );
    }

    return IconButton(
      onPressed: themeNotifier.toggleTheme,
      icon: Icon(
        isDark
            ? (lightIcon ?? Icons.light_mode)
            : (darkIcon ?? Icons.dark_mode),
      ),
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
    );
  }
}

/// System theme detector widget that updates system brightness
class SystemThemeDetector extends ConsumerWidget {
  final Widget child;

  const SystemThemeDetector({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Update system brightness provider when system theme changes
    final systemBrightness = MediaQuery.of(context).platformBrightness;

    // Update the system brightness provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A queued frame callback can run after this ConsumerWidget is removed.
      // Never read or mutate a provider through a disposed WidgetRef.
      if (!context.mounted) return;

      final controller = ref.read(systemBrightnessProvider.notifier);
      if (controller.state != systemBrightness) {
        controller.state = systemBrightness;
      }
    });

    return child;
  }
}

/// Enhanced theme mode selector with all three options
class ThemeModeSelector extends ConsumerWidget {
  final bool showIcons;
  final MainAxisAlignment alignment;

  const ThemeModeSelector({
    super.key,
    this.showIcons = true,
    this.alignment = MainAxisAlignment.spaceEvenly,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(themeModeProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);

    return Row(
      mainAxisAlignment: alignment,
      children: [
        _buildThemeOption(
          context,
          mode: ThemeMode.light,
          icon: Icons.light_mode,
          label: 'Light',
          isSelected: currentMode == ThemeMode.light,
          onTap: () => themeNotifier.setLightMode(),
        ),
        _buildThemeOption(
          context,
          mode: ThemeMode.dark,
          icon: Icons.dark_mode,
          label: 'Dark',
          isSelected: currentMode == ThemeMode.dark,
          onTap: () => themeNotifier.setDarkMode(),
        ),
        _buildThemeOption(
          context,
          mode: ThemeMode.system,
          icon: Icons.brightness_auto,
          label: 'System',
          isSelected: currentMode == ThemeMode.system,
          onTap: () => themeNotifier.setSystemMode(),
        ),
      ],
    );
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required ThemeMode mode,
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spaceMD,
          vertical: AppDesignSystem.spaceSM,
        ),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
          border:
              isSelected ? Border.all(color: theme.colorScheme.primary) : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcons) ...[
              Icon(
                icon,
                color:
                    isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              const SizedBox(height: AppDesignSystem.spaceXS),
            ],
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color:
                    isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
