import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import '../../../utils/token_storage.dart';

/// A centralized service for handling authentication tokens
class TokenService {
  static final Logger _logger = Logger();
  
  // Keys for SharedPreferences storage
  static const String _tokenExpiryKey = 'token_expiry';
  
  /// Get the current access token
  static Future<String?> getAccessToken() async {
    return await TokenStorage.getAccessToken() ?? await TokenStorage.getToken();
  }
  
  /// Get the current refresh token
  static Future<String?> getRefreshToken() async {
    return await TokenStorage.getRefreshToken();
  }
  
  /// Save the access token
  static Future<void> saveAccessToken(String token) async {
    await TokenStorage.saveAccessToken(token);
    await TokenStorage.saveToken(token); // For backward compatibility
    
    // Parse and save token expiry
    final expiry = getTokenExpiry(token);
    if (expiry != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_tokenExpiryKey, expiry.millisecondsSinceEpoch);
    }
  }
  
  /// Save the refresh token
  static Future<void> saveRefreshToken(String token) async {
    await TokenStorage.saveRefreshToken(token);
  }
  
  /// Delete all tokens
  static Future<void> deleteTokens() async {
    await TokenStorage.deleteToken();
    await TokenStorage.saveAccessToken('');
    await TokenStorage.saveRefreshToken('');
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenExpiryKey);
  }
  
  /// Get token expiry date from a JWT token
  static DateTime? getTokenExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        _logger.w('Invalid JWT token format');
        return null;
      }
      
      // Decode the payload (middle part)
      String normalizedPayload = parts[1];
      // Add padding if needed
      while (normalizedPayload.length % 4 != 0) {
        normalizedPayload += '=';
      }
      
      final payloadJson = utf8.decode(base64Url.decode(normalizedPayload));
      final payload = json.decode(payloadJson);
      
      // Get expiry time
      if (payload.containsKey('exp')) {
        final expSeconds = payload['exp'];
        if (expSeconds is int) {
          return DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
        }
      }
      
      _logger.w('No expiry claim found in token');
      return null;
    } catch (e) {
      _logger.e('Error parsing JWT token: $e');
      return null;
    }
  }
  
  /// Get the stored token expiry date
  static Future<DateTime?> getStoredTokenExpiry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiryMillis = prefs.getInt(_tokenExpiryKey);
      
      if (expiryMillis != null) {
        return DateTime.fromMillisecondsSinceEpoch(expiryMillis);
      }
      return null;
    } catch (e) {
      _logger.e('Error getting stored token expiry: $e');
      return null;
    }
  }
  
  /// Check if the current token is expired
  static Future<bool> isTokenExpired() async {
    final expiry = await getStoredTokenExpiry();
    if (expiry == null) return true;
    
    return DateTime.now().isAfter(expiry);
  }
  
  /// Get authorization headers for API requests
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = await getAccessToken();
    
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }
}