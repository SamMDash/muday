import "package:shared_preferences/shared_preferences.dart";
import "dart:convert";

/// A utility class to manage authentication tokens
class TokenStorage {
  static const String TOKEN_KEY = "auth_token";
  
  /// Save authentication token to SharedPreferences
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(TOKEN_KEY, token);
  }

  /// Retrieve authentication token from SharedPreferences
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(TOKEN_KEY);
  }

  /// Delete authentication token from SharedPreferences
  static Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(TOKEN_KEY);
  }
}