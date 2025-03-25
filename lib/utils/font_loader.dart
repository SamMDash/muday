import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FontLoader {
  static Future<void> loadFonts() async {
    // Preload any custom fonts if necessary
    await GoogleFonts.getFont('Space Mono');
  }
}