import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../../shared/services/logger_service.dart';
import 'security_service.dart';
import 'secure_storage_service.dart';

/// Enhanced authentication security service
/// Implements session management, account lockout, and MFA support
class AuthSecurityService {
  // ===========================================================================
  // SESSION MANAGEMENT
  // ===========================================================================

  static Timer? _sessionTimer;
  static DateTime? _lastActivity;
  static const Duration _sessionTimeout = Duration(minutes: 30);
  static const Duration _maxSessionDuration = Duration(hours: 24);

  static DateTime? _sessionStartTime;
  static String? _currentSessionId;

  /// Initialize secure session
  static Future<String> initializeSession(String userId) async {
    _sessionStartTime = DateTime.now();
    _lastActivity = DateTime.now();
    _currentSessionId = SecurityService.generateSecureToken(length: 64);

    // Store session info securely
    await SecureStorageService.storeUserCredentials(
      userId: userId,
      additionalData: {
        'session_id': _currentSessionId,
        'session_start': _sessionStartTime!.toIso8601String(),
        'last_activity': _lastActivity!.toIso8601String(),
      },
    );

    _startSessionTimer();
    LoggerService.logInfo(
      'Secure session initialized for user: ${SecurityService.maskSensitiveData(userId)}',
    );

    return _currentSessionId!;
  }

  /// Update session activity
  static void updateActivity() {
    _lastActivity = DateTime.now();
    _resetSessionTimer();
  }

  /// Check if session is valid
  static bool isSessionValid() {
    if (_lastActivity == null || _sessionStartTime == null) {
      return false;
    }

    final now = DateTime.now();
    final timeSinceActivity = now.difference(_lastActivity!);
    final totalSessionTime = now.difference(_sessionStartTime!);

    // Check session timeout and max duration
    if (timeSinceActivity > _sessionTimeout ||
        totalSessionTime > _maxSessionDuration) {
      SecurityService.logSecurityEvent(
        'SESSION_EXPIRED',
        'Session timeout: ${timeSinceActivity.inMinutes} min, Total: ${totalSessionTime.inHours} hours',
      );
      return false;
    }

    return true;
  }

  /// End session securely
  static Future<void> endSession() async {
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _lastActivity = null;
    _sessionStartTime = null;
    _currentSessionId = null;

    await SecureStorageService.clearSecureData();
    LoggerService.logInfo('Session ended securely');
  }

  static void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (!isSessionValid()) {
        endSession();
        // TODO: Navigate to login screen or show session expired dialog
      }
    });
  }

  static void _resetSessionTimer() {
    _startSessionTimer();
  }

  // ===========================================================================
  // BIOMETRIC AUTHENTICATION (Placeholder - requires local_auth dependency)
  // ===========================================================================

  /// Check if biometric authentication is available (placeholder)
  static Future<bool> isBiometricAvailable() async {
    try {
      // Placeholder implementation - requires local_auth package
      LoggerService.logInfo(
        'Biometric authentication requires local_auth package',
      );
      return false;
    } catch (e) {
      LoggerService.logError('Failed to check biometric availability: $e');
      return false;
    }
  }

  /// Get available biometric types (placeholder)
  static Future<List<String>> getAvailableBiometrics() async {
    try {
      // Placeholder implementation - requires local_auth package
      return [];
    } catch (e) {
      LoggerService.logError('Failed to get available biometrics: $e');
      return [];
    }
  }

  /// Authenticate with biometrics (placeholder)
  static Future<bool> authenticateWithBiometrics({
    String reason = 'Please authenticate to continue',
  }) async {
    try {
      // Placeholder implementation - requires local_auth package
      LoggerService.logInfo(
        'Biometric authentication requires local_auth package',
      );
      return false;
    } catch (e) {
      LoggerService.logError('Biometric authentication error: $e');
      SecurityService.logSecurityEvent('BIOMETRIC_AUTH_ERROR', e.toString());
      return false;
    }
  }

  /// Enable biometric authentication for user
  static Future<bool> enableBiometricAuth() async {
    try {
      if (!await isBiometricAvailable()) {
        return false;
      }

      final availableBiometrics = await getAvailableBiometrics();
      final biometricType =
          availableBiometrics.isNotEmpty
              ? availableBiometrics.first.toString()
              : 'unknown';

      final success = await SecureStorageService.storeBiometricSettings(
        enabled: true,
        biometricType: biometricType,
      );

      if (success) {
        SecurityService.logSecurityEvent(
          'BIOMETRIC_ENABLED',
          'User enabled biometric authentication',
        );
      }

      return success;
    } catch (e) {
      LoggerService.logError('Failed to enable biometric auth: $e');
      return false;
    }
  }

  /// Disable biometric authentication
  static Future<bool> disableBiometricAuth() async {
    try {
      final success = await SecureStorageService.storeBiometricSettings(
        enabled: false,
      );

      if (success) {
        SecurityService.logSecurityEvent(
          'BIOMETRIC_DISABLED',
          'User disabled biometric authentication',
        );
      }

      return success;
    } catch (e) {
      LoggerService.logError('Failed to disable biometric auth: $e');
      return false;
    }
  }

  /// Check if biometric auth is enabled for user
  static Future<bool> isBiometricEnabled() async {
    try {
      final settings = await SecureStorageService.getBiometricSettings();
      return settings?['enabled'] == true;
    } catch (e) {
      LoggerService.logError('Failed to check biometric enabled status: $e');
      return false;
    }
  }

  // ===========================================================================
  // MULTI-FACTOR AUTHENTICATION (MFA)
  // ===========================================================================

  /// Generate TOTP secret for MFA
  static String generateMFASecret() {
    final random = Random.secure();
    final bytes = List<int>.generate(20, (i) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Generate backup codes for MFA
  static List<String> generateBackupCodes({int count = 10}) {
    final random = Random.secure();
    final codes = <String>[];

    for (int i = 0; i < count; i++) {
      final code = List.generate(8, (_) => random.nextInt(10)).join();
      codes.add('${code.substring(0, 4)}-${code.substring(4)}');
    }

    return codes;
  }

  /// Verify TOTP code (simplified implementation)
  static bool verifyTOTPCode(String secret, String code) {
    // This is a simplified implementation
    // In production, use a proper TOTP library like otp
    try {
      // Basic validation
      if (code.length != 6) return false;
      if (!RegExp(r'^\d{6}$').hasMatch(code)) return false;

      // For demo purposes, always return true in debug mode
      if (kDebugMode) {
        LoggerService.logInfo('TOTP verification (debug mode)');
        return true;
      }

      // TODO: Implement actual TOTP verification
      // This would typically use the current time and the secret to generate
      // the expected code and compare it with the provided code

      return false;
    } catch (e) {
      LoggerService.logError('TOTP verification error: $e');
      return false;
    }
  }

  /// Enable MFA for user
  static Future<Map<String, dynamic>?> enableMFA(String userId) async {
    try {
      final secret = generateMFASecret();
      final backupCodes = generateBackupCodes();

      final mfaData = {
        'secret': secret,
        'backup_codes': backupCodes,
        'enabled': true,
        'enabled_at': DateTime.now().toIso8601String(),
      };

      await SecureStorageService.storeUserCredentials(
        userId: userId,
        additionalData: {'mfa_data': jsonEncode(mfaData)},
      );

      SecurityService.logSecurityEvent('MFA_ENABLED', 'User enabled MFA');

      return {
        'secret': secret,
        'backup_codes': backupCodes,
        'qr_code_url': _generateQRCodeUrl(userId, secret),
      };
    } catch (e) {
      LoggerService.logError('Failed to enable MFA: $e');
      return null;
    }
  }

  /// Disable MFA for user
  static Future<bool> disableMFA(String userId) async {
    try {
      await SecureStorageService.storeUserCredentials(
        userId: userId,
        additionalData: {'mfa_data': null},
      );

      SecurityService.logSecurityEvent('MFA_DISABLED', 'User disabled MFA');
      return true;
    } catch (e) {
      LoggerService.logError('Failed to disable MFA: $e');
      return false;
    }
  }

  /// Check if MFA is enabled for user
  static Future<bool> isMFAEnabled(String userId) async {
    try {
      final credentials = await SecureStorageService.getUserCredentials();
      if (credentials == null) return false;

      final mfaDataString = credentials['mfa_data'] as String?;
      if (mfaDataString == null) return false;

      final mfaData = jsonDecode(mfaDataString) as Map<String, dynamic>;
      return mfaData['enabled'] == true;
    } catch (e) {
      LoggerService.logError('Failed to check MFA status: $e');
      return false;
    }
  }

  static String _generateQRCodeUrl(String userId, String secret) {
    final issuer = 'Zemen E-commerce';
    final label = Uri.encodeComponent('$issuer:$userId');
    final issuerParam = Uri.encodeComponent(issuer);

    return 'otpauth://totp/$label?secret=$secret&issuer=$issuerParam';
  }

  // ===========================================================================
  // ACCOUNT SECURITY MONITORING
  // ===========================================================================

  static final Map<String, List<DateTime>> _failedAttempts = {};
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 15);

  /// Record failed login attempt
  static void recordFailedAttempt(String identifier) {
    final now = DateTime.now();
    final attempts = _failedAttempts[identifier] ?? [];

    // Clean old attempts (older than lockout duration)
    attempts.removeWhere(
      (attempt) => now.difference(attempt) > _lockoutDuration,
    );

    attempts.add(now);
    _failedAttempts[identifier] = attempts;

    SecurityService.logSecurityEvent(
      'LOGIN_FAILED',
      'Failed attempt for: ${SecurityService.maskSensitiveData(identifier)}',
    );

    if (attempts.length >= _maxFailedAttempts) {
      SecurityService.logSecurityEvent(
        'ACCOUNT_LOCKED',
        'Account locked due to too many failed attempts: ${SecurityService.maskSensitiveData(identifier)}',
      );
    }
  }

  /// Check if account is locked
  static bool isAccountLocked(String identifier) {
    final attempts = _failedAttempts[identifier] ?? [];
    final now = DateTime.now();

    // Clean old attempts
    attempts.removeWhere(
      (attempt) => now.difference(attempt) > _lockoutDuration,
    );

    return attempts.length >= _maxFailedAttempts;
  }

  /// Clear failed attempts (successful login)
  static void clearFailedAttempts(String identifier) {
    _failedAttempts.remove(identifier);
  }

  /// Get account lockout info
  static Map<String, dynamic> getAccountLockoutInfo(String identifier) {
    final attempts = _failedAttempts[identifier] ?? [];
    final now = DateTime.now();

    // Clean old attempts
    attempts.removeWhere(
      (attempt) => now.difference(attempt) > _lockoutDuration,
    );

    if (attempts.isEmpty) {
      return {'locked': false, 'attempts': 0};
    }

    final isLocked = attempts.length >= _maxFailedAttempts;
    final timeUntilUnlock =
        isLocked && attempts.isNotEmpty
            ? _lockoutDuration - now.difference(attempts.last)
            : Duration.zero;

    return {
      'locked': isLocked,
      'attempts': attempts.length,
      'max_attempts': _maxFailedAttempts,
      'time_until_unlock': timeUntilUnlock.inMinutes,
    };
  }

  // ===========================================================================
  // SECURITY UTILITIES
  // ===========================================================================

  /// Generate secure password reset token
  static String generatePasswordResetToken() {
    return SecurityService.generateSecureToken(length: 64);
  }

  /// Validate password reset token
  static bool validatePasswordResetToken(String token) {
    // Basic validation
    if (token.length < 32) return false;

    // Check if token contains only allowed characters
    final validChars = RegExp(r'^[A-Za-z0-9]+$');
    return validChars.hasMatch(token);
  }

  /// Get security summary for user
  static Future<Map<String, dynamic>> getSecuritySummary(String userId) async {
    try {
      final biometricAvailable = await isBiometricAvailable();
      final biometricEnabled = await isBiometricEnabled();
      final mfaEnabled = await isMFAEnabled(userId);
      final sessionValid = isSessionValid();
      final accountLockout = getAccountLockoutInfo(userId);

      return {
        'biometric_available': biometricAvailable,
        'biometric_enabled': biometricEnabled,
        'mfa_enabled': mfaEnabled,
        'session_valid': sessionValid,
        'account_lockout': accountLockout,
        'session_id':
            _currentSessionId != null
                ? SecurityService.maskSensitiveData(_currentSessionId!)
                : null,
        'last_activity': _lastActivity?.toIso8601String(),
        'session_start': _sessionStartTime?.toIso8601String(),
      };
    } catch (e) {
      LoggerService.logError('Failed to get security summary: $e');
      return {};
    }
  }
}
