/// LoggerService provides centralized logging for errors and events.
/// Use this instead of print statements for production code.
library;

import 'package:zemen/core/utils/app_logger.dart';

class LoggerService {
  static void logError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    AppLogger.error(message, error, stackTrace);
  }

  static void logInfo(String message) {
    AppLogger.info(message);
  }

  static void logEvent(String message) {
    AppLogger.debug(message);
  }
}
