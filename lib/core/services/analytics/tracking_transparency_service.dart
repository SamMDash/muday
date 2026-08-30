import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Service for handling Apple App Tracking Transparency (ATT) requests
/// and managing tracking consent compliance across platforms.
class TrackingTransparencyService {
  static const String _attRequestedKey = 'att_permission_requested';

  /// Request ATT tracking authorization on iOS.
  /// On other platforms, tracking consent is handled via user privacy settings.
  static Future<TrackingStatus> requestTrackingPermission() async {
    if (kIsWeb || !Platform.isIOS) {
      return TrackingStatus.authorized;
    }

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      AppLogger.info('Current ATT tracking authorization status: $status');

      if (status == TrackingStatus.notDetermined) {
        // Wait a slight delay for the UI frame to settle before prompting
        await Future.delayed(const Duration(milliseconds: 500));
        final newStatus = await AppTrackingTransparency.requestTrackingAuthorization();
        AppLogger.info('New ATT tracking authorization status: $newStatus');

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_attRequestedKey, true);
        await prefs.setBool(
          'analytics_enabled',
          newStatus == TrackingStatus.authorized,
        );

        return newStatus;
      }

      return status;
    } catch (e) {
      AppLogger.warning('Failed to request App Tracking Transparency: $e');
      return TrackingStatus.notSupported;
    }
  }

  /// Check if tracking is currently authorized
  static Future<bool> isTrackingAuthorized() async {
    if (kIsWeb || !Platform.isIOS) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('analytics_enabled') ?? true;
    }

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      return status == TrackingStatus.authorized;
    } catch (_) {
      return false;
    }
  }

  /// Get advertising / tracking identifier if authorized
  static Future<String?> getAdvertisingIdentifier() async {
    if (kIsWeb || !Platform.isIOS) return null;

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.authorized) {
        return await AppTrackingTransparency.getAdvertisingIdentifier();
      }
    } catch (e) {
      AppLogger.warning('Could not retrieve advertising identifier: $e');
    }
    return null;
  }
}

