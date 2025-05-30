import 'package:flutter/material.dart';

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
      backgroundImageUrl: "https://images.pexels.com/photos/3935702/pexels-photo-3935702.jpeg"
    ),
    
    // Island escape
    "ISLAND ESCAPE": SectionTheme(
      backgroundColor: Colors.cyan.shade50,
      titleColor: Colors.teal.shade900,
      accentColor: Colors.orange,
      backgroundImageUrl: "https://images.pexels.com/photos/1450372/pexels-photo-1450372.jpeg"
    ),
    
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
  static SectionTheme getThemeForSection(String title) {
    return sectionThemes[title] ?? sectionThemes["default"]!;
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
