import 'app_logger.dart' as app_logger;

/// Legacy AppLogger class for backward compatibility
/// Consider migrating to app_logger.AppLogger for better control
class AppLogger {
  static void info(String message) {
    app_logger.AppLogger.info(message);
  }

  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    app_logger.AppLogger.error(message, error, stackTrace);
  }

  static void warning(String message) {
    app_logger.AppLogger.warning(message);
  }
}
