// Add this to your main.dart file in the main() function
// after Firebase initialization

import 'package:zemen/core/config/logger_config.dart';

// Quick logger configuration to reduce noise
void configureLogging() {
  // Disable all verbose modules that are causing noise
  LoggerConfig.moduleSettings.updateAll((key, value) => false);
  
  print('✅ Verbose logging disabled for all modules');
  print('ℹ️  Only errors and warnings will be shown');
  print('🔧 To re-enable logging, modify LoggerConfig.moduleSettings');
}
