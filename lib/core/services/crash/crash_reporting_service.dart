import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Production Crash Reporting and Error Monitoring Service.
/// Catches unhandled framework errors, async exceptions, and records
/// diagnostic crash reports with device metadata.
class CrashReportingService {
  static const String _crashReportsKey = 'offline_crash_reports_queue';
  static bool _initialized = false;
  static bool _crashReportingEnabled = true;

  static String _appVersion = 'unknown';
  static String _buildNumber = '0';
  static final List<String> _breadcrumbs = [];
  static bool Function(Object, StackTrace)? _previousPlatformErrorHandler;

  /// Initialize global crash reporting handlers
  static Future<void> initialize({
    String? sentryDsn,
    bool enableReporting = true,
  }) async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _crashReportingEnabled =
          prefs.getBool('crash_reporting_enabled') ?? enableReporting;

      if (!kIsWeb) {
        final packageInfo = await PackageInfo.fromPlatform();
        _appVersion = packageInfo.version;
        _buildNumber = packageInfo.buildNumber;
      } else {
        _appVersion = 'web';
        _buildNumber = 'web';
      }
    } catch (e) {
      AppLogger.warning('Could not load package info for crash reporting: $e');
    }

    // 1. Hook Flutter UI & Framework errors
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      recordFlutterError(details);
      if (originalOnError != null) {
        originalOnError(details);
      } else {
        // Preserve Flutter's diagnostic output, including the widget that
        // failed to build, when no handler was registered before ours.
        FlutterError.presentError(details);
      }
    };

    // 2. Hook PlatformDispatcher for uncaught async root errors
    _previousPlatformErrorHandler = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      recordError(
        error,
        stackTrace: stack,
        reason: 'Uncaught PlatformDispatcher Error',
        fatal: true,
      );
      return _previousPlatformErrorHandler?.call(error, stack) ?? false;
    };

    _initialized = true;
    AppLogger.info('CrashReportingService initialized successfully');

    // Flush any pending offline crash reports
    unawaited(_flushOfflineCrashReports());
  }

  static Future<void> setEnabled(bool enabled) async {
    _crashReportingEnabled = enabled;
    if (!enabled) _breadcrumbs.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('crash_reporting_enabled', enabled);
      if (!enabled) await prefs.remove(_crashReportsKey);
    } catch (error) {
      AppLogger.warning('Could not persist crash reporting preference: $error');
    }
  }

  /// Add a breadcrumb for diagnosing crash contexts
  static void addBreadcrumb(String message, {String? category}) {
    if (!_crashReportingEnabled) return;
    final timestamp = DateTime.now().toIso8601String();
    final breadcrumb = '[$timestamp] ${category != null ? "[$category] " : ""}$message';
    _breadcrumbs.add(breadcrumb);
    if (_breadcrumbs.length > 50) {
      _breadcrumbs.removeAt(0);
    }
  }

  /// Record a FlutterErrorDetails object (from Flutter framework)
  static void recordFlutterError(FlutterErrorDetails details) {
    if (!_crashReportingEnabled) return;

    recordError(
      details.exception,
      stackTrace: details.stack,
      reason: details.context?.toDescription() ?? 'Flutter Framework Error',
      fatal: false,
    );
  }

  /// Record any non-fatal or fatal error with stacktrace
  static void recordError(
    dynamic error, {
    StackTrace? stackTrace,
    String? reason,
    bool fatal = false,
  }) {
    if (!_crashReportingEnabled) return;

    final report = {
      'timestamp': DateTime.now().toIso8601String(),
      'error': error.toString(),
      'reason': reason ?? 'Unknown error',
      'fatal': fatal,
      'stack_trace': stackTrace?.toString() ?? StackTrace.current.toString(),
      'app_version': '$_appVersion ($_buildNumber)',
      'platform': kIsWeb ? 'web' : Platform.operatingSystem,
      'breadcrumbs': List<String>.from(_breadcrumbs),
    };

    AppLogger.error('Recorded Crash/Error [Fatal: $fatal]: $reason - $error', error, stackTrace);

    unawaited(_sendOrQueueCrashReport(report));
  }

  // Debug builds keep reports local so an unfinished development database cannot
  // add noisy failed network requests to the browser console.
  static bool _remoteCrashTableAvailable = !kDebugMode;

  /// Send report to remote backend or save to offline queue
  static Future<void> _sendOrQueueCrashReport(Map<String, dynamic> report) async {
    if (!_crashReportingEnabled) return;
    if (_remoteCrashTableAvailable) {
      try {
        final supabase = Supabase.instance.client;
        await supabase.from('app_crash_logs').insert(report).timeout(const Duration(seconds: 5));
        return;
      } catch (e) {
        final errStr = e.toString();
        if (errStr.contains('404') || errStr.contains('42P01') || errStr.contains('PGRST204')) {
          _remoteCrashTableAvailable = false;
          AppLogger.debug('CrashReportingService: app_crash_logs table unavailable, logging locally only');
        }
      }
    }

    // If offline or table not configured yet, persist locally only with consent.
    if (!_crashReportingEnabled) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_crashReportsKey) ?? [];
      queue.add(jsonEncode(report));
      if (queue.length > 50) queue.removeAt(0);
      await prefs.setStringList(_crashReportsKey, queue);
    } catch (_) {}
  }

  /// Flush saved offline reports when connectivity is restored
  static Future<void> _flushOfflineCrashReports() async {
    if (!_remoteCrashTableAvailable || !_crashReportingEnabled) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_crashReportsKey);
      if (queue == null || queue.isEmpty) return;

      final supabase = Supabase.instance.client;
      final remaining = <String>[];

      for (final reportStr in queue) {
        if (!_crashReportingEnabled) {
          remaining.clear();
          break;
        }
        try {
          final reportMap = jsonDecode(reportStr);
          await supabase.from('app_crash_logs').insert(reportMap).timeout(const Duration(seconds: 3));
        } catch (e) {
          final errStr = e.toString();
          if (errStr.contains('404') || errStr.contains('42P01') || errStr.contains('PGRST204')) {
            _remoteCrashTableAvailable = false;
            return;
          }
          remaining.add(reportStr);
        }
      }

      if (!_crashReportingEnabled) {
        await prefs.remove(_crashReportsKey);
      } else {
        await prefs.setStringList(_crashReportsKey, remaining);
      }
    } catch (_) {}
  }
}
