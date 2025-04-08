import "package:shared_preferences/shared_preferences.dart";
import 'dart:convert';
import 'package:logger/logger.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
  
  /// Save authentication token to SharedPreferences (legacy method)
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
    
    // Also save to secure storage
    await _secureStorage.write(key: secureAccessTokenKey, value: token);
    
    _logTokenEvent('token_saved', {
      'source': 'legacy',
      'has_token': true,
    });
  }

  /// Retrieve authentication token from SharedPreferences (legacy method)
  static Future<String?> getToken() async {
    try {
      // First try to get from secure storage
      final secureToken = await _secureStorage.read(key: secureAccessTokenKey);
      if (secureToken != null) {
        return secureToken;
      }
      
      // Fall back to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(tokenKey);
      
      _logTokenEvent('token_retrieved', {
        'source': 'legacy',
        'has_token': token != null,
      });
      
      return token;
    } catch (e) {
      _logger.e('Error retrieving token: $e');
      return null;
    }
  }

  /// Delete authentication token (legacy method)
  static Future<void> deleteToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(tokenKey);
      await _secureStorage.delete(key: secureAccessTokenKey);
      
      _logTokenEvent('token_deleted', {
        'source': 'legacy',
      });
    } catch (e) {
      _logger.e('Error deleting token: $e');
    }
  }

  /// Save access token securely
  static Future<void> saveAccessToken(String token) async {
    try {
      // Save to both StorageOptions for backward compatibility
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(accessTokenKey, token);
      await _secureStorage.write(key: secureAccessTokenKey, value: token);
      
      // Also save the expiry time if possible
      final expiry = getTokenExpiry(token);
      if (expiry != null) {
        await prefs.setInt(tokenExpiryKey, expiry.millisecondsSinceEpoch);
      }
      
      _logTokenEvent('access_token_saved', {
        'has_expiry': expiry != null,
      });
    } catch (e) {
      _logger.e('Error saving access token: $e');
    }
  }

  /// Retrieve access token, prioritizing secure storage
  static Future<String?> getAccessToken() async {
    try {
      // First try secure storage
      final secureToken = await _secureStorage.read(key: secureAccessTokenKey);
      if (secureToken != null) {
        return secureToken;
      }
      
      // Fall back to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(accessTokenKey);
      
      _logTokenEvent('access_token_retrieved', {
        'source': secureToken != null ? 'secure' : 'shared_prefs',
        'has_token': token != null,
      });
      
      return token;
    } catch (e) {
      _logger.e('Error retrieving access token: $e');
      return null;
    }
  }

  /// Save refresh token securely
  static Future<void> saveRefreshToken(String token) async {
    try {
      // Save to both StorageOptions for backward compatibility
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(refreshTokenKey, token);
      await _secureStorage.write(key: secureRefreshTokenKey, value: token);
      
      // Reset refresh attempt counter
      await prefs.setInt(refreshAttemptsCountKey, 0);
      
      _logTokenEvent('refresh_token_saved', {});
    } catch (e) {
      _logger.e('Error saving refresh token: $e');
    }
  }

  /// Retrieve refresh token, prioritizing secure storage
  static Future<String?> getRefreshToken() async {
    try {
      // First try secure storage
      final secureToken = await _secureStorage.read(key: secureRefreshTokenKey);
      if (secureToken != null) {
        return secureToken;
      }
      
      // Fall back to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(refreshTokenKey);
      
      _logTokenEvent('refresh_token_retrieved', {
        'source': secureToken != null ? 'secure' : 'shared_prefs',
        'has_token': token != null,
      });
      
      return token;
    } catch (e) {
      _logger.e('Error retrieving refresh token: $e');
      return null;
    }
  }
  
  /// Delete all tokens, clearing both secure storage and SharedPreferences
  static Future<void> deleteTokens() async {
    try {
      // Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(tokenKey);
      await prefs.remove(accessTokenKey);
      await prefs.remove(refreshTokenKey);
      await prefs.remove(tokenExpiryKey);
      await prefs.remove(lastRefreshAttemptKey);
      await prefs.remove(refreshAttemptsCountKey);
      
      // Clear secure storage
      await _secureStorage.delete(key: secureAccessTokenKey);
      await _secureStorage.delete(key: secureRefreshTokenKey);
      
      _logTokenEvent('all_tokens_deleted', {});
    } catch (e) {
      _logger.e('Error deleting tokens: $e');
    }
  }
  
  /// Track token refresh attempt and rate limiting
  static Future<bool> canAttemptTokenRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastAttempt = prefs.getInt(lastRefreshAttemptKey);
      final attemptCount = prefs.getInt(refreshAttemptsCountKey) ?? 0;
      
      final now = DateTime.now().millisecondsSinceEpoch;
      
      // If it's been more than 1 hour since last attempt, reset the counter
      if (lastAttempt != null && (now - lastAttempt) > 3600000) {
        await prefs.setInt(refreshAttemptsCountKey, 0);
        return true;
      }
      
      // Rate limiting: max 5 attempts within short period
      if (attemptCount >= 5) {
        _logger.w('Too many token refresh attempts. Rate limited.');
        return false;
      }
      
      // Update attempt tracking
      await prefs.setInt(lastRefreshAttemptKey, now);
      await prefs.setInt(refreshAttemptsCountKey, attemptCount + 1);
      
      return true;
    } catch (e) {
      _logger.e('Error checking token refresh rate limit: $e');
      return true; // Default to allowing refresh on error
    }
  }
  
  /// Get the expiry time from a JWT token
  static DateTime? getTokenExpiry(String token) {
    try {
      // Split the token into its parts
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }
      
      // Get the payload part (middle)
      String payload = parts[1];
      
      // Add padding if needed
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      
      // Decode the base64 payload
      final normalized = base64Url.normalize(payload);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      final data = json.decode(payloadJson);
      
      // Get the expiry time
      if (data.containsKey('exp')) {
        final expSeconds = data['exp'];
        if (expSeconds is int) {
          return DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
        }
      }
      return null;
    } catch (e) {
      _logger.e('Error parsing JWT token: $e');
      return null;
    }
  }
  
  /// Check if the token is expired
  static Future<bool> isTokenExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiryMs = prefs.getInt(tokenExpiryKey);
      
      if (expiryMs == null) {
        // No expiry time stored, try to get it from the token
        final token = await getAccessToken();
        if (token == null) {
          return true; // No token, consider it expired
        }
        
        final expiry = getTokenExpiry(token);
        if (expiry == null) {
          return false; // Can't determine, assume not expired
        }
        
        final isExpired = expiry.isBefore(DateTime.now());
        _logTokenEvent('token_expiry_checked', {
          'source': 'token_payload',
          'is_expired': isExpired,
        });
        
        return isExpired;
      }
      
      final expiry = DateTime.fromMillisecondsSinceEpoch(expiryMs);
      final isExpired = expiry.isBefore(DateTime.now());
      
      _logTokenEvent('token_expiry_checked', {
        'source': 'stored_expiry',
        'is_expired': isExpired,
      });
      
      return isExpired;
    } catch (e) {
      _logger.e('Error checking token expiry: $e');
      return true; // Consider expired on error
    }
  }
  
  /// Get the stored token expiry time
  static Future<DateTime?> getStoredTokenExpiry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiryMs = prefs.getInt(tokenExpiryKey);
      
      if (expiryMs == null) {
        return null;
      }
      
      return DateTime.fromMillisecondsSinceEpoch(expiryMs);
    } catch (e) {
      _logger.e('Error getting stored token expiry: $e');
      return null;
    }
  }
  
  /// Get authorization headers for API requests
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getAccessToken();
    
    if (token == null) {
      return {
        'Content-Type': 'application/json',
      };
    }
    
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }
  
  /// Log authentication events for analytics
  static void _logTokenEvent(String eventName, Map<String, dynamic> params) {
    try {
      // We can't directly use AnalyticsService.logEvent since it's not a static method
      // Instead, we'll use a more basic approach that will work without initialization
      final logger = Logger();
      logger.i('AUTH_EVENT: $eventName - ${jsonEncode(params)}');
      
      // In the future, you can initialize an analytics service instance 
      // and call the instance method if needed
    } catch (e) {
      // Silently fail if analytics fails
    }
  }
  
  /// Get JWT token payload as Map
  static Map<String, dynamic>? getTokenPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }
      
      String payload = parts[1];
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      
      final normalized = base64Url.normalize(payload);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      return json.decode(payloadJson);
    } catch (e) {
      _logger.e('Error decoding token payload: $e');
      return null;
    }
  }
}