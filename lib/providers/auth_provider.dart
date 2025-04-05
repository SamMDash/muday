import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../utils/token_storage.dart';
import 'package:logger/logger.dart';
import '../constants/config.dart';
import 'package:shared_preferences/shared_preferences.dart';

final logger = Logger();

// Keys for storing auth state in SharedPreferences
const String _isAuthenticatedKey = 'is_authenticated';
const String _userDataKey = 'user_data';
const String _tokenExpiryKey = 'token_expiry';

class AuthState {
  final bool isLoading;
  final User? user;
  final String? error;
  final bool isAuthenticated;

  AuthState({
    this.isLoading = false,
    this.user,
    this.error,
    this.isAuthenticated = false,
  });

  // Add method to save state to SharedPreferences
  Future<void> saveToPrefs() async {
    if (!isAuthenticated || user == null) return;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isAuthenticatedKey, isAuthenticated);
    await prefs.setString(_userDataKey, json.encode(user!.toJson()));
    
    logger.d('Auth state saved to SharedPreferences');
  }

  // Create from SharedPreferences
  static Future<AuthState> fromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final isAuthenticated = prefs.getBool(_isAuthenticatedKey) ?? false;
    final userData = prefs.getString(_userDataKey);
    
    if (!isAuthenticated || userData == null) {
      return AuthState();
    }
    
    try {
      final userMap = json.decode(userData);
      return AuthState(
        isAuthenticated: true,
        user: User.fromJson(userMap),
      );
    } catch (e) {
      logger.e('Error parsing user data: $e');
      return AuthState();
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState()) {
    // Initialize authentication state
    _initAuth();
  }

  Future<void> _initAuth() async {
    state = AuthState(isLoading: true);
    try {
      // First try to load from SharedPreferences for quick restoration
      final savedState = await AuthState.fromPrefs();
      if (savedState.isAuthenticated) {
        state = savedState;
        // Verify the token in the background
        _verifyTokenAndUpdate();
        return;
      }
      
      // If no saved state, try token-based authentication
      final token = await TokenStorage.getToken();
      if (token != null) {
        // Verify token and get user data
        final userData = await _getUserData(token);
        if (userData != null) {
          final newState = AuthState(
            isAuthenticated: true,
            user: User(
              id: userData['_id'] ?? userData['id'],
              name: userData['name'],
              email: userData['email'],
              displayName: userData['name'],
              role: userData['role'] ?? 'buyer',
            ),
          );
          state = newState;
          // Save the state to preferences for faster reload
          await newState.saveToPrefs();
          return;
        }
      }
      state = AuthState();
    } catch (e) {
      logger.e('Auth initialization error: $e');
      state = AuthState(error: 'Failed to initialize authentication');
    }
  }
  
  // Verify token in the background and update if needed
  Future<void> _verifyTokenAndUpdate() async {
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        final userData = await _getUserData(token);
        if (userData != null) {
          // Token is valid, update state if needed
          final newUser = User(
            id: userData['_id'] ?? userData['id'],
            name: userData['name'],
            email: userData['email'],
            displayName: userData['name'],
            role: userData['role'] ?? 'buyer',
          );
          
          // Only update if there are actual changes
          if (state.user?.id != newUser.id || 
              state.user?.email != newUser.email ||
              state.user?.name != newUser.name ||
              state.user?.role != newUser.role) {
            final newState = AuthState(
              isAuthenticated: true,
              user: newUser,
            );
            state = newState;
            await newState.saveToPrefs();
          }
        } else {
          // Token is invalid, clear authentication
          await _clearAuth();
        }
      } else {
        // No token, clear authentication
        await _clearAuth();
      }
    } catch (e) {
      logger.e('Error verifying token: $e');
      // Don't clear auth on network errors to prevent bad UX
    }
  }

  Future<Map<String, dynamic>?> _getUserData(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.authUrl}/profile'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      logger.e('Error getting user data: $e');
      return null;
    }
  }

  Future<void> login(String email, String password) async {
    state = AuthState(isLoading: true);
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.authUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );
      
      logger.d('Login response status: ${response.statusCode}');
      logger.d('Login response body: ${response.body}');
      
      final data = json.decode(response.body);
      
      if (response.statusCode == 200) {
        // Get tokens from response
        final accessToken = data['accessToken'];
        final refreshToken = data['refreshToken'];
        
        if (accessToken == null) {
          state = AuthState(error: 'Invalid response: missing access token');
          return;
        }
        
        // Save both tokens
        await TokenStorage.saveToken(accessToken);
        await TokenStorage.saveAccessToken(accessToken);
        
        // Save refresh token if available
        if (refreshToken != null) {
          await TokenStorage.saveRefreshToken(refreshToken);
        }
        
        // Parse JWT to get expiry time
        try {
          final expiryTime = _getTokenExpiry(accessToken);
          if (expiryTime != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(_tokenExpiryKey, expiryTime.millisecondsSinceEpoch);
          }
        } catch (e) {
          logger.w('Error saving token expiry: $e');
        }
        
        // Set user state
        await setUser(
          data['_id'], 
          data['name'], 
          data['email'], 
          data['role'] ?? 'buyer'
        );
      } else {
        state = AuthState(error: data['message'] ?? 'Login failed');
      }
    } catch (e) {
      logger.e('Login error: $e');
      state = AuthState(error: 'Network error. Please check your connection.');
    }
  }
  
  // Helper method to parse JWT token and get expiry date
  DateTime? _getTokenExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      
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
      return null;
    } catch (e) {
      logger.e('Error parsing JWT token: $e');
      return null;
    }
  }
  
  Future<void> setUser(String id, String name, String email, String role) async {
    final newState = AuthState(
      isAuthenticated: true,
      user: User(
        id: id,
        name: name,
        email: email,
        displayName: name,
        role: role,
      ),
    );
    state = newState;
    // Save to SharedPreferences for persistence
    await newState.saveToPrefs();
  }
  
  Future<void> logout() async {
    await _clearAuth();
  }
  
  Future<void> _clearAuth() async {
    // Remove all saved tokens
    await TokenStorage.deleteToken();
    await TokenStorage.saveAccessToken('');  // Clear access token
    await TokenStorage.saveRefreshToken(''); // Clear refresh token
    
    // Remove all auth-related preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_isAuthenticatedKey);
    await prefs.remove(_userDataKey);
    await prefs.remove(_tokenExpiryKey);
    
    // Reset auth state
    state = AuthState();
    logger.d('Authentication cleared');
  }
  
  Future<void> updateProfile({required String name, required String email}) async {
    if (state.user == null) {
      state = AuthState(error: 'Not authenticated');
      return;
    }
    
    state = AuthState(isLoading: true, isAuthenticated: true, user: state.user);
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.patch(
        Uri.parse('${ApiConfig.authUrl}/users/${state.user!.id}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({
          'name': name,
          'email': email,
        }),
      );
      
      final data = json.decode(response.body);
      
      if (response.statusCode == 200) {
        await setUser(
          state.user!.id,
          name,
          email,
          state.user!.role,
        );
      } else {
        state = AuthState(
          error: data['message'] ?? 'Failed to update profile',
          isAuthenticated: true,
          user: state.user,
        );
      }
    } catch (e) {
      logger.e('Update profile error: $e');
      state = AuthState(
        error: 'Network error. Please check your connection.',
        isAuthenticated: true,
        user: state.user,
      );
    }
  }
  
  // Admin-only methods
  Future<List<User>> getAllUsers() async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.authUrl}/users'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> usersData = json.decode(response.body);
        return usersData.map((userData) => User.fromJson(userData)).toList();
      } else {
        throw Exception('Failed to fetch users');
      }
    } catch (e) {
      logger.e('Get all users error: $e');
      throw Exception('Error fetching users: $e');
    }
  }
  
  Future<void> updateUserRole(String userId, String role) async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.patch(
        Uri.parse('${ApiConfig.authUrl}/users/$userId/role'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode({'role': role}),
      );
      
      if (response.statusCode != 200) {
        final data = json.decode(response.body);
        throw Exception(data['message'] ?? 'Failed to update user role');
      }
    } catch (e) {
      logger.e('Update user role error: $e');
      throw Exception('Error updating user role: $e');
    }
  }
  
  Future<void> deleteUser(String userId) async {
    if (state.user == null || !state.user!.isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.delete(
        Uri.parse('${ApiConfig.authUrl}/users/$userId'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode != 200) {
        final data = json.decode(response.body);
        throw Exception(data['message'] ?? 'Failed to delete user');
      }
    } catch (e) {
      logger.e('Delete user error: $e');
      throw Exception('Error deleting user: $e');
    }
  }
}