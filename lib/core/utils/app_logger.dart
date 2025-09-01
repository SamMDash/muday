import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/config/logger_config.dart';

/// Centralized logger configuration for the entire app
class AppLogger {
  static Logger? _instance;

  /// Get the singleton logger instance with custom configuration
  static Logger get instance {
    _instance ??= Logger(
      level: _getLogLevel(),
      printer: _getLogPrinter(),
      filter: _getLogFilter(),
    );
    return _instance!;
  }

  /// Determine log level based on build mode and config
  static Level _getLogLevel() {
    if (LoggerConfig.productionMode) {
      return Level.error; // Only show errors in production mode
    }

    if (kReleaseMode) {
      return Level.error;
    } else if (kProfileMode) {
      return Level.warning;
    } else {
      // In debug mode, respect the config setting
      return LoggerConfig.enableVerboseLogging ? Level.debug : Level.error;
    }
  }

  /// Configure the log printer with minimal output
  static LogPrinter _getLogPrinter() {
    if (LoggerConfig.productionMode || kReleaseMode) {
      // Use simple printer with minimal formatting
      return SimplePrinter(colors: false);
    } else {
      // Use pretty printer but with very limited formatting
      return PrettyPrinter(
        methodCount: 0, // No stack traces
        errorMethodCount: 2, // Minimal stack traces for errors
        lineLength: 50, // Shorter lines
        colors: false, // No colors to reduce clutter
        printEmojis: false, // No emojis
        dateTimeFormat: DateTimeFormat.none, // No timestamps
        excludeBox: {
          // No boxes for any level
          Level.debug: true,
          Level.info: true,
          Level.warning: true,
        },
      );
    }
  }

  /// Configure the log filter to be very restrictive
  static LogFilter _getLogFilter() {
    return CustomLogFilter(
      enableVerboseLogging: LoggerConfig.enableVerboseLogging,
      productionMode: LoggerConfig.productionMode,
    );
  }

  /// Configure logger for specific modules with config-based filtering
  static Logger getModuleLogger(String module, {Level? level}) {
    return ModuleLogger(
      module: module,
      level: level ?? _getLogLevel(),
      enabled: LoggerConfig.isEnabledForModule(module),
    );
  }

  /// Quick access methods for common logging
  static void debug(String message) {
    if (!LoggerConfig.productionMode) instance.d(message);
  }

  static void info(String message) {
    if (!LoggerConfig.productionMode) instance.i(message);
  }

  static void warning(String message) => instance.w(message);

  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    instance.e(message, error: error, stackTrace: stackTrace);
  }
}

/// Custom log filter that respects configuration settings
class CustomLogFilter extends LogFilter {
  final bool enableVerboseLogging;
  final bool productionMode;

  CustomLogFilter({
    required this.enableVerboseLogging,
    required this.productionMode,
  });

  @override
  bool shouldLog(LogEvent event) {
    // In production mode, only log errors
    if (productionMode && event.level != Level.error) {
      return false;
    }

    // In debug mode, respect verbose logging setting
    if (!enableVerboseLogging && event.level.value < Level.warning.value) {
      return false;
    }

    return true;
  }
}

/// Module-specific logger that can be completely disabled
class ModuleLogger extends Logger {
  final String module;
  final bool enabled;

  ModuleLogger({
    required this.module,
    required Level level,
    required this.enabled,
  }) : super(
         level: level,
         printer: SimplePrinter(colors: false),
         filter: ProductionFilter(),
       );

  @override
  void log(
    Level level,
    dynamic message, {
    Object? error,
    StackTrace? stackTrace,
    DateTime? time,
  }) {
    // Don't log anything if module is disabled
    if (!enabled) return;

    // Don't log debug/info in production mode
    if (LoggerConfig.productionMode && level.value < Level.warning.value) {
      return;
    }

    super.log(
      level,
      '[$module] $message',
      error: error,
      stackTrace: stackTrace,
      time: time,
    );
  }
}
