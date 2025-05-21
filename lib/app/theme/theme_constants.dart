import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// UI and Theme constants used throughout the app
class ThemeConstants {
  // UI Padding and margin values
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;
  
  // Border radius values
  static const double radiusXS = 4.0;
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  
  // Animation durations
  static const int animFast = 200;
  static const int animNormal = 300;
  static const int animSlow = 500;
  
  // Theme colors
  static final Color primaryColor = Color(0xFF3F51B5);
  static final Color accentColor = Color(0xFF00BCD4);
  static final Color backgroundColor = Color(0xFFF5F5F5);
  static final Color errorColor = Color(0xFFE53935);
  static final Color textColor = Color(0xFF212121);
  static final Color secondaryTextColor = Color(0xFF757575);
  static final Color dividerColor = Color(0xFFBDBDBD);

  // Dark theme colors
  static final Color darkPrimaryColor = Color(0xFF303F9F);
  static final Color darkAccentColor = Color(0xFF0097A7);
  static final Color darkBackgroundColor = Color(0xFF121212);
  static final Color darkTextColor = Color(0xFFFFFFFF);
  static final Color darkSecondaryTextColor = Color(0xFFB0B0B0);

  // Text styles
  static final TextStyle headingStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    fontFamily: 'Inter',
    color: textColor,
  );

  static final TextStyle subheadingStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    fontFamily: 'Inter',
    color: textColor,
  );

  static final TextStyle bodyStyle = TextStyle(
    fontSize: 16,
    fontFamily: 'Inter',
    color: textColor,
  );
}

// Theme data
final ThemeData lightTheme = ThemeData(
  primaryColor: ThemeConstants.primaryColor,
  colorScheme: ColorScheme.light(
    primary: ThemeConstants.primaryColor,
    secondary: ThemeConstants.accentColor,
    surface: ThemeConstants.backgroundColor,
    error: ThemeConstants.errorColor,
  ),
  scaffoldBackgroundColor: ThemeConstants.backgroundColor,
  fontFamily: 'Inter',
  appBarTheme: AppBarTheme(
    backgroundColor: ThemeConstants.primaryColor,
    elevation: 0,
    iconTheme: IconThemeData(color: Colors.white),
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      fontFamily: 'Inter',
    ),
  ),
  textTheme: TextTheme(
    displayLarge: ThemeConstants.headingStyle,
    displayMedium: ThemeConstants.subheadingStyle,
    bodyLarge: ThemeConstants.bodyStyle,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ThemeConstants.primaryColor,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusS),
      ),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.white,
    selectedItemColor: ThemeConstants.primaryColor,
    unselectedItemColor: ThemeConstants.secondaryTextColor,
  ),
);

final ThemeData darkTheme = ThemeData(
  primaryColor: ThemeConstants.darkPrimaryColor,
  colorScheme: ColorScheme.dark(
    primary: ThemeConstants.darkPrimaryColor,
    secondary: ThemeConstants.darkAccentColor,
    surface: ThemeConstants.darkBackgroundColor,
    error: ThemeConstants.errorColor,
  ),
  scaffoldBackgroundColor: ThemeConstants.darkBackgroundColor,
  fontFamily: 'Inter',
  appBarTheme: AppBarTheme(
    backgroundColor: ThemeConstants.darkPrimaryColor,
    elevation: 0,
    iconTheme: IconThemeData(color: Colors.white),
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      fontFamily: 'Inter',
    ),
  ),
  textTheme: TextTheme(
    displayLarge: ThemeConstants.headingStyle.copyWith(color: ThemeConstants.darkTextColor),
    displayMedium: ThemeConstants.subheadingStyle.copyWith(color: ThemeConstants.darkTextColor),
    bodyLarge: ThemeConstants.bodyStyle.copyWith(color: ThemeConstants.darkTextColor),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ThemeConstants.darkPrimaryColor,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ThemeConstants.radiusS),
      ),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Color(0xFF1E1E1E),
    selectedItemColor: ThemeConstants.darkAccentColor,
    unselectedItemColor: ThemeConstants.darkSecondaryTextColor,
  ),
);

// Theme provider
final themeProvider = StateProvider<bool>((ref) => false);