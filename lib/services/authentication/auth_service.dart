import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/constants/config.dart';

class AuthService with ChangeNotifier {
  // Keys for storing authentication data
  static const String TOKEN_KEY = 'auth_token';
  static const String REFRESH_TOKEN_KEY = 'refresh_token';
  static const String USER_DATA_KEY = 'user_data';
  static const String TOKEN_EXPIRY_KEY = 'token_expiry';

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
    
    final storedToken = prefs.getString(TOKEN_KEY);
    final storedRefreshToken = prefs.getString(REFRESH_TOKEN_KEY);
    final storedExpiryTimestamp = prefs.getInt(TOKEN_EXPIRY_KEY);
    final storedUserDataString = prefs.getString(USER_DATA_KEY);

    if (storedToken == null || 
        storedRefreshToken == null || 
        storedExpiryTimestamp == null) {
      return;
    }

    final expiryDate = DateTime.fromMillisecondsSinceEpoch(storedExpiryTimestamp);
    
    if (expiryDate.isBefore(DateTime.now())) {
      // Token is expired, try to refresh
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
        logout();
        return false;
      }
    } catch (error) {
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

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(TOKEN_KEY);
    await prefs.remove(REFRESH_TOKEN_KEY);
    await prefs.remove(TOKEN_EXPIRY_KEY);
    await prefs.remove(USER_DATA_KEY);
    
    notifyListeners();
  }

  // Handle authentication response, store tokens and user data
  void _handleAuthResponse(Map<String, dynamic> responseData) async {
    final token = responseData['token'];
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
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(TOKEN_KEY, token);
    await prefs.setString(REFRESH_TOKEN_KEY, refreshToken);
    await prefs.setInt(TOKEN_EXPIRY_KEY, _expiryDate!.millisecondsSinceEpoch);
    
    if (userData != null) {
      await prefs.setString(USER_DATA_KEY, json.encode(userData));
    }
    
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