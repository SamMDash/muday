// Add this to your main.dart file in the main() function
// after Firebase initialization

import 'package:zemen/core/config/logger_config.dart';

import 'package:logger/logger.dart';

final Logger _configLogger = Logger();

// Quick logger configuration to reduce noise
void configureLogging() {
  // Disable all verbose modules that are causing noise
  LoggerConfig.moduleSettings.updateAll((key, value) => false);

  _configLogger.i('✅ Verbose logging disabled for all modules');
  _configLogger.i('ℹ️  Only errors and warnings will be shown');
  _configLogger.d(
    '🔧 To re-enable logging, modify LoggerConfig.moduleSettings',
  );
}
