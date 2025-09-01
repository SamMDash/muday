import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/design/app_design_system.dart';

/// Centralized text styles using Inter font and fallbacks
final TextTheme appTypography = TextTheme(
  displayLarge: GoogleFonts.inter(
    textStyle: AppDesignSystem.displayLarge,
  ),
  displayMedium: GoogleFonts.inter(
    textStyle: AppDesignSystem.displayMedium,
  ),
  displaySmall: GoogleFonts.inter(
    textStyle: AppDesignSystem.displaySmall,
  ),
  headlineLarge: GoogleFonts.inter(
    textStyle: AppDesignSystem.headlineLarge,
  ),
  headlineMedium: GoogleFonts.inter(
    textStyle: AppDesignSystem.headlineMedium,
  ),
  headlineSmall: GoogleFonts.inter(
    textStyle: AppDesignSystem.headlineSmall,
  ),
  titleLarge: GoogleFonts.inter(
    textStyle: AppDesignSystem.titleLarge,
  ),
  titleMedium: GoogleFonts.inter(
    textStyle: AppDesignSystem.titleMedium,
  ),
  titleSmall: GoogleFonts.inter(
    textStyle: AppDesignSystem.titleSmall,
  ),
  bodyLarge: GoogleFonts.inter(
    textStyle: AppDesignSystem.bodyLarge,
  ),
  bodyMedium: GoogleFonts.inter(
    textStyle: AppDesignSystem.bodyMedium,
  ),
  bodySmall: GoogleFonts.inter(
    textStyle: AppDesignSystem.bodySmall,
  ),
  labelLarge: GoogleFonts.inter(
    textStyle: AppDesignSystem.labelLarge,
  ),
  labelMedium: GoogleFonts.inter(
    textStyle: AppDesignSystem.labelMedium,
  ),
  labelSmall: GoogleFonts.inter(
    textStyle: AppDesignSystem.labelSmall,
  ),
);
