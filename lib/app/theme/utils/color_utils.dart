import 'package:flutter/material.dart';

/// Utility class for color operations used throughout the app
class ColorUtils {
  /// Maps a color name to its corresponding Color object
  static Color mapNameToColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'blue':
        return Colors.blue;
      case 'brown':
        return Colors.brown;
      case 'red':
        return Colors.red;
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      default:
        return Colors.transparent; // Fallback for unknown colors
    }
  }

  // Alias for backward compatibility with existing code
  static Color mapColorNameToColor(String colorName) =>
      mapNameToColor(colorName);

  /// Determines if a color is light (useful for choosing contrasting text color)
  static bool isLightColor(Color color) {
    // Check if a color is light (to determine text color)
    return color.computeLuminance() > 0.5;
  }

  /// Returns an appropriate text color (black or white) based on background color
  static Color contrastingTextColor(Color backgroundColor) {
    return isLightColor(backgroundColor) ? Colors.black : Colors.white;
  }

  /// Create a color with opacity using the custom 'withValues' method
  static Color withOpacity(Color color, double opacity) {
    return color.withValues(alpha: opacity);
  }

  /// Create a color with alpha (0-255)
  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }
}
