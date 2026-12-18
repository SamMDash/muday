import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

/// Constants and styles for section detail screens
class SectionStyles {
  // Standard sections
  static final Map<String, SectionTheme> sectionThemes = {
    // Flash sales and promotions
    "NEW STYLES ADDED": SectionTheme(
      backgroundColor: Colors.grey.shade50,
      titleColor: Colors.black,
      accentColor: Colors.red.shade700,
    ),

    // Vacation collections
    "VACATION COLLECTION": SectionTheme(
      backgroundColor: Colors.blue.shade50,
      titleColor: Colors.indigo.shade900,
      accentColor: Colors.amber.shade700,
      backgroundImageUrl:
          "https://images.pexels.com/photos/3935702/pexels-photo-3935702.jpeg",
    ),

    // Island escape (removed)

    // Exclusive offers
    "Exclusive Offer": SectionTheme(
      backgroundColor: Colors.amber.shade50,
      titleColor: Colors.brown.shade900,
      accentColor: Colors.deepOrange,
    ),

    // Shop the latest
    "Shop the Latest": SectionTheme(
      backgroundColor: Colors.white,
      titleColor: Colors.black,
      accentColor: Colors.black,
    ),

    // Default theme
    "default": SectionTheme(
      backgroundColor: Colors.white,
      titleColor: Colors.black,
      accentColor: Colors.blue,
    ),
  };

  /// Get theme for a section by title, returns default if not found
  static SectionTheme getThemeForSection(String title, {bool isDark = false}) {
    final baseTheme = sectionThemes[title] ?? sectionThemes["default"]!;
    if (!isDark) return baseTheme;

    return SectionTheme(
      backgroundColor: AppDesignSystem.background,
      titleColor: AppDesignSystem.heading,
      accentColor: AppDesignSystem.warmGold,
      backgroundImageUrl: baseTheme.backgroundImageUrl,
    );
  }
}

/// Theme data for a section
class SectionTheme {
  final Color backgroundColor;
  final Color titleColor;
  final Color accentColor;
  final String? backgroundImageUrl;

  SectionTheme({
    required this.backgroundColor,
    required this.titleColor,
    required this.accentColor,
    this.backgroundImageUrl,
  });
}
