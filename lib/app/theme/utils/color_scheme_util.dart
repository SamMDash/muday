import 'package:flutter/material.dart';

class ColorSchemeUtil {
  static bool isDarkMode(BuildContext context) {
    return MediaQuery.of(context).platformBrightness == Brightness.dark;
  }
}