import 'package:flutter/foundation.dart';

/// Global logger configuration for the entire app
/// Add this to your main.dart to control logging levels
class LoggerConfig {
  /// Set this to false to disable most logging in production
  static bool get enableVerboseLogging => kDebugMode && false; // Set to false to reduce noise
  
  /// Set this to true to only show errors and warnings
  static bool get productionMode => !kDebugMode || true; // Set to true to reduce noise
  
  /// Configure the logging level for different modules
  static Map<String, bool> moduleSettings = {
    'ProductService': false,        // Disable product service logs
    'ProductMgmt': false,          // Disable product management logs
    'ManageProducts': false,       // Disable manage products screen logs
    'AuthService': false,          // Disable auth service logs (except errors)
    'Analytics': false,            // Disable analytics logs
    'Cache': false,               // Disable cache logs
    'API': false,                 // Disable API logs
  };
  
  /// Check if logging is enabled for a specific module
  static bool isEnabledForModule(String module) {
    if (productionMode) return false;
    return moduleSettings[module] ?? enableVerboseLogging;
  }
}
