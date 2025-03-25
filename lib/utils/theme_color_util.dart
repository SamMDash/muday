import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class ThemeColorUtil {
  static Color getThemeColor(BuildContext context, {
    Color? light,
    Color? dark,
    required String colorName,
  }) {
    final isDarkMode = MediaQuery.of(context).platformBrightness == Brightness.dark;
    if (isDarkMode && dark != null) {
      return dark;
    } else if (!isDarkMode && light != null) {
      return light;
    } else {
      return isDarkMode
          ? AppColors.dark[colorName] ?? Colors.black
          : AppColors.light[colorName] ?? Colors.white;
    }
  }
}