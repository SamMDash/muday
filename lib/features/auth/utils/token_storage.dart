import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import 'dart:convert';
import 'dart:math' as math;

/// Enhanced utility class to manage authentication tokens with improved security
class TokenStorage {
  // Legacy key, kept for backward compatibility
  static const String tokenKey = "auth_token";

  // Current token keys
  static const String accessTokenKey = "access_token";
  static const String refreshTokenKey = "refresh_token";
  static const String tokenExpiryKey = "token_expiry";

  // Secure storage keys - these are used with flutter_secure_storage
  static const String secureAccessTokenKey = "secure_access_token";
  static const String secureRefreshTokenKey = "secure_refresh_token";

  // For tracking token refresh attempts
  static const String lastRefreshAttemptKey = "last_refresh_attempt";
  static const String refreshAttemptsCountKey = "refresh_attempts_count";

  static final Logger _logger = Logger();
  static final FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  /// Legacy method to get token - for backward compatibility
  static Future<String?> getToken() async {
    try {
      return await getAccessToken();
    } catch (e) {
      _logger.e('Error getting token: $e');
      return null;
    }
  }

  /// Get authorization headers for API requests
  static Future<Map<String, String>> getAuthHeaders() async {
    final accessToken = await getAccessToken();
    if (accessToken == null) {
      return {};
    }
    return {
      'Authorization': 'Bearer $accessToken',
      'Content-Type': 'application/json',
    };
  }

  /// Get access token from storage (secure storage first, then SharedPreferences fallback).
  static Future<String?> getAccessToken() async {
    try {
      // Try secure storage first.
      final secureToken = await _secureStorage.read(key: secureAccessTokenKey);
      if (secureToken != null && secureToken.isNotEmpty) {
        return secureToken;
      }

      // Fallback for web/legacy sessions where secure storage is unavailable.
      final prefs = await SharedPreferences.getInstance();
      final prefsToken =
          prefs.getString(accessTokenKey) ?? prefs.getString(tokenKey);

      if (prefsToken != null && prefsToken.isNotEmpty) {
        // Best-effort migration back into secure storage for future reads.
        try {
          await _secureStorage.write(
            key: secureAccessTokenKey,
            value: prefsToken,
          );
          await prefs.remove(accessTokenKey);
          await prefs.remove(tokenKey);
        } catch (_) {
          // Ignore migration failures; fallback token is still usable.
        }
        return prefsToken;
      }

      return null;
    } catch (e) {
      _logger.e('Error getting access token: $e');
      return null;
    }
  }

  /// Get refresh token from storage (secure storage first, then SharedPreferences fallback).
  static Future<String?> getRefreshToken() async {
    try {
      final secureToken = await _secureStorage.read(key: secureRefreshTokenKey);
      if (secureToken != null && secureToken.isNotEmpty) {
        return secureToken;
      }

      final prefs = await SharedPreferences.getInstance();
      final prefsToken = prefs.getString(refreshTokenKey);

      if (prefsToken != null && prefsToken.isNotEmpty) {
        try {
          await _secureStorage.write(
            key: secureRefreshTokenKey,
            value: prefsToken,
          );
          await prefs.remove(refreshTokenKey);
        } catch (_) {
          // Ignore migration failures; fallback token is still usable.
        }
        return prefsToken;
      }

      return null;
    } catch (e) {
      _logger.e('Error getting refresh token: $e');
      return null;
    }
  }

  /// Get stored token expiry from SharedPreferences
  static Future<DateTime?> getStoredTokenExpiry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiryMillis = prefs.getInt(tokenExpiryKey);

      if (expiryMillis != null) {
        return DateTime.fromMillisecondsSinceEpoch(expiryMillis);
      }

      // If no stored expiry, try to get it from the token itself
      final token = await getAccessToken();
      if (token != null) {
        return getTokenExpiry(token);
      }

      return null;
    } catch (e) {
      _logger.e('Error getting token expiry: $e');
      return null;
    }
  }

  /// Check if the current token is expired
  static Future<bool> isTokenExpired() async {
    try {
      final expiry = await getStoredTokenExpiry();
      if (expiry == null) {
        // If we have a persisted token but cannot decode an expiry, keep the
        // session alive and let the backend reject it later if needed.
        final token = await getAccessToken();
        return token == null || token.isEmpty;
      }

      // Add some buffer (30 seconds) to prevent edge cases
      return DateTime.now().add(const Duration(seconds: 30)).isAfter(expiry);
    } catch (e) {
      _logger.e('Error checking token expiry: $e');
      return true; // On error, assume expired
    }
  }

  /// Check if a token refresh can be attempted (rate limiting)
  static Future<bool> canAttemptTokenRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get the last refresh attempt timestamp
      final lastAttemptMillis = prefs.getInt(lastRefreshAttemptKey);
      final now = DateTime.now();

      if (lastAttemptMillis != null) {
        final lastAttempt = DateTime.fromMillisecondsSinceEpoch(
          lastAttemptMillis,
        );
        final attemptCount = prefs.getInt(refreshAttemptsCountKey) ?? 0;

        // If we've had multiple failures, implement exponential backoff
        if (attemptCount > 1) {
          // Wait longer between attempts as the number of failures increases
          // Max wait of 2 minutes
          final backoffSeconds = math.min(
            math.pow(2, attemptCount).toInt(),
            120,
          );
          final earliestNextAttempt = lastAttempt.add(
            Duration(seconds: backoffSeconds),
          );

          if (now.isBefore(earliestNextAttempt)) {
            _logger.w(
              'Token refresh backoff in effect. Try again in ${earliestNextAttempt.difference(now).inSeconds} seconds',
            );
            return false;
          }
        } else if (now.difference(lastAttempt).inSeconds < 5) {
          // Prevent refresh attempts less than 5 seconds apart
          return false;
        }
      }

      // Record this attempt
      await prefs.setInt(lastRefreshAttemptKey, now.millisecondsSinceEpoch);

      return true;
    } catch (e) {
      _logger.e('Error checking refresh rate limit: $e');
      return true; // On error, allow the attempt
    }
  }

  /// Track successful refresh (reset counters)
  static Future<void> markRefreshSuccess() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(refreshAttemptsCountKey, 0);
    } catch (e) {
      _logger.e('Error marking refresh success: $e');
    }
  }

  /// Track failed refresh (increment counter)
  static Future<void> markRefreshFailure() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final attemptCount = prefs.getInt(refreshAttemptsCountKey) ?? 0;
      await prefs.setInt(refreshAttemptsCountKey, attemptCount + 1);
    } catch (e) {
      _logger.e('Error marking refresh failure: $e');
    }
  }

  /// Save access token
  static Future<void> saveAccessToken(String token) async {
    try {
      // Save to secure storage
      await _secureStorage.write(key: secureAccessTokenKey, value: token);

      // Tokens are never duplicated into plaintext SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(accessTokenKey);
      await prefs.remove(tokenKey);

      // Extract and save the expiry time
      final expiry = getTokenExpiry(token);
      if (expiry != null) {
        await prefs.setInt(tokenExpiryKey, expiry.millisecondsSinceEpoch);
      }
    } catch (e) {
      _logger.e('Error saving access token: $e');
    }
  }

  /// Save refresh token
  static Future<void> saveRefreshToken(String token) async {
    try {
      // Save to secure storage
      await _secureStorage.write(key: secureRefreshTokenKey, value: token);

      // Tokens are never duplicated into plaintext SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(refreshTokenKey);
    } catch (e) {
      _logger.e('Error saving refresh token: $e');
    }
  }

  /// Delete all tokens (for logout)
  static Future<void> deleteTokens() async {
    try {
      // Delete from secure storage
      await _secureStorage.delete(key: secureAccessTokenKey);
      await _secureStorage.delete(key: secureRefreshTokenKey);

      // Also delete from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(accessTokenKey);
      await prefs.remove(refreshTokenKey);
      await prefs.remove(tokenExpiryKey);
      await prefs.remove(tokenKey); // Legacy key
      await prefs.remove(lastRefreshAttemptKey);
      await prefs.remove(refreshAttemptsCountKey);

      _logger.i('All tokens deleted');
    } catch (e) {
      _logger.e('Error deleting tokens: $e');
    }
  }

  /// Extract token expiry from JWT token
  static DateTime? getTokenExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final Map<String, dynamic> decodedMap = json.decode(decoded);

      final exp = decodedMap['exp'];
      if (exp == null) return null;

      return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    } catch (e) {
      _logger.e('Error parsing token expiry: $e');
      return null;
    }
  }

  /// Parse a JWT token and return the payload as a Map
  static Map<String, dynamic>? parseJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }

      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final resp = utf8.decode(base64Url.decode(normalized));
      final payloadMap = json.decode(resp);

      if (payloadMap is Map<String, dynamic>) {
        return payloadMap;
      }
      return null;
    } catch (e) {
      _logger.e('Error parsing JWT: $e');
      return null;
    }
  }
}
