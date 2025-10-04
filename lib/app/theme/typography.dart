import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import '../../core/design/app_design_system.dart';

/// Centralized text styles using Roboto font and fallbacks (Fashion Nova inspired)
final TextTheme appTypography = kIsWeb
  // Avoid GoogleFonts on web to prevent AssetManifest load issues
  ? const TextTheme(
    displayLarge: AppDesignSystem.displayLarge,
    displayMedium: AppDesignSystem.displayMedium,
    displaySmall: AppDesignSystem.displaySmall,
    headlineLarge: AppDesignSystem.headlineLarge,
    headlineMedium: AppDesignSystem.headlineMedium,
    headlineSmall: AppDesignSystem.headlineSmall,
    titleLarge: AppDesignSystem.titleLarge,
    titleMedium: AppDesignSystem.titleMedium,
    titleSmall: AppDesignSystem.titleSmall,
    bodyLarge: AppDesignSystem.bodyLarge,
    bodyMedium: AppDesignSystem.bodyMedium,
    bodySmall: AppDesignSystem.bodySmall,
    labelLarge: AppDesignSystem.labelLarge,
    labelMedium: AppDesignSystem.labelMedium,
    labelSmall: AppDesignSystem.labelSmall,
    )
  : TextTheme(
    displayLarge:
      GoogleFonts.roboto(textStyle: AppDesignSystem.displayLarge),
    displayMedium:
      GoogleFonts.roboto(textStyle: AppDesignSystem.displayMedium),
    displaySmall:
      GoogleFonts.roboto(textStyle: AppDesignSystem.displaySmall),
    headlineLarge:
      GoogleFonts.roboto(textStyle: AppDesignSystem.headlineLarge),
    headlineMedium:
      GoogleFonts.roboto(textStyle: AppDesignSystem.headlineMedium),
    headlineSmall:
      GoogleFonts.roboto(textStyle: AppDesignSystem.headlineSmall),
    titleLarge:
      GoogleFonts.roboto(textStyle: AppDesignSystem.titleLarge),
    titleMedium:
      GoogleFonts.roboto(textStyle: AppDesignSystem.titleMedium),
    titleSmall:
      GoogleFonts.roboto(textStyle: AppDesignSystem.titleSmall),
    bodyLarge:
      GoogleFonts.roboto(textStyle: AppDesignSystem.bodyLarge),
    bodyMedium:
      GoogleFonts.roboto(textStyle: AppDesignSystem.bodyMedium),
    bodySmall:
      GoogleFonts.roboto(textStyle: AppDesignSystem.bodySmall),
    labelLarge:
      GoogleFonts.roboto(textStyle: AppDesignSystem.labelLarge),
    labelMedium:
      GoogleFonts.roboto(textStyle: AppDesignSystem.labelMedium),
    labelSmall:
      GoogleFonts.roboto(textStyle: AppDesignSystem.labelSmall),
    );
