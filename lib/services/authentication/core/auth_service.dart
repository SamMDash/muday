import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/constants/config.dart';
import 'package:zemen/models/user.dart';
import 'package:zemen/services/authentication/core/auth_state.dart';
import 'package:zemen/services/authentication/core/token_service.dart';
import 'package:zemen/services/http/default_http_client.dart';

/// Provider for the authentication service
final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((ref) {
  return AuthService();
});

/// A centralized service for handling user authentication
class AuthService extends StateNotifier<AuthState> {
  final Logger _logger = Logger();
  final String _baseUrl = ApiConfig.authUrl;
  final String _userDataKey = 'user_data';
  Timer? _autoRefreshTimer;
  
  // Use the unified HTTP client
  final _httpClient = DefaultHttpClient.instance;
  
  AuthService() : super(AuthState.initial) {
    // Initialize authentication state
    _initFromStorage();
  }
  
  /// Initialize the authentication state from local storage
  Future<void> _initFromStorage() async {
    state = AuthState.loading;
    
    try {
      // First try to restore from SharedPreferences for quick startup
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString(_userDataKey);
      final tokenExpiry = await TokenService.getStoredTokenExpiry();
      
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        
        // Temporarily set the state with stored data
        state = AuthState(
          isAuthenticated: true,
          user: User.fromJson(userData),
          tokenExpiry: tokenExpiry,
        );
        
        // Verify the token in the background
        _verifyTokenAndUpdateUser();
      } else {
        // Check if we have a token but no saved user data
        final token = await TokenService.getAccessToken();
        if (token != null) {
          await _fetchUserProfile(token);
        } else {
          state = AuthState.initial;
        }
      }
    } catch (e) {
      _logger.e('Error initializing auth state: $e');
      state = AuthState.withError('Failed to initialize authentication');
    }
  }
  
  /// Verify if the token is valid and update the user data
  Future<void> _verifyTokenAndUpdateUser() async {
    try {
      // Check if token is expired
      if (await TokenService.isTokenExpired()) {
        // Try to refresh the token
        final refreshed = await refreshToken();
        if (!refreshed) {
          // If refresh failed, log out
          await logout();
          return;
        }
      }
      
      // Get the token and fetch user profile
      final token = await TokenService.getAccessToken();
      if (token != null) {
        await _fetchUserProfile(token);
      } else {
        await logout();
      }
    } catch (e) {
      _logger.e('Error verifying token: $e');
      // Don't log out automatically on network errors
    }
  }
  
  /// Fetch the user profile using the token
  Future<void> _fetchUserProfile(String token) async {
    try {
      final response = await _httpClient.get(
        '$_baseUrl/profile',
        options: await _getAuthOptions(),
      );
      
      if (response.statusCode == 200) {
        final userData = response.data;
        final user = User(
          id: userData['_id'] ?? userData['id'],
          name: userData['name'],
          email: userData['email'],
          displayName: userData['name'],
          role: userData['role'] ?? 'buyer',
        );
        
        // Save user data to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userDataKey, json.encode(user.toJson()));
        
        // Get token expiry
        final tokenExpiry = await TokenService.getStoredTokenExpiry();
        
        // Update state
        state = AuthState(
          isAuthenticated: true,
          user: user,
          tokenExpiry: tokenExpiry,
        );
        
        // Setup token refresh
        _setupAutoRefresh();
      } else {
        // Invalid token
        await logout();
      }
    } catch (e) {
      _logger.e('Error fetching user profile: $e');
      // Don't log out automatically on network errors
    }
  }
  
  /// Setup automatic token refresh before it expires
  void _setupAutoRefresh() {
    // Cancel existing timer
    _autoRefreshTimer?.cancel();
    
    // Schedule refresh 5 minutes before expiry
    if (state.tokenExpiry != null) {
      final refreshTime = state.secondsUntilExpiry - 5 * 60; // 5 minutes before expiry
      
      if (refreshTime > 0) {
        _logger.d('Scheduling token refresh in $refreshTime seconds');
        _autoRefreshTimer = Timer(Duration(seconds: refreshTime), () {
          refreshToken();
        });
      } else {
        // Token is about to expire, refresh now
        refreshToken();
      }
    }
  }
  
  /// Get options with auth headers
  Future<dynamic> _getAuthOptions() async {
    final headers = await TokenService.getAuthHeaders();
    return {
      'headers': headers,
    };
  }
  
  /// Register a new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = AuthState.loading;
    
    try {
      final response = await _httpClient.post(
        '$_baseUrl/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );
      
      if (response.statusCode == 201) {
        await _handleAuthResponse(response.data);
        return true;
      } else {
        state = AuthState.withError(response.data['message'] ?? 'Registration failed');
        return false;
      }
    } catch (e) {
      _logger.e('Registration error: $e');
      state = AuthState.withError('Network error. Please check your connection.');
      return false;
    }
  }
  
  /// Login with email and password
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = AuthState.loading;
    
    try {
      final response = await _httpClient.post(
        '$_baseUrl/login',
        data: {
          'email': email,
          'password': password,
        },
      );
      
      if (response.statusCode == 200) {
        await _handleAuthResponse(response.data);
        return true;
      } else {
        state = AuthState.withError(response.data['message'] ?? 'Login failed');
        return false;
      }
    } catch (e) {
      _logger.e('Login error: $e');
      state = AuthState.withError('Network error. Please check your connection.');
      return false;
    }
  }
  
  /// Handle authentication response from login or register
  Future<void> _handleAuthResponse(Map<String, dynamic> data) async {
    // Get tokens from response
    final accessToken = data['accessToken'] ?? data['token'];
    final refreshToken = data['refreshToken'];
    
    if (accessToken == null) {
      state = AuthState.withError('Invalid response: missing access token');
      return;
    }
    
    // Save tokens
    await TokenService.saveAccessToken(accessToken);
    if (refreshToken != null) {
      await TokenService.saveRefreshToken(refreshToken);
    }
    
    // Create user object
    final user = User(
      id: data['_id'] ?? data['id'],
      name: data['name'],
      email: data['email'],
      displayName: data['name'],
      role: data['role'] ?? 'buyer',
    );
    
    // Save user data to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(user.toJson()));
    
    // Get token expiry
    final tokenExpiry = TokenService.getTokenExpiry(accessToken) ?? 
                        DateTime.now().add(const Duration(minutes: 15));
    
    // Update state
    state = AuthState(
      isAuthenticated: true,
      user: user,
      tokenExpiry: tokenExpiry,
    );
    
    // Setup token refresh
    _setupAutoRefresh();
  }
  
  /// Refresh the authentication token
  Future<bool> refreshToken() async {
    try {
      final refreshToken = await TokenService.getRefreshToken();
      
      if (refreshToken == null) {
        _logger.w('No refresh token available');
        return false;
      }
      
      final response = await _httpClient.post(
        '$_baseUrl/refresh-token',
        data: {
          'refreshToken': refreshToken,
        },
      );
      
      if (response.statusCode == 200) {
        // Get new tokens
        final accessToken = response.data['accessToken'] ?? response.data['token'];
        final newRefreshToken = response.data['refreshToken'];
        
        if (accessToken == null) {
          _logger.e('Invalid refresh response: missing access token');
          return false;
        }
        
        // Save new tokens
        await TokenService.saveAccessToken(accessToken);
        if (newRefreshToken != null) {
          await TokenService.saveRefreshToken(newRefreshToken);
        }
        
        // Update token expiry in state
        final tokenExpiry = TokenService.getTokenExpiry(accessToken) ?? 
                          DateTime.now().add(const Duration(minutes: 15));
        
        // Update state but keep user data
        state = state.copyWith(tokenExpiry: tokenExpiry);
        
        // Setup token refresh
        _setupAutoRefresh();
        
        return true;
      } else {
        _logger.w('Token refresh failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      _logger.e('Error refreshing token: $e');
      return false;
    }
  }
  
  /// Log out the current user
  Future<void> logout() async {
    // Cancel refresh timer
    _autoRefreshTimer?.cancel();
    
    // Try to tell the server (but continue even if it fails)
    try {
      final refreshToken = await TokenService.getRefreshToken();
      if (refreshToken != null) {
        await _httpClient.post(
          '$_baseUrl/logout',
          data: {'refreshToken': refreshToken},
          options: await _getAuthOptions(),
        );
      }
    } catch (e) {
      _logger.w('Error during logout: $e');
    }
    
    // Clear tokens and user data
    await TokenService.deleteTokens();
    
    // Clear user data from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);
    
    // Reset state
    state = AuthState.initial;
  }
  
  /// Update user profile
  Future<bool> updateProfile({
    required String name,
    required String email,
  }) async {
    if (!state.isAuthenticated || state.user == null) {
      state = AuthState.withError('Not authenticated');
      return false;
    }
    
    // Set loading state but keep authentication status and user data
    state = state.copyWith(isLoading: true);
    
    try {
      final response = await _httpClient.patch(
        '$_baseUrl/users/${state.user!.id}',
        data: {
          'name': name,
          'email': email,
        },
        options: await _getAuthOptions(),
      );
      
      if (response.statusCode == 200) {
        // Create updated user
        final updatedUser = User(
          id: state.user!.id,
          name: name,
          email: email,
          displayName: name,
          role: state.user!.role,
        );
        
        // Save updated user data to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userDataKey, json.encode(updatedUser.toJson()));
        
        // Update state
        state = state.copyWith(
          isLoading: false,
          user: updatedUser,
        );
        
        return true;
      } else {
        // Set error but keep authentication status and user data
        state = state.copyWith(
          isLoading: false,
          errorMessage: response.data['message'] ?? 'Failed to update profile',
        );
        
        return false;
      }
    } catch (e) {
      _logger.e('Update profile error: $e');
      
      // Set error but keep authentication status and user data
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Network error. Please check your connection.',
      );
      
      return false;
    }
  }
  
  /// Check if user has admin privileges
  bool get isAdmin => state.user?.role == 'admin';
  
  /// Get all users (admin only)
  Future<List<User>> getAllUsers() async {
    if (!isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final response = await _httpClient.get(
        '$_baseUrl/users',
        options: await _getAuthOptions(),
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> usersData = response.data;
        return usersData.map((userData) => User.fromJson(userData)).toList();
      } else {
        throw Exception('Failed to fetch users');
      }
    } catch (e) {
      _logger.e('Get all users error: $e');
      throw Exception('Error fetching users: $e');
    }
  }
  
  /// Update a user's role (admin only)
  Future<void> updateUserRole(String userId, String role) async {
    if (!isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final response = await _httpClient.patch(
        '$_baseUrl/users/$userId/role',
        data: {'role': role},
        options: await _getAuthOptions(),
      );
      
      if (response.statusCode != 200) {
        throw Exception(response.data['message'] ?? 'Failed to update user role');
      }
    } catch (e) {
      _logger.e('Update user role error: $e');
      throw Exception('Error updating user role: $e');
    }
  }
  
  /// Delete a user (admin only)
  Future<void> deleteUser(String userId) async {
    if (!isAdmin) {
      throw Exception('Unauthorized access');
    }
    
    try {
      final response = await _httpClient.delete(
        '$_baseUrl/users/$userId',
        options: await _getAuthOptions(),
      );
      
      if (response.statusCode != 200) {
        throw Exception(response.data['message'] ?? 'Failed to delete user');
      }
    } catch (e) {
      _logger.e('Delete user error: $e');
      throw Exception('Error deleting user: $e');
    }
  }
  
  // Method to update user state from external auth providers
  Future<void> updateUserState(Map<String, dynamic> userData) async {
    try {
      if (userData.isEmpty) {
        throw Exception('User data is empty');
      }

      final user = User.fromJson(userData);
      
      state = state.copyWith(
        isAuthenticated: true,
        user: user,
        isLoading: false,
        errorMessage: null,
      );
      
      _logger.i('User state updated: ${user.email}');
    } catch (e) {
      _logger.e('Error updating user state: $e');
      state = state.copyWith(
        errorMessage: 'Failed to update user data',
        isLoading: false,
      );
      throw Exception('Failed to update user state: $e');
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
}