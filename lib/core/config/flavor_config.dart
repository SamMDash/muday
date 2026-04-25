/// Flavor configuration for the app.
/// 
/// This file provides flavor detection and configuration based on the build variant.
/// The flavor is determined by the Android build variant (prod/debug) at compile time.

library flavor_config;

enum AppFlavor { prod, debug }

class FlavorConfig {
  static const String prodPackageId = 'com.hibir.zemen';
  static const String debugPackageId = 'com.hibir.zemen.debug';

  final AppFlavor flavor;
  final String packageId;
  final bool isProduction;
  final bool enableAnalytics;
  final bool enableCrashlytics;
  final String environment;

  const FlavorConfig({
    required this.flavor,
    required this.packageId,
    required this.isProduction,
    required this.enableAnalytics,
    required this.enableCrashlytics,
    required this.environment,
  });

  /// Production flavor configuration
  static const FlavorConfig productionConfig = FlavorConfig(
    flavor: AppFlavor.prod,
    packageId: prodPackageId,
    isProduction: true,
    enableAnalytics: true,
    enableCrashlytics: true,
    environment: 'production',
  );

  /// Debug flavor configuration
  static const FlavorConfig debugConfig = FlavorConfig(
    flavor: AppFlavor.debug,
    packageId: debugPackageId,
    isProduction: false,
    enableAnalytics: false,
    enableCrashlytics: false,
    environment: 'development',
  );

  /// Get current flavor based on package ID (runtime detection)
  /// This will be resolved at app startup based on the actual package ID
  static AppFlavor get currentFlavor {
    // Import 'dart:io' to get package info at runtime
    // For now, this will be called explicitly during app initialization
    return AppFlavor.prod; // Default to prod
  }

  /// Determine flavor config based on flavor type
  static FlavorConfig getConfigForFlavor(AppFlavor flavor) {
    switch (flavor) {
      case AppFlavor.prod:
        return productionConfig;
      case AppFlavor.debug:
        return debugConfig;
    }
  }

  /// Get environment display name
  String get displayName {
    switch (flavor) {
      case AppFlavor.prod:
        return 'Production';
      case AppFlavor.debug:
        return 'Debug/Development';
    }
  }
}

/// Global flavor instance
/// Set during app initialization
late FlavorConfig flavorConfig;
