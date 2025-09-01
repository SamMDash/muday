/// LoggerService provides centralized logging for errors and events.
/// Use this instead of print statements for production code.
library;
import 'package:flutter/foundation.dart';

class LoggerService {
  static void logError(String message, {Object? error, StackTrace? stackTrace}) {
    debugPrint('[ERROR] $message');
    if (error != null) debugPrint('Error: $error');
    if (stackTrace != null) debugPrint('StackTrace: $stackTrace');
  }

  static void logInfo(String message) {
    debugPrint('[INFO] $message');
  }

  static void logEvent(String message) {
    debugPrint('[EVENT] $message');
  }
}
