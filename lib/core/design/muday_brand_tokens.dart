import 'package:flutter/material.dart';

/// Shared Muday heritage palette.
///
/// Values are mirrored in apps/web/app/globals.css. Keep both definitions
/// synchronized when the brand palette changes.
abstract final class MudayBrandTokens {
  // Warm editorial light surfaces.
  static const Color ivory = Color(0xFFF7F3EB);
  static const Color porcelain = Color(0xFFFFFCF7);
  static const Color sand = Color(0xFFEEE6D9);
  static const Color stone = Color(0xFFDED2C0);
  static const Color ink = Color(0xFF2B211A);
  static const Color mutedInk = Color(0xFF716457);

  // Brand metals and heritage threads.
  static const Color antiqueGold = Color(0xFFA9783F);
  static const Color champagne = Color(0xFFE5CE9B);
  static const Color bronze = Color(0xFF8D603B);
  static const Color copper = Color(0xFFAD6D50);
  static const Color mutedTeal = Color(0xFF648477);
  static const Color wovenBlue = Color(0xFF718A9B);

  // Warm dark surfaces; avoid absolute black for brand surfaces.
  static const Color espresso = Color(0xFF211C18);
  static const Color darkSurface = Color(0xFF2D2620);
  static const Color darkElevated = Color(0xFF393129);
  static const Color darkRaised = Color(0xFF493D32);
  static const Color darkText = Color(0xFFF5EEE3);
  static const Color darkMuted = Color(0xFFC2B6A7);

  // Pattern-specific palettes. These preserve the same artwork geometry
  // while adapting thread contrast to the active theme.
  static const Color patternLightGround = Color(0xFF34271F);
  static const Color patternDarkGround = Color(0xFF211A15);
}
