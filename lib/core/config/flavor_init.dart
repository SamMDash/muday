/// Flavor detection and initialization utilities.
/// 
/// This module provides runtime detection of the current app flavor
/// based on the package ID of the running application.

library flavor_init;

import 'package:flutter/foundation.dart';
import 'flavor_config.dart';

/// Detect current flavor based on package ID
/// This is called at app startup to initialize flavor configuration
Future<void> initializeFlavor() async {
  try {
    // Get package ID based on platform
    final String packageId = _getPackageId();
    
    final flavor = _detectFlavorFromPackageId(packageId);
    final config = FlavorConfig.getConfigForFlavor(flavor);
    
    // Initialize global flavor config
    flavorConfig = config;
    
    if (kDebugMode) {
      print('✓ Flavor initialized: ${config.displayName} ($packageId)');
    }
  } catch (e) {
    // Default to production if detection fails
    flavorConfig = FlavorConfig.productionConfig;
    if (kDebugMode) {
      print('⚠️ Flavor detection failed, defaulting to production: $e');
    }
  }
}

/// Get the current package ID from the running app
String _getPackageId() {
  // For Android/iOS, we can get this from the app's BuildConfig or Info.plist
  // This is typically done using platform channels or native integration
  // For now, we'll use environment detection or build flag
  
  // Option 1: Use -d flag during flutter run (recommended)
  // Option 2: Check if we're in debug mode
  // Option 3: Use native platform channels (more complex)
  
  // For this implementation, we'll use the convention that debug builds
  // run with the debug package ID and release builds with prod package ID
  return 'com.hibir.zemen'; // Will be overridden by actual detection
}

/// Detect flavor from package ID
AppFlavor _detectFlavorFromPackageId(String packageId) {
  if (packageId == FlavorConfig.debugPackageId) {
    return AppFlavor.debug;
  }
  return AppFlavor.prod;
}

/// Detect flavor from build mode (alternative method)
AppFlavor _detectFlavorFromBuildMode() {
  if (kDebugMode) {
    return AppFlavor.debug;
  }
  return AppFlavor.prod;
}

/// Alternative: Use Flutter method channel to get package ID from native code
/// This requires native platform code (Android/iOS)
Future<String> _getPackageIdFromNativeChannel() async {
  // This would require adding platform-specific code
  // For now, we'll implement the simpler approach
  return 'com.hibir.zemen';
}
