import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Theme colors
final Color primaryColor = Color(0xFF3F51B5);
final Color accentColor = Color(0xFF00BCD4);
final Color backgroundColor = Color(0xFFF5F5F5);
final Color errorColor = Color(0xFFE53935);
final Color textColor = Color(0xFF212121);
final Color secondaryTextColor = Color(0xFF757575);
final Color dividerColor = Color(0xFFBDBDBD);

// Dark theme colors
final Color darkPrimaryColor = Color(0xFF303F9F);
final Color darkAccentColor = Color(0xFF0097A7);
final Color darkBackgroundColor = Color(0xFF121212);
final Color darkTextColor = Color(0xFFFFFFFF);
final Color darkSecondaryTextColor = Color(0xFFB0B0B0);

// Text styles
final TextStyle headingStyle = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.bold,
  fontFamily: 'Inter',
  color: textColor,
);

final TextStyle subheadingStyle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w600,
  fontFamily: 'Inter',
  color: textColor,
);

final TextStyle bodyStyle = TextStyle(
  fontSize: 16,
  fontFamily: 'Inter',
  color: textColor,
);

// Theme data
final ThemeData lightTheme = ThemeData(
  primaryColor: primaryColor,
  colorScheme: ColorScheme.light(
    primary: primaryColor,
    secondary: accentColor,
    background: backgroundColor,
    error: errorColor,
  ),
  scaffoldBackgroundColor: backgroundColor,
  fontFamily: 'Inter',
  appBarTheme: AppBarTheme(
    backgroundColor: primaryColor,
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
    displayLarge: headingStyle,
    displayMedium: subheadingStyle,
    bodyLarge: bodyStyle,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.white,
    selectedItemColor: primaryColor,
    unselectedItemColor: secondaryTextColor,
  ),
);

final ThemeData darkTheme = ThemeData(
  primaryColor: darkPrimaryColor,
  colorScheme: ColorScheme.dark(
    primary: darkPrimaryColor,
    secondary: darkAccentColor,
    background: darkBackgroundColor,
    error: errorColor,
  ),
  scaffoldBackgroundColor: darkBackgroundColor,
  fontFamily: 'Inter',
  appBarTheme: AppBarTheme(
    backgroundColor: darkPrimaryColor,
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
    displayLarge: headingStyle.copyWith(color: darkTextColor),
    displayMedium: subheadingStyle.copyWith(color: darkTextColor),
    bodyLarge: bodyStyle.copyWith(color: darkTextColor),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: darkPrimaryColor,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Color(0xFF1E1E1E),
    selectedItemColor: darkAccentColor,
    unselectedItemColor: darkSecondaryTextColor,
  ),
);

// Theme provider
final themeProvider = StateProvider<bool>((ref) => false);