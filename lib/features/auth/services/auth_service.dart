import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, File;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/features/auth/services/auth_state.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/core/services/http/default_http_client.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/features/auth/services/wrappers/google_sign_in_wrapper.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Provider for the authentication service
final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((ref) {
  return AuthService();
});

/// A centralized service for handling user authentication
class AuthService extends StateNotifier<AuthState> {
  final Logger _logger = AppLogger.getModuleLogger('AuthService');
  final String _baseUrl = ApiConfig.authUrl;
  final String _userDataKey = 'user_data';
  Timer? _autoRefreshTimer;

  // Use the unified HTTP client
  final _httpClient = DefaultHttpClient.instance;

  // Firebase Auth instance for social auth

  // Configure Google Sign In with platform-specific settings
  final GoogleSignInWrapper _googleSignInWrapper = GoogleSignInWrapper();

  // Helper method to safely check if we're on iOS
  static bool _isIOSPlatform() {
    if (kIsWeb) return false;
    try {
      return !kIsWeb && Platform.isIOS;
    } catch (e) {
      return false;
    }
  }

  // Helper method to safely check if we're on Android
  static bool _isAndroidPlatform() {
    if (kIsWeb) return false;
    try {
      return !kIsWeb && Platform.isAndroid;
    } catch (e) {
      return false;
    }
  }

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
      final tokenExpiry = await TokenStorage.getStoredTokenExpiry();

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
        final token = await TokenStorage.getAccessToken();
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
      if (await TokenStorage.isTokenExpired()) {
        // Try to refresh the token
        final refreshed = await refreshToken();
        if (!refreshed) {
          // If refresh failed, log out
          await logout();
          return;
        }
      }

      // Get the token and fetch user profile
      final token = await TokenStorage.getAccessToken();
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
        final tokenExpiry = await TokenStorage.getStoredTokenExpiry();

        // Update state
        state = AuthState(
          isAuthenticated: true,
          user: user,
          tokenExpiry: tokenExpiry,
        );

        // Setup token refresh
        _setupAutoRefresh();

        // Log successful profile fetch
        _logAnalyticsEvent('profile_fetched', {'success': 'true'});
      } else {
        // Invalid token
        _logAnalyticsEvent('profile_fetch_failed', {
          'status_code': response.statusCode,
        });
        await logout();
      }
    } catch (e) {
      _logger.e('Error fetching user profile: $e');
      _logAnalyticsEvent('profile_fetch_error', {'error': e.toString()});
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
  Future<Options> _getAuthOptions() async {
    final headers = await TokenStorage.getAuthHeaders();
    return Options(headers: headers);
  }

  /// Register a new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String role = 'buyer', // Add role parameter with default value
  }) async {
    state = AuthState.loading;

    try {
      final response = await _httpClient.post(
        '$_baseUrl/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role, // Pass the role to the backend
        },
      );

      if (response.statusCode == 201) {
        await _handleAuthResponse(response.data);
        _logAnalyticsEvent('sign_up', {
          'method': 'email',
          'success': 'true', // Changed from boolean true to string 'true'
          'role': role, // Log the selected role in analytics
        });
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Registration failed';
        state = AuthState.withError(errorMsg);
        _logAnalyticsEvent('sign_up', {
          'method': 'email',
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMsg
        });
        return false;
      }
    } catch (e) {
      _logger.e('Registration error: $e');
      state = AuthState.withError('Network error. Please check your connection.');
      _logAnalyticsEvent('sign_up', {
        'method': 'email',
        'success': 'false', // Changed from boolean false to string 'false'
        'error': 'network_error'
      });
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
        _logAnalyticsEvent('login', {
          'method': 'email',
          'success': 'true' // Changed from boolean true to string 'true'
        });
        return true;
      } else {
        // Handle specific status codes with better error messages
        String errorMsg;
        if (response.statusCode == 500) {
          _logger.e('Server error during login: ${response.data}');
          errorMsg = 'Server error occurred. Please try again later or contact support.';
        } else if (response.statusCode == 401 || response.statusCode == 403) {
          errorMsg = response.data['message'] ?? 'Invalid email or password';
        } else {
          errorMsg = response.data['message'] ?? 'Login failed. Please try again.';
        }

        state = AuthState.withError(errorMsg);
        _logAnalyticsEvent('login', {
          'method': 'email',
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMsg,
          'status_code': response.statusCode
        });
        return false;
      }
    } catch (e) {
      String errorMessage = 'Network error. Please check your connection.';

      // Provide more specific error messages based on the exception
      if (e is DioException) {
        _logger.e('Login DioException: ${e.type} - ${e.message}');

        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          errorMessage = 'Connection timeout. Please check your internet connection.';
        } else if (e.response != null) {
          // Log the full response for debugging
          _logger.e('Login server response: ${e.response?.statusCode} - ${e.response?.data}');

          if (e.response?.statusCode == 500) {
            errorMessage = 'Server error occurred. Please try again later.';
          }
        }
      } else {
        _logger.e('Login error: $e');
      }

      state = AuthState.withError(errorMessage);
      _logAnalyticsEvent('login', {
        'method': 'email',
        'success': 'false', // Changed from boolean false to string 'false'
        'error': errorMessage
      });
      return false;
    }
  }

  /// Check if email exists in the system
  Future<bool> checkEmailExists(String email) async {
    try {
      final response = await _httpClient.post(
        '$_baseUrl/check-email',
        data: {'email': email},
      );

      if (response.statusCode == 200) {
        return response.data['exists'] ?? false;
      }
      return false;
    } catch (e) {
      _logger.e('Email check error: $e');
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
    await TokenStorage.saveAccessToken(accessToken);
    if (refreshToken != null) {
      await TokenStorage.saveRefreshToken(refreshToken);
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
    final tokenExpiry = TokenStorage.getTokenExpiry(accessToken) ??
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
      final refreshToken = await TokenStorage.getRefreshToken();

      if (refreshToken == null) {
        _logger.w('No refresh token available');
        return false;
      }

      // Check if we can attempt a refresh (rate limiting)
      if (!await TokenStorage.canAttemptTokenRefresh()) {
        _logger.w('Token refresh rate limited');
        _logAnalyticsEvent('token_refresh', {
          'success': 'false', // Changed from boolean false to string 'false'
          'error': 'rate_limited'
        });
        return false;
      }

      // Don't refresh if we're already refreshing (debounce)
      if (state.isLoading) {
        _logger.d('Token refresh already in progress, skipping');
        return true;
      }

      // Update state to indicate refresh is in progress, but keep current auth state
      state = state.copyWith(isLoading: true);

      try {
        final response = await _httpClient.post(
          '$_baseUrl/auth/refresh-token', // Updated endpoint path to include '/auth' prefix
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
            state = state.copyWith(isLoading: false);
            _logAnalyticsEvent('token_refresh', {
              'success': 'false', // Changed from boolean false to string 'false'
              'error': 'missing_token'
            });
            return false;
          }

          // Save new tokens
          await TokenStorage.saveAccessToken(accessToken);
          if (newRefreshToken != null) {
            await TokenStorage.saveRefreshToken(newRefreshToken);
          }

          // Update token expiry in state
          final tokenExpiry = TokenStorage.getTokenExpiry(accessToken) ??
              DateTime.now().add(const Duration(minutes: 15));

          // Update state but keep user data
          state = state.copyWith(
            tokenExpiry: tokenExpiry,
            isLoading: false,
            // Clear any previous error messages since refresh succeeded
            errorMessage: null,
          );

          // Setup token refresh
          _setupAutoRefresh();

          _logAnalyticsEvent('token_refresh', {'success': 'true'}); // Changed from boolean true to string 'true'
          return true;
        } else {
          _logger.w('Token refresh failed: ${response.statusCode}');
          final errorMsg = response.data['message'] ?? 'Token refresh failed';
          state = state.copyWith(
            isLoading: false,
            errorMessage: errorMsg
          );

          // Fixed status code type handling
          int statusCode = 0;
          if (response.statusCode != null) {
            try {
              // Always convert to integer
              statusCode = int.parse(response.statusCode.toString());
            } catch (e) {
              statusCode = 0;
            }
          }

          _logAnalyticsEvent('token_refresh', {
            'success': 'false',
            'error': errorMsg,
            'status_code': statusCode
          });
          return false;
        }
      } catch (e) {
        _logger.e('Network error refreshing token: $e');
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Network error during token refresh'
        );

        _logAnalyticsEvent('token_refresh', {
          'success': 'false', // Changed from boolean false to string 'false'
          'error': 'network_error'
        });
        return false;
      }
    } catch (e) {
      _logger.e('Error refreshing token: $e');
      state = state.copyWith(isLoading: false);

      _logAnalyticsEvent('token_refresh', {
        'success': 'false', // Changed from boolean false to string 'false'
        'error': e.toString()
      });
      return false;
    }
  }

  /// Log out the current user
  Future<void> logout() async {
    // Cancel refresh timer
    _autoRefreshTimer?.cancel();

    // Try to tell the server (but continue even if it fails)
    try {
      final refreshToken = await TokenStorage.getRefreshToken();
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
    await TokenStorage.deleteTokens();

    // Clear user data from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);

    // Reset state
    state = AuthState.initial;

    // Log analytics event
    _logAnalyticsEvent('logout', {'reason': 'user_initiated'});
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

    try {      final response = await _httpClient.patch(
        '${ApiConfig.apiUrl}/users/${state.user!.id}',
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

        _logAnalyticsEvent('profile_updated', {'success': 'true'}); // Changed from boolean true to string 'true'
        return true;
      } else {
        // Set error but keep authentication status and user data
        final errorMsg = response.data['message'] ?? 'Failed to update profile';
        state = state.copyWith(
          isLoading: false,
          errorMessage: errorMsg,
        );

        _logAnalyticsEvent('profile_update_failed', {
          'error': errorMsg,
          'status_code': response.statusCode
        });
        return false;
      }
    } catch (e) {
      _logger.e('Update profile error: $e');

      // Set error but keep authentication status and user data
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Network error. Please check your connection.',
      );

      _logAnalyticsEvent('profile_update_error', {'error': 'network_error'});
      return false;
    }
  }
  /// Check if user has admin privileges
  bool get isAdmin {
    final user = state.user;
    if (user == null) return false;
    return user.role == 'admin';
  }
  
  /// Check if user has admin privileges, with proper loading state handling
  Future<bool> get isAdminAsync async {
    // If still loading, wait a bit and check again
    if (state.isLoading) {
      await Future.delayed(const Duration(milliseconds: 200));
      if (state.isLoading && state.isAuthenticated) {
        await _verifyTokenAndUpdateUser();
      }
    }
    return isAdmin;
  }  /// Get all users (admin only)
  Future<List<User>> getAllUsers() async {
    // Use async admin check for better reliability
    final isUserAdmin = await isAdminAsync;
    if (!isUserAdmin) {
      throw Exception('Unauthorized access');
    }

    try {
      final response = await _httpClient.get(
        '${ApiConfig.apiUrl}/users',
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
  }  /// Update a user's role (admin only)
  Future<void> updateUserRole(String userId, String role) async {
    final isUserAdmin = await isAdminAsync;
    if (!isUserAdmin) {
      throw Exception('Unauthorized access');
    }

    try {
      final url = '${ApiConfig.apiUrl}/users/$userId/role';
      _logger.i('Updating user role - URL: $url, userId: $userId, role: $role');
      
      final response = await _httpClient.patch(
        url,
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
    final isUserAdmin = await isAdminAsync;
    if (!isUserAdmin) {
      throw Exception('Unauthorized access');
    }

    try {
      final response = await _httpClient.delete(
        '${ApiConfig.apiUrl}/users/$userId',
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

  /// Sign in with Google across all platforms
  Future<bool> signInWithGoogle() async {
    try {
      _logger.d('🐛 Google sign-in initiated using safe wrapper');
      state = AuthState.loading;

      // Use our custom wrapper that prevents "Future already completed" errors
      final result = await _googleSignInWrapper.signIn();
      
      if (!result.success || result.idToken == null) {
        state = AuthState.withError(result.errorMessage ?? 'Sign in failed');
        _logAnalyticsEvent('social_login', {
          'provider': 'google',
          'success': 'false',
          'error': result.errorMessage ?? 'unknown_error'
        });
        return false;
      }
      
      // Authenticate with our backend using the obtained tokens
      return await _authenticateWithBackend(
        idToken: result.idToken!,
        authProvider: 'google',
        name: result.displayName ?? '',
        email: result.email ?? '',
        photoUrl: result.photoUrl
      );
    } catch (e) {
      _logger.e('Google sign-in error: $e');
      state = AuthState.withError('Error signing in with Google');
      _logAnalyticsEvent('social_login', {
        'provider': 'google',
        'success': 'false',
        'error': e.toString()
      });
      return false;
    }
  }

  /// Helper method to authenticate with backend after social sign-in
  Future<bool> _authenticateWithBackend({
    required String idToken,
    required String authProvider,
    required String name,
    required String email,
    String? photoUrl,
  }) async {
    try {
      // Add validation and better error handling
      if (idToken.isEmpty) {
        state = AuthState.withError('ID token is missing');
        return false;
      }
      
      // Add appropriate headers and timeout - safely handle platform detection for web
      final response = await _httpClient.post(
        '$_baseUrl/social-login',
        data: {
          'idToken': idToken,
          'provider': authProvider,
          'name': name,
          'email': email,
          'photoUrl': photoUrl,
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'X-Platform': kIsWeb ? 'web' : (_isAndroidPlatform() ? 'android' : _isIOSPlatform() ? 'ios' : 'other'),
          },
        ),
      ).timeout(Duration(seconds: ApiConfig.timeoutSeconds));
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        
        // Get tokens from response
        final accessToken = responseData['accessToken'] ?? responseData['token'];
        final refreshToken = responseData['refreshToken'];
        
        if (accessToken == null) {
          state = AuthState.withError('Invalid social login response: missing access token');
          _logAnalyticsEvent('social_login', {
            'provider': authProvider,
            'success': 'false', // Changed from boolean false to string 'false'
            'error': 'missing_token'
          });
          return false;
        }
        
        // Save tokens using the TokenStorage
        await TokenStorage.saveAccessToken(accessToken);
        if (refreshToken != null) {
          await TokenStorage.saveRefreshToken(refreshToken);
        }
        
        // Create user object
        final user = User(
          id: responseData['user']?['_id'] ?? responseData['user']?['id'] ?? responseData['_id'] ?? responseData['userId'] ?? 'unknown',
          name: responseData['user']?['name'] ?? name,
          email: responseData['user']?['email'] ?? email,
          displayName: responseData['user']?['name'] ?? name,
          role: responseData['user']?['role'] ?? 'buyer',
          photoUrl: responseData['user']?['photoUrl'] ?? photoUrl,
        );
        
        // Save user data to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userDataKey, json.encode(user.toJson()));
        
        // Get token expiry
        final tokenExpiry = TokenStorage.getTokenExpiry(accessToken) ?? 
                           DateTime.now().add(const Duration(minutes: 15));
        
        // Update state
        state = AuthState(
          isAuthenticated: true,
          user: user,
          tokenExpiry: tokenExpiry,
        );
        
        // Setup token refresh
        _setupAutoRefresh();
        
        _logAnalyticsEvent('social_login', {
          'provider': authProvider,
          'success': 'true', // Changed from boolean true to string 'true'
        });
        
        return true;
      } else {
        // Using response.data instead of response.body (Dio uses data, not body)
        final errorMessage = response.data?['message'] ?? '$authProvider authentication failed';
        state = AuthState.withError(errorMessage);
        
        _logAnalyticsEvent('social_login', {
          'provider': authProvider,
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMessage,
          'status_code': response.statusCode
        });
        
        return false;
      }
    } catch (e) {
      _logger.e('Backend authentication error: $e');
      state = AuthState.withError('Network error during social authentication');
      
      _logAnalyticsEvent('social_login', {
        'provider': authProvider,
        'success': 'false', // Changed from boolean false to string 'false'
        'error': e.toString()
      });
      
      return false;
    }
  }

  /// Sign in with Facebook
  Future<bool> signInWithFacebook() async {
    try {
      _logger.d('Facebook sign-in initiated');
      state = AuthState.loading;

      // Request login with Facebook
      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      if (result.status == LoginStatus.success && result.accessToken != null) {
        // Get user data from Facebook
        final userData = await FacebookAuth.instance.getUserData();
        
        final name = userData['name'] ?? '';
        final email = userData['email'] ?? '';
        final photoUrl = userData['picture']?['data']?['url'];

        // Authenticate with backend using Facebook access token
        return await _authenticateWithBackend(
          idToken: result.accessToken!.tokenString,
          authProvider: 'facebook',
          name: name,
          email: email,
          photoUrl: photoUrl,
        );
      } else {
        final errorMessage = result.message ?? 'Facebook sign-in failed';
        state = AuthState.withError(errorMessage);
        _logAnalyticsEvent('social_login', {
          'provider': 'facebook',
          'success': 'false',
          'error': errorMessage,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Facebook sign-in error: $e');
      state = AuthState.withError('Error signing in with Facebook');
      _logAnalyticsEvent('social_login', {
        'provider': 'facebook',
        'success': 'false',
        'error': e.toString(),
      });
      return false;
    }
  }

  /// Sign in with Apple
  Future<bool> signInWithApple() async {
    try {
      _logger.d('Apple sign-in initiated');
      state = AuthState.loading;

      // Check if Apple Sign-In is available
      if (!await SignInWithApple.isAvailable()) {
        state = AuthState.withError('Apple Sign-In is not available on this device');
        return false;
      }

      // Request credential from Apple
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        webAuthenticationOptions: kIsWeb ? WebAuthenticationOptions(
          clientId: 'your.app.bundle.id', // Replace with your actual client ID
          redirectUri: Uri.parse('https://your-domain.com/auth/apple/callback'),
        ) : null,
      );

      if (credential.identityToken != null) {
        // Construct name from Apple's response
        final name = credential.givenName != null && credential.familyName != null
            ? '${credential.givenName} ${credential.familyName}'
            : credential.givenName ?? '';
        
        final email = credential.email ?? '';

        // Authenticate with backend using Apple identity token
        return await _authenticateWithBackend(
          idToken: credential.identityToken!,
          authProvider: 'apple',
          name: name,
          email: email,
        );
      } else {
        state = AuthState.withError('Apple Sign-In failed - no identity token received');
        _logAnalyticsEvent('social_login', {
          'provider': 'apple',
          'success': 'false',
          'error': 'no_identity_token',
        });
        return false;
      }
    } catch (e) {
      _logger.e('Apple sign-in error: $e');
      
      String errorMessage;
      if (e is SignInWithAppleAuthorizationException) {
        switch (e.code) {
          case AuthorizationErrorCode.canceled:
            errorMessage = 'Apple Sign-In was cancelled';
            break;
          case AuthorizationErrorCode.failed:
            errorMessage = 'Apple Sign-In failed';
            break;
          case AuthorizationErrorCode.invalidResponse:
            errorMessage = 'Invalid response from Apple Sign-In';
            break;
          case AuthorizationErrorCode.notHandled:
            errorMessage = 'Apple Sign-In not handled';
            break;
          case AuthorizationErrorCode.unknown:
          default:
            errorMessage = 'Unknown error during Apple Sign-In';
            break;
        }
      } else {
        errorMessage = 'Error signing in with Apple';
      }
      
      state = AuthState.withError(errorMessage);
      _logAnalyticsEvent('social_login', {
        'provider': 'apple',
        'success': 'false',
        'error': e.toString(),
      });
      return false;
    }
  }

  /// Log analytics event
  void _logAnalyticsEvent(String eventName, Map<String, dynamic> parameters) async {
    try {
      final analytics = await AnalyticsService.getInstance();
      if (eventName.startsWith('login')) {
        analytics.logLogin(
          method: parameters['method'] ?? 'email',
          success: parameters['success'] ?? 'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('sign_up')) {
        analytics.logSignUp(
          method: parameters['method'] ?? 'email',
          success: parameters['success'] ?? 'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('token_refresh')) {
        analytics.logTokenRefresh(
          success: parameters['success'] ?? 'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('logout')) {
        analytics.logLogout(
          reason: parameters['reason'],
        );
      } else if (eventName.startsWith('social_login')) {
        analytics.logSocialLogin(
          provider: parameters['provider'] ?? 'unknown',
          success: parameters['success'] ?? 'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else {
        // General events
        analytics.logEvent('auth_$eventName', parameters: parameters);
      }
    } catch (e) {
      // Silently fail if analytics fails
      _logger.d('Analytics error: $e');
    }
  }

  /// Get the authentication token
  Future<String?> getToken() async {
    // Get the current auth state
    final currentUser = state.user;

    if (currentUser == null) {
      return null;
    }

    // In a real implementation, you would fetch the token from secure storage
    // or other persistent storage mechanism
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('auth_token');
    } catch (e) {
      debugPrint('Error retrieving auth token: $e');
      return null;
    }
  }

  /// Upload profile image
  Future<bool> uploadProfileImage(File imageFile) async {
    if (!state.isAuthenticated || state.user == null) {
      state = state.copyWith(errorMessage: 'Not authenticated');
      return false;
    }

    try {
      final fileName = 'profile_${state.user!.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      final formData = FormData.fromMap({
        'profile_image': await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        ),
      });

      final response = await _httpClient.post(
        '$_baseUrl/upload-profile-image',
        data: formData,
        options: await _getAuthOptions(),
      );

      if (response.statusCode == 200) {
        final photoUrl = response.data['photoUrl'];
        
        if (photoUrl != null && state.user != null) {
          // Update user with new photo URL
          final updatedUser = User(
            id: state.user!.id,
            name: state.user!.name,
            email: state.user!.email,
            displayName: state.user!.displayName,
            role: state.user!.role,
            photoUrl: photoUrl,
            isVerified: state.user!.isVerified,
          );

          // Save updated user data
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_userDataKey, json.encode(updatedUser.toJson()));

          // Update state
          state = state.copyWith(user: updatedUser);
        }

        _logAnalyticsEvent('profile_image_uploaded', {'success': 'true'});
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Failed to upload image';
        state = state.copyWith(errorMessage: errorMsg);
        _logAnalyticsEvent('profile_image_uploaded', {
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Upload profile image error: $e');
      state = state.copyWith(errorMessage: 'Failed to upload image. Please try again.');
      _logAnalyticsEvent('profile_image_uploaded', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Delete user account
  Future<bool> deleteAccount() async {
    if (!state.isAuthenticated || state.user == null) {
      state = state.copyWith(errorMessage: 'Not authenticated');
      return false;
    }

    try {
      final response = await _httpClient.delete(
        '${ApiConfig.apiUrl}/users/me',
        options: await _getAuthOptions(),
      );

      if (response.statusCode == 200) {
        // Clear all local data
        await TokenStorage.deleteTokens();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_userDataKey);

        // Reset state
        state = AuthState.initial;

        _logAnalyticsEvent('account_deleted', {'success': 'true'});
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Failed to delete account';
        state = state.copyWith(errorMessage: errorMsg);
        _logAnalyticsEvent('account_deleted', {
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Delete account error: $e');
      state = state.copyWith(errorMessage: 'Network error. Please check your connection.');
      _logAnalyticsEvent('account_deleted', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Change user password
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!state.isAuthenticated || state.user == null) {
      state = state.copyWith(errorMessage: 'Not authenticated');
      return false;
    }

    state = state.copyWith(isLoading: true);

    try {
      final response = await _httpClient.patch(
        '$_baseUrl/change-password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
        options: await _getAuthOptions(),
      );

      if (response.statusCode == 200) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: null,
        );
        
        _logAnalyticsEvent('password_changed', {
          'success': 'true',
        });
        
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Failed to change password';
        state = state.copyWith(
          isLoading: false,
          errorMessage: errorMsg,
        );
        
        _logAnalyticsEvent('password_changed', {
          'success': 'false',
          'error': errorMsg,
        });
        
        return false;
      }
    } catch (e) {
      _logger.e('Change password error: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Network error. Please check your connection.',
      );
      
      _logAnalyticsEvent('password_changed', {
        'success': 'false',
        'error': 'network_error',
      });
      
      return false;
    }
  }

  /// Send email verification to user
  Future<bool> sendEmailVerification(String email) async {
    try {
      final response = await _httpClient.post(
        '$_baseUrl/send-verification',
        data: {'email': email},
      );

      if (response.statusCode == 200) {
        _logAnalyticsEvent('email_verification_sent', {
          'success': 'true',
          'email': email,
        });
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Failed to send verification email';
        state = state.copyWith(errorMessage: errorMsg);
        _logAnalyticsEvent('email_verification_sent', {
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Send email verification error: $e');
      state = state.copyWith(errorMessage: 'Network error. Please check your connection.');
      _logAnalyticsEvent('email_verification_sent', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Resend email verification
  Future<bool> resendVerificationEmail(String email) async {
    try {
      final response = await _httpClient.post(
        '$_baseUrl/resend-verification',
        data: {'email': email},
      );

      if (response.statusCode == 200) {
        _logAnalyticsEvent('email_verification_resent', {
          'success': 'true',
          'email': email,
        });
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Failed to resend verification email';
        state = state.copyWith(errorMessage: errorMsg);
        _logAnalyticsEvent('email_verification_resent', {
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Resend email verification error: $e');
      state = state.copyWith(errorMessage: 'Network error. Please check your connection.');
      _logAnalyticsEvent('email_verification_resent', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Check if user's email is verified
  Future<bool> checkEmailVerification() async {
    if (!state.isAuthenticated) {
      return false;
    }

    try {
      final response = await _httpClient.get(
        '$_baseUrl/verify-status',
        options: await _getAuthOptions(),
      );

      if (response.statusCode == 200) {
        final isVerified = response.data['isVerified'] ?? false;
        
        // Update user state with verification status
        if (state.user != null && isVerified) {
          final updatedUserData = state.user!.toJson();
          updatedUserData['isVerified'] = true;
          
          // Save updated user data
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_userDataKey, json.encode(updatedUserData));
          
          // Update state
          state = state.copyWith(
            user: User.fromJson(updatedUserData),
          );
        }
        
        _logAnalyticsEvent('email_verification_checked', {
          'success': 'true',
          'isVerified': isVerified.toString(),
        });
        
        return isVerified;
      } else {
        _logAnalyticsEvent('email_verification_checked', {
          'success': 'false',
          'error': 'api_error',
        });
        return false;
      }
    } catch (e) {
      _logger.e('Check email verification error: $e');
      _logAnalyticsEvent('email_verification_checked', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Verify email with token (from email link)
  Future<bool> verifyEmailWithToken(String token) async {
    try {
      final response = await _httpClient.post(
        '$_baseUrl/verify-email',
        data: {'token': token},
      );

      if (response.statusCode == 200) {
        // If user is logged in, update their verification status
        if (state.isAuthenticated && state.user != null) {
          final updatedUserData = state.user!.toJson();
          updatedUserData['isVerified'] = true;
          
          // Save updated user data
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_userDataKey, json.encode(updatedUserData));
          
          // Update state
          state = state.copyWith(
            user: User.fromJson(updatedUserData),
          );
        }
        
        _logAnalyticsEvent('email_verified', {
          'success': 'true',
        });
        
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Invalid or expired verification token';
        state = state.copyWith(errorMessage: errorMsg);
        _logAnalyticsEvent('email_verified', {
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Verify email with token error: $e');
      state = state.copyWith(errorMessage: 'Network error. Please check your connection.');
      _logAnalyticsEvent('email_verified', {
        'success': 'false',
        'error': 'network_error',
      });
      return false;
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
}