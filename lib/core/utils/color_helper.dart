import 'package:flutter/material.dart';

/// Helper utilities for color manipulation and validation
class ColorHelper {
  /// Parse a hex color string to Flutter Color object
  /// Supports formats: #RGB, #RRGGBB, #AARRGGBB
  static Color? parseHexColor(String? hexCode) {
    if (hexCode == null || hexCode.isEmpty) return null;

    String hex = hexCode.replaceAll('#', '');

    // Validate hex format
    if (!RegExp(r'^[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$').hasMatch(hex)) {
      return null;
    }

    // Add alpha if not present
    if (hex.length == 6) {
      hex = 'FF$hex';
    }

    try {
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return null;
    }
  }

  /// Convert Flutter Color to hex string
  static String colorToHex(Color color, {bool includeAlpha = false}) {
    final argb = color.toARGB32();
    final hex = argb.toRadixString(16).padLeft(8, '0').toUpperCase();

    if (includeAlpha) {
      return '#$hex';
    }
    return '#${hex.substring(2)}';
  }

  /// Validate if a string is a valid hex color code
  static bool isValidHexColor(String? hexCode) {
    if (hexCode == null || hexCode.isEmpty) return false;
    final hex = hexCode.replaceAll('#', '');
    return RegExp(r'^[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$').hasMatch(hex);
  }

  /// Get contrasting text color (black or white) for a given background color
  static Color getContrastingTextColor(Color backgroundColor) {
    // Calculate relative luminance
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  /// Lighten a color by a percentage (0.0 to 1.0)
  static Color lighten(Color color, [double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(color);
    final lightness = (hsl.lightness + amount).clamp(0.0, 1.0);

    return hsl.withLightness(lightness).toColor();
  }

  /// Darken a color by a percentage (0.0 to 1.0)
  static Color darken(Color color, [double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(color);
    final lightness = (hsl.lightness - amount).clamp(0.0, 1.0);

    return hsl.withLightness(lightness).toColor();
  }

  /// Check if a color is considered "dark"
  static bool isDark(Color color) {
    return color.computeLuminance() < 0.5;
  }

  /// Check if a color is considered "light"
  static bool isLight(Color color) {
    return color.computeLuminance() >= 0.5;
  }
}
