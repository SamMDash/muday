// DEPRECATED: Use ../../core/theme/app_theme_provider.dart instead
// This file is kept for backward compatibility during migration

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Legacy theme provider - Use appThemeProvider instead
/// This provider is deprecated and will be removed in future versions
@Deprecated(
  'Use appThemeProvider from core/theme/app_theme_provider.dart instead',
)
final themeProvider = StateProvider<bool>((ref) => false); // false for light mode, true for dark mode

/// Migration note: Replace usage of themeProvider with:
/// - appThemeProvider for theme state management
/// - Use ref.watch(appThemeProvider) instead of ref.watch(themeProvider)
/// - Use ref.read(appThemeProvider.notifier).toggleTheme() instead of ref.read(themeProvider.notifier).state = !ref.read(themeProvider)
