import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/constants/config.dart';
import 'package:zemen/utils/token_storage.dart';
import 'package:logger/logger.dart';

class AuthService with ChangeNotifier {
  // Keys for storing user data and token expiry
  static const String userDataKey = 'user_data';
  static const String tokenExpiryKey = 'token_expiry';

  // Logger instance
  final logger = Logger();
  
  // Base API URL
  final String baseUrl;
  
  // Current authentication state
  String? _token;
  String? _refreshToken;
  DateTime? _expiryDate;
  Map<String, dynamic>? _userData;
  Timer? _authTimer;
  
  // HTTP client for API requests
  final http.Client _client;

  AuthService({
    String? baseUrl,
    http.Client? client,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.authUrl,
    _client = client ?? http.Client();

  // Getters for authentication state
  bool get isAuth {
    return token != null;
  }

  String? get token {
    if (_expiryDate != null && 
        _expiryDate!.isAfter(DateTime.now()) && 
        _token != null) {
      return _token;
    }
    return null;
  }

  String? get refreshToken {
    return _refreshToken;
  }

  Map<String, dynamic>? get userData {
    return _userData;
  }

  // Initialize authentication state from local storage
  Future<void> initAuthFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Use TokenStorage to get tokens
    final storedToken = await TokenStorage.getAccessToken() ?? await TokenStorage.getToken();
    final storedRefreshToken = await TokenStorage.getRefreshToken();
    final storedExpiryTimestamp = prefs.getInt(tokenExpiryKey);
    final storedUserDataString = prefs.getString(userDataKey);

    if (storedToken == null || 
        storedRefreshToken == null || 
        storedExpiryTimestamp == null) {
      logger.d('Missing tokens or expiry time');
      return;
    }

    final expiryDate = DateTime.fromMillisecondsSinceEpoch(storedExpiryTimestamp);
    
    if (expiryDate.isBefore(DateTime.now())) {
      // Token is expired, try to refresh
      logger.d('Token expired, attempting refresh');
      await refreshTokens();
      return;
    }

    _token = storedToken;
    _refreshToken = storedRefreshToken;
    _expiryDate = expiryDate;
    
    if (storedUserDataString != null) {
      _userData = json.decode(storedUserDataString);
    }
    
    _autoRefresh();
    logger.d('Auth initialized from storage');
    notifyListeners();
  }

  // Login with email and password
  Future<void> login(String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        _handleAuthResponse(responseData);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Authentication failed');
      }
    } catch (error) {
      logger.e('Login error: $error');
      rethrow;
    }
  }

  // Register a new user
  Future<void> register(String name, String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': name,
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        _handleAuthResponse(responseData);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Registration failed');
      }
    } catch (error) {
      logger.e('Registration error: $error');
      rethrow;
    }
  }

  // Refresh tokens when they expire
  Future<bool> refreshTokens() async {
    if (_refreshToken == null) {
      return false;
    }
    
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/refresh-token'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'refreshToken': _refreshToken,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        _handleAuthResponse(responseData);
        return true;
      } else {
        // If refresh fails, log out
        logger.w('Token refresh failed');
        logout();
        return false;
      }
    } catch (error) {
      logger.e('Token refresh error: $error');
      logout();
      return false;
    }
  }

  // Logout the user
  Future<void> logout() async {
    _token = null;
    _refreshToken = null;
    _expiryDate = null;
    _userData = null;
    
    if (_authTimer != null) {
      _authTimer!.cancel();
      _authTimer = null;
    }

    // Use TokenStorage to delete tokens
    await TokenStorage.deleteToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenExpiryKey);
    await prefs.remove(userDataKey);
    
    logger.d('User logged out');
    notifyListeners();
  }

  // Handle authentication response, store tokens and user data
  void _handleAuthResponse(Map<String, dynamic> responseData) async {
    // Access token can be under 'token' or 'accessToken' depending on the API response
    final token = responseData['token'] ?? responseData['accessToken'];
    final refreshToken = responseData['refreshToken'];
    final userData = responseData['user'];
    final expiresIn = responseData['expiresIn'] ?? 3600; // Default to 1 hour
    
    if (token == null || refreshToken == null) {
      throw Exception('Invalid authentication response');
    }

    _token = token;
    _refreshToken = refreshToken;
    _userData = userData;
    _expiryDate = DateTime.now().add(Duration(seconds: expiresIn));
    
    _autoRefresh();
    
    // Use TokenStorage to save tokens
    await TokenStorage.saveToken(token);
    await TokenStorage.saveRefreshToken(refreshToken);
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(tokenExpiryKey, _expiryDate!.millisecondsSinceEpoch);
    
    if (userData != null) {
      await prefs.setString(userDataKey, json.encode(userData));
    }
    
    logger.d('Authentication response handled successfully');
    notifyListeners();
  }

  // Setup automatic refresh before token expires
  void _autoRefresh() {
    if (_authTimer != null) {
      _authTimer!.cancel();
    }
    
    if (_expiryDate == null) {
      return;
    }
    
    final timeToExpiry = _expiryDate!.difference(DateTime.now());
    
    // Refresh 5 minutes before token expires
    final refreshTime = timeToExpiry - Duration(minutes: 5);
    
    if (refreshTime.isNegative) {
      // Token already expired or about to expire
      refreshTokens();
      return;
    }
    
    logger.d('Token refresh scheduled in ${refreshTime.inMinutes} minutes');
    _authTimer = Timer(refreshTime, refreshTokens);
  }
  
  // Get authorization headers for API requests
  Future<Map<String, String>> getAuthHeaders() async {
    String? currentToken = token;
    
    if (currentToken == null && _refreshToken != null) {
      // Try to refresh the token if it's expired
      final refreshed = await refreshTokens();
      if (refreshed) {
        currentToken = _token;
      }
    }
    
    return {
      'Authorization': 'Bearer $currentToken',
      'Content-Type': 'application/json',
    };
  }
  
  // Clean up resources when service is disposed
  @override
  void dispose() {
    if (_authTimer != null) {
      _authTimer!.cancel();
    }
    _client.close();
    super.dispose();
  }
}