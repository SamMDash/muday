import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart'; // For XFile
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/features/auth/services/auth_state.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/core/services/http/default_http_client.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:zemen/features/auth/services/wrappers/google_sign_in_wrapper.dart';
import 'package:zemen/core/utils/app_logger.dart';

/// Provider for the authentication service
final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((
  ref,
) {
  return AuthService();
});

/// A centralized service for handling user authentication
class AuthService extends StateNotifier<AuthState> {
  final ModuleLogger _logger = AppLogger.getModuleLogger('AuthService');
  final String _baseUrl = ApiConfig.authUrl;
  final String _userDataKey = 'user_data';
  Timer? _autoRefreshTimer;

  // Use the unified HTTP client
  final _httpClient = DefaultHttpClient.instance;

  // Firebase Auth instance for social auth
  final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;

  // Configure Google Sign In with platform-specific settings
  final GoogleSignInWrapper _googleSignInWrapper = GoogleSignInWrapper();

  /// Helper method to safely check if we're on iOS
  static bool _isIOSPlatform() {
    if (kIsWeb) return false;
    try {
      return !kIsWeb && Platform.isIOS;
    } catch (e, stackTrace) {
      AppLogger.error('Platform check (iOS) failed', e, stackTrace);
      return false;
    }
  }

  /// Helper method to safely check if we're on Android
  static bool _isAndroidPlatform() {
    if (kIsWeb) return false;
    try {
      return !kIsWeb && Platform.isAndroid;
    } catch (e, stackTrace) {
      AppLogger.error('Platform check (Android) failed', e, stackTrace);
      return false;
    }
  }

  AuthService() : super(AuthState.initial) {
    // Initialize authentication state
    _initFromStorage();
  }

  bool _requiresRegistrationFee(User user) =>
      user.role.toLowerCase() == 'buyer';

  /// Initialize the authentication state from local storage
  Future<void> _initFromStorage() async {
    state = AuthState.loading;

    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString(_userDataKey);
      final accessToken = await TokenStorage.getAccessToken();
      final tokenExpiry = await TokenStorage.getStoredTokenExpiry();

      if (accessToken == null) {
        await _clearLocalSession();
        state = AuthState.initial;
        return;
      }

      if (userDataString != null) {
        final userData = json.decode(userDataString);
        final cachedUser = User.fromJson(userData);
        state = AuthState(
          isLoading: true,
          isAuthenticated: true,
          user: cachedUser,
          tokenExpiry: tokenExpiry,
          pendingRegistrationFee:
              _requiresRegistrationFee(cachedUser) &&
              !cachedUser.registrationFeePaid,
        );
      }

      if (await TokenStorage.isTokenExpired()) {
        final refreshed = await refreshToken();
        if (!refreshed) {
          await _clearLocalSession();
          state = AuthState.error('Session expired. Please sign in again.');
          return;
        }
      }

      final verifiedToken = await TokenStorage.getAccessToken();
      if (verifiedToken == null) {
        state = state.update(
          AuthStateUpdate(
            isLoading: false,
            isAuthenticated: state.user != null,
          ),
        );
        return;
      }

      await _fetchUserProfile(verifiedToken);
    } catch (e) {
      _logger.e('Error initializing auth state: $e');
      state = state.update(
        AuthStateUpdate(
          isLoading: false,
          isAuthenticated: state.user != null,
          errorMessage: 'Session verification failed. Retrying in background.',
        ),
      );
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
          await _clearLocalSession();
          state = AuthState.initial;
          return;
        }
      }

      // Get the token and fetch user profile
      final token = await TokenStorage.getAccessToken();
      if (token != null) {
        await _fetchUserProfile(token);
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
        final user = User.fromJson(Map<String, dynamic>.from(userData));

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
          token: token,
          pendingRegistrationFee:
              _requiresRegistrationFee(user) && !user.registrationFeePaid,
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
        state = state.update(
          AuthStateUpdate(
            isLoading: false,
            errorMessage: 'Profile sync failed. Retrying in background.',
          ),
        );
      }
    } catch (e) {
      _logger.e('Error fetching user profile: $e');
      _logAnalyticsEvent('profile_fetch_error', {'error': e.toString()});
      // Don't log out automatically on network errors
    }
  }

  Future<void> _persistUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(user.toJson()));
  }

  Future<void> _clearLocalSession() async {
    await TokenStorage.deleteTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);
  }

  /// Setup automatic token refresh before it expires
  void _setupAutoRefresh() {
    // Cancel existing timer
    _autoRefreshTimer?.cancel();

    // Schedule refresh 5 minutes before expiry
    if (state.tokenExpiry != null) {
      final refreshTime =
          state.secondsUntilExpiry - 5 * 60; // 5 minutes before expiry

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
    String? businessCategory, // Add business category for sellers
  }) async {
    state = AuthState.loading;

    try {
      final requestData = {
        'name': name,
        'email': email,
        'password': password,
        'role': role, // Pass the role to the backend
      };

      // Add business category if provided (for sellers)
      if (businessCategory != null) {
        requestData['businessCategory'] = businessCategory;
      }

      final response = await _httpClient.post(
        '$_baseUrl/register',
        data: requestData,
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
        state = AuthState.error(errorMsg);
        _logAnalyticsEvent('sign_up', {
          'method': 'email',
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMsg,
        });
        return false;
      }
    } catch (e) {
      _logger.e('Registration error: $e');
      state = AuthState.error('Network error. Please check your connection.');
      _logAnalyticsEvent('sign_up', {
        'method': 'email',
        'success': 'false', // Changed from boolean false to string 'false'
        'error': 'network_error',
      });
      return false;
    }
  }

  /// Register a seller with complete business profile
  /// Register a new seller with business profile and images
  Future<bool> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
    List<XFile>? businessImages,
  }) async {
    state = AuthState.loading;

    try {
      _logger.i('Starting seller registration for: $email');

      // Create form data for multipart upload
      final formData = FormData();

      // Add basic user info
      formData.fields.add(MapEntry('name', name));
      formData.fields.add(MapEntry('email', email));
      formData.fields.add(MapEntry('password', password));
      formData.fields.add(MapEntry('role', 'seller'));

      // Add seller profile data as JSON string
      formData.fields.add(
        MapEntry('sellerProfile', json.encode(sellerProfile)),
      );

      // Add business images if provided
      if (businessImages != null && businessImages.isNotEmpty) {
        _logger.i('Adding ${businessImages.length} business images');
        for (var i = 0; i < businessImages.length; i++) {
          final image = businessImages[i];
          try {
            // Use fromBytes for cross-platform compatibility (works on web, mobile, desktop)
            final bytes = await image.readAsBytes();
            final fileName =
                image.name.isNotEmpty ? image.name : 'business_image_$i.jpg';
            final file = MultipartFile.fromBytes(bytes, filename: fileName);
            formData.files.add(MapEntry('businessImages', file));
            _logger.d('Added image: $fileName (${bytes.length} bytes)');
          } catch (e) {
            _logger.e('Error reading image $i: $e');
            // Continue with other images even if one fails
          }
        }
      }

      _logger.i('Sending registration request to: $_baseUrl/register');

      final response = await _httpClient.post(
        '$_baseUrl/register',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      _logger.i('Response status: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        _logger.i('Registration successful');
        await _handleAuthResponse(response.data);
        _logAnalyticsEvent('sign_up', {
          'method': 'seller_registration',
          'success': 'true',
          'role': 'seller',
          'business_category': sellerProfile['businessCategory'],
        });
        return true;
      } else {
        final errorMsg = response.data['message'] ?? 'Registration failed';
        _logger.w(
          'Registration failed: $errorMsg (Status: ${response.statusCode})',
        );
        state = AuthState.error(errorMsg);
        _logAnalyticsEvent('sign_up', {
          'method': 'seller_registration',
          'success': 'false',
          'error': errorMsg,
        });
        return false;
      }
    } on DioException catch (e) {
      _logger.e(
        'Dio error during seller registration: ${e.type} - ${e.message}',
      );

      String errorMessage = 'Network error. Please check your connection.';

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timeout. Please try again.';
      } else if (e.type == DioExceptionType.badResponse) {
        final responseData = e.response?.data;
        if (responseData != null && responseData is Map) {
          errorMessage = responseData['message'] ?? errorMessage;
        }
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage =
            'Cannot connect to server. Please check if the server is running.';
      }

      state = AuthState.error(errorMessage);
      _logAnalyticsEvent('sign_up', {
        'method': 'seller_registration',
        'success': 'false',
        'error': e.type.toString(),
      });
      return false;
    } catch (e, stackTrace) {
      _logger.e(
        'Unexpected seller registration error: $e',
        error: e,
        stackTrace: stackTrace,
      );
      state = AuthState.error(
        'An unexpected error occurred. Please try again.',
      );
      _logAnalyticsEvent('sign_up', {
        'method': 'seller_registration',
        'success': 'false',
        'error': 'unexpected_error',
      });
      return false;
    }
  }

  /// Login with email and password
  Future<bool> login({required String email, required String password}) async {
    state = AuthState.loading;

    try {
      final response = await _httpClient.post(
        '$_baseUrl/login',
        data: {'email': email, 'password': password},
      );

      if (response.statusCode == 200) {
        await _handleAuthResponse(response.data);
        _logAnalyticsEvent('login', {
          'method': 'email',
          'success': 'true', // Changed from boolean true to string 'true'
        });
        // Return true regardless of fee status - fee payment will be handled separately
        return true;
      } else {
        // Handle specific status codes with better error messages
        String errorMsg;
        if (response.statusCode == 500) {
          _logger.e('Server error during login: ${response.data}');
          errorMsg =
              'Server error occurred. Please try again later or contact support.';
        } else if (response.statusCode == 401 || response.statusCode == 403) {
          errorMsg = response.data['message'] ?? 'Invalid email or password';
        } else {
          errorMsg =
              response.data['message'] ?? 'Login failed. Please try again.';
        }

        state = AuthState.error(errorMsg);
        _logAnalyticsEvent('login', {
          'method': 'email',
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMsg,
          'status_code': response.statusCode,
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
          errorMessage =
              'Connection timeout. Please check your internet connection.';
        } else if (e.response != null) {
          // Log the full response for debugging
          _logger.e(
            'Login server response: ${e.response?.statusCode} - ${e.response?.data}',
          );

          if (e.response?.statusCode == 500) {
            errorMessage = 'Server error occurred. Please try again later.';
          }
        }
      } else {
        _logger.e('Login error: $e');
      }

      state = AuthState.error(errorMessage);
      _logAnalyticsEvent('login', {
        'method': 'email',
        'success': 'false', // Changed from boolean false to string 'false'
        'error': errorMessage,
      });
      return false;
    }
  }

  /// Check if email exists in the system
  Future<bool> checkEmailExists(String email) async {
    try {
      _logger.d('Checking email existence for: $email');
      _logger.d('Calling endpoint: $_baseUrl/check-email');

      final response = await _httpClient.post(
        '$_baseUrl/check-email',
        data: {'email': email},
      );

      _logger.d('Email check response status: ${response.statusCode}');
      _logger.d('Email check response data: ${response.data}');

      if (response.statusCode == 200) {
        final exists = response.data['exists'] ?? false;
        _logger.d('Email exists result: $exists');
        return exists;
      }

      _logger.w('Email check failed with status: ${response.statusCode}');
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
      state = AuthState.error('Invalid response: missing access token');
      return;
    }

    // Save tokens
    await TokenStorage.saveAccessToken(accessToken);
    if (refreshToken != null) {
      await TokenStorage.saveRefreshToken(refreshToken);
    }

    // Create user object with registration fee status
    final user = User(
      id: data['_id'] ?? data['id'],
      name: data['name'],
      email: data['email'],
      displayName: data['name'],
      role: data['role'] ?? 'buyer',
      registrationFeePaid: data['registrationFeePaid'] as bool? ?? false,
    );

    final normalizedUser =
        _requiresRegistrationFee(user)
            ? user
            : User(
              id: user.id,
              name: user.name,
              email: user.email,
              displayName: user.displayName,
              role: user.role,
              photoUrl: user.photoUrl,
              sellerProfile: user.sellerProfile,
              registrationFeePaid: true,
            );

    // Save user data to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(normalizedUser.toJson()));

    // Get token expiry
    final tokenExpiry =
        TokenStorage.getTokenExpiry(accessToken) ??
        DateTime.now().add(const Duration(minutes: 15));

    // Check if registration fee is pending
    final pendingFee =
        _requiresRegistrationFee(normalizedUser) &&
        !normalizedUser.registrationFeePaid;

    // Update state - if fee is pending, don't set isAuthenticated to true yet
    state = AuthState(
      isAuthenticated: !pendingFee,
      user: normalizedUser,
      tokenExpiry: tokenExpiry,
      pendingRegistrationFee: pendingFee,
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
        await TokenStorage.markRefreshFailure();
        return false;
      }

      // Check if we can attempt a refresh (rate limiting)
      if (!await TokenStorage.canAttemptTokenRefresh()) {
        _logger.w('Token refresh rate limited');
        _logAnalyticsEvent('token_refresh', {
          'success': 'false', // Changed from boolean false to string 'false'
          'error': 'rate_limited',
        });
        return false;
      }

      // Don't refresh if we're already refreshing (debounce)
      if (state.isLoading) {
        _logger.d('Token refresh already in progress, skipping');
        return true;
      }

      // Update state to indicate refresh is in progress, but keep current auth state
      state = state.withLoading();

      try {
        final response = await _httpClient.post(
          '$_baseUrl/refresh',
          data: {'refreshToken': refreshToken},
        );

        if (response.statusCode == 200) {
          // Get new tokens
          final accessToken =
              response.data['accessToken'] ?? response.data['token'];
          final newRefreshToken = response.data['refreshToken'];

          if (accessToken == null) {
            _logger.e('Invalid refresh response: missing access token');
            state = state.withLoading(false);
            _logAnalyticsEvent('token_refresh', {
              'success':
                  'false', // Changed from boolean false to string 'false'
              'error': 'missing_token',
            });
            return false;
          }

          // Save new tokens
          await TokenStorage.saveAccessToken(accessToken);
          if (newRefreshToken != null) {
            await TokenStorage.saveRefreshToken(newRefreshToken);
          }
          await TokenStorage.markRefreshSuccess();

          // Update token expiry in state
          final tokenExpiry =
              TokenStorage.getTokenExpiry(accessToken) ??
              DateTime.now().add(const Duration(minutes: 15));

          // Update state but keep user data
          state = state.update(
            AuthStateUpdate(
              isAuthenticated: true,
              tokenExpiry: tokenExpiry,
              token: accessToken,
              isLoading: false,
              // Clear any previous error messages since refresh succeeded
              errorMessage: null,
            ),
          );

          // Setup token refresh
          _setupAutoRefresh();

          _logAnalyticsEvent('token_refresh', {
            'success': 'true',
          }); // Changed from boolean true to string 'true'
          return true;
        } else {
          _logger.w('Token refresh failed: ${response.statusCode}');
          await TokenStorage.markRefreshFailure();
          final errorMsg = response.data['message'] ?? 'Token refresh failed';
          await _clearLocalSession();
          state = AuthState.error('Session expired. Please sign in again.');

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
            'status_code': statusCode,
          });
          return false;
        }
      } catch (e) {
        _logger.e('Network error refreshing token: $e');
        await TokenStorage.markRefreshFailure();
        state = state.update(
          AuthStateUpdate(
            isLoading: false,
            errorMessage: 'Network error during token refresh',
          ),
        );

        _logAnalyticsEvent('token_refresh', {
          'success': 'false', // Changed from boolean false to string 'false'
          'error': 'network_error',
        });
        return false;
      }
    } catch (e) {
      _logger.e('Error refreshing token: $e');
      await TokenStorage.markRefreshFailure();
      state = state.withLoading(false);

      _logAnalyticsEvent('token_refresh', {
        'success': 'false', // Changed from boolean false to string 'false'
        'error': e.toString(),
      });
      return false;
    }
  }

  /// Log out the current user
  Future<void> logout() async {
    // Cancel refresh timer
    _autoRefreshTimer?.cancel();

    try {
      await _googleSignInWrapper.signOut();
    } catch (e) {
      _logger.w('Error signing out Google session: $e');
    }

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

    await _clearLocalSession();

    // Reset state
    state = AuthState.initial;

    // Log analytics event
    _logAnalyticsEvent('logout', {'reason': 'user_initiated'});
  }

  /// Mark registration fee as paid and update user state
  Future<bool> markRegistrationFeePaid() async {
    try {
      final currentUser = state.user;
      if (currentUser == null) {
        state = AuthState.error('No user logged in');
        return false;
      }

      // Update the user object with paid status
      final updatedUser = User(
        id: currentUser.id,
        name: currentUser.name,
        email: currentUser.email,
        displayName: currentUser.displayName,
        role: currentUser.role,
        photoUrl: currentUser.photoUrl,
        sellerProfile: currentUser.sellerProfile,
        registrationFeePaid: true,
      );

      // Save updated user data to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userDataKey, json.encode(updatedUser.toJson()));

      // Update state - now fully authenticated
      state = AuthState(
        isAuthenticated: true,
        user: updatedUser,
        tokenExpiry: state.tokenExpiry,
        token: state.token,
        pendingRegistrationFee: false,
      );

      return true;
    } catch (e) {
      _logger.e('Error marking registration fee as paid: $e');
      state = AuthState.error('Failed to update payment status');
      return false;
    }
  }

  /// Check if user has pending registration fee
  bool get hasPendingRegistrationFee => state.pendingRegistrationFee;

  /// Check if user has paid registration fee
  bool get hasRegistrationFeePaid => state.user?.registrationFeePaid ?? false;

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
  }

  /// Get all users (admin only)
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
  }

  /// Update a user's role (admin only)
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
        throw Exception(
          response.data['message'] ?? 'Failed to update user role',
        );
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

      state = state.withAuth(
        user: user,
        token: '', // Token should be set separately
      );

      _logger.i('User state updated: ${user.email}');
    } catch (e) {
      _logger.e('Error updating user state: $e');
      state = state.update(
        AuthStateUpdate(
          errorMessage: 'Failed to update user data',
          isLoading: false,
        ),
      );
      throw Exception('Failed to update user state: $e');
    }
  }

  /// Update user profile
  Future<bool> updateProfile({
    String? name,
    String? email,
    String? photoUrl,
    // Seller-specific fields
    String? businessName,
    String? businessCategory,
    String? businessDescription,
    String? website,
    Map<String, dynamic>? businessAddress,
    Map<String, dynamic>? socialMedia,
    List<String>? specialties,
    Map<String, dynamic>? businessHours,
  }) async {
    try {
      _logger.d('Updating user profile');

      final token = await TokenStorage.getAccessToken();
      if (token == null) {
        throw Exception('No authentication token available');
      }

      final userId = state.user?.id;
      if (userId == null) {
        throw Exception('No user ID available');
      }

      final updateData = <String, dynamic>{};

      // Basic fields
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (photoUrl != null) updateData['photoUrl'] = photoUrl;

      // Seller-specific fields
      if (businessName != null) updateData['businessName'] = businessName;
      if (businessCategory != null) {
        updateData['businessCategory'] = businessCategory;
      }
      if (businessDescription != null) {
        updateData['businessDescription'] = businessDescription;
      }
      if (website != null) {
        updateData['website'] = website;
      }
      if (businessAddress != null) {
        updateData['businessAddress'] = businessAddress;
      }
      if (socialMedia != null) updateData['socialMedia'] = socialMedia;
      if (specialties != null) updateData['specialties'] = specialties;
      if (businessHours != null) updateData['businessHours'] = businessHours;

      final response = await _httpClient.patch(
        '${ApiConfig.apiUrl}/users/$userId',
        data: updateData,
        options: await _getAuthOptions(),
      );

      if (response.statusCode == 200) {
        final userData = response.data['user'];
        final updatedUser = User.fromJson(
          Map<String, dynamic>.from(userData as Map),
        );

        await _persistUser(updatedUser);

        // Update local state
        state = state.withAuth(
          user: updatedUser,
          token: state.token ?? '',
          tokenExpiry: state.tokenExpiry,
        );

        _logger.i('Profile updated successfully');
        return true;
      } else {
        throw Exception('Failed to update profile: ${response.statusCode}');
      }
    } catch (e) {
      _logger.e('Profile update error: $e');
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Upload profile picture
  Future<String?> uploadProfilePicture(XFile imageFile) async {
    try {
      _logger.d('Uploading profile picture');

      final token = await TokenStorage.getAccessToken();
      if (token == null) {
        throw Exception('No authentication token available');
      }

      final userId = state.user?.id;
      if (userId == null) {
        throw Exception('No user ID available');
      }

      // Create multipart form data
      final formData = FormData();
      formData.files.add(
        MapEntry(
          'profilePicture',
          await MultipartFile.fromFile(
            imageFile.path,
            filename: imageFile.name,
          ),
        ),
      );

      final response = await _httpClient.post(
        '${ApiConfig.apiUrl}/users/$userId/profile-picture',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'multipart/form-data',
          },
        ),
      );

      if (response.statusCode == 200) {
        final photoUrl = response.data['photoUrl'] as String?;
        final userData = response.data['user'];

        if (userData != null) {
          final updatedUser = User.fromJson(
            Map<String, dynamic>.from(userData as Map),
          );

          await _persistUser(updatedUser);

          // Update local state
          state = state.withAuth(
            user: updatedUser,
            token: state.token ?? '',
            tokenExpiry: state.tokenExpiry,
          );
        }

        _logger.i('Profile picture uploaded successfully');
        return photoUrl;
      } else {
        throw Exception(
          'Failed to upload profile picture: ${response.statusCode}',
        );
      }
    } catch (e) {
      _logger.e('Profile picture upload error: $e');
      throw Exception('Failed to upload profile picture: $e');
    }
  }

  /// Sign in with Google across all platforms
  Future<bool> signInWithGoogle() async {
    try {
      _logger.d('Google sign-in initiated');
      state = AuthState.loading;

      if (kIsWeb) {
        final provider = firebase_auth.GoogleAuthProvider();
        provider.addScope('email');
        provider.setCustomParameters({'prompt': 'select_account'});

        final userCredential = await _firebaseAuth.signInWithPopup(provider);
        final user = userCredential.user;

        if (user == null) {
          state = AuthState.error('Failed to sign in with Google.');
          return false;
        }

        final firebaseIdToken = await user.getIdToken();
        if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
          state = AuthState.error('Failed to retrieve Firebase ID token.');
          return false;
        }

        return await _authenticateWithBackend(
          idToken: firebaseIdToken,
          authProvider: 'google',
          name: user.displayName ?? user.email ?? '',
          email: user.email ?? '',
          photoUrl: user.photoURL,
        );
      }

      // Use our custom wrapper that prevents "Future already completed" errors
      final result = await _googleSignInWrapper.signIn();

      if (!result.success || result.idToken == null) {
        state = AuthState.error(result.errorMessage ?? 'Sign in failed');
        _logAnalyticsEvent('social_login', {
          'provider': 'google',
          'success': 'false',
          'error': result.errorMessage ?? 'unknown_error',
        });
        return false;
      }

      // Authenticate with our backend using the obtained tokens
      return await _authenticateWithBackend(
        idToken: result.idToken!,
        authProvider: 'google',
        name: result.displayName ?? '',
        email: result.email ?? '',
        photoUrl: result.photoUrl,
      );
    } catch (e) {
      _logger.e('Google sign-in error: $e');
      state = AuthState.error('Error signing in with Google');
      _logAnalyticsEvent('social_login', {
        'provider': 'google',
        'success': 'false',
        'error': e.toString(),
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
        state = AuthState.error('ID token is missing');
        return false;
      }

      // Add appropriate headers and timeout - safely handle platform detection for web
      final response = await _httpClient
          .post(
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
                'X-Platform':
                    kIsWeb
                        ? 'web'
                        : (_isAndroidPlatform()
                            ? 'android'
                            : _isIOSPlatform()
                            ? 'ios'
                            : 'other'),
              },
            ),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;

        // Get tokens from response
        final accessToken =
            responseData['accessToken'] ?? responseData['token'];
        final refreshToken = responseData['refreshToken'];

        if (accessToken == null) {
          state = AuthState.error(
            'Invalid social login response: missing access token',
          );
          _logAnalyticsEvent('social_login', {
            'provider': authProvider,
            'success': 'false', // Changed from boolean false to string 'false'
            'error': 'missing_token',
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
          id:
              responseData['user']?['_id'] ??
              responseData['user']?['id'] ??
              responseData['_id'] ??
              responseData['userId'] ??
              'unknown',
          name: responseData['user']?['name'] ?? name,
          email: responseData['user']?['email'] ?? email,
          displayName: responseData['user']?['name'] ?? name,
          role: responseData['user']?['role'] ?? 'buyer',
          photoUrl: responseData['user']?['photoUrl'] ?? photoUrl,
          registrationFeePaid:
              responseData['user']?['registrationFeePaid'] as bool? ?? false,
        );

        final normalizedUser =
            _requiresRegistrationFee(user)
                ? user
                : User(
                  id: user.id,
                  name: user.name,
                  email: user.email,
                  displayName: user.displayName,
                  role: user.role,
                  photoUrl: user.photoUrl,
                  sellerProfile: user.sellerProfile,
                  registrationFeePaid: true,
                );

        // Save user data to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _userDataKey,
          json.encode(normalizedUser.toJson()),
        );

        // Get token expiry
        final tokenExpiry =
            TokenStorage.getTokenExpiry(accessToken) ??
            DateTime.now().add(const Duration(minutes: 15));

        // Update state
        final pendingFee =
            _requiresRegistrationFee(normalizedUser) &&
            !normalizedUser.registrationFeePaid;

        state = AuthState(
          isAuthenticated: !pendingFee,
          user: normalizedUser,
          tokenExpiry: tokenExpiry,
          pendingRegistrationFee: pendingFee,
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
        final errorMessage =
            response.data?['message'] ?? '$authProvider authentication failed';
        state = AuthState.error(errorMessage);

        _logAnalyticsEvent('social_login', {
          'provider': authProvider,
          'success': 'false', // Changed from boolean false to string 'false'
          'error': errorMessage,
          'status_code': response.statusCode,
        });

        return false;
      }
    } catch (e) {
      _logger.e('Backend authentication error: $e');
      state = AuthState.error('Network error during social authentication');

      _logAnalyticsEvent('social_login', {
        'provider': authProvider,
        'success': 'false', // Changed from boolean false to string 'false'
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

      if (kIsWeb) {
        final provider = firebase_auth.OAuthProvider('apple.com');
        provider.addScope('email');
        provider.addScope('name');

        final userCredential = await _firebaseAuth.signInWithPopup(provider);
        final user = userCredential.user;

        if (user == null) {
          state = AuthState.error('Failed to sign in with Apple.');
          return false;
        }

        final firebaseIdToken = await user.getIdToken();
        if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
          state = AuthState.error('Failed to retrieve Firebase ID token.');
          return false;
        }

        return await _authenticateWithBackend(
          idToken: firebaseIdToken,
          authProvider: 'apple',
          name: user.displayName ?? user.email ?? '',
          email: user.email ?? '',
          photoUrl: user.photoURL,
        );
      }

      if (!await SignInWithApple.isAvailable()) {
        state = AuthState.error(
          'Apple sign-in is not available on this device.',
        );
        return false;
      }

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final idToken = appleCredential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        state = AuthState.error('Failed to retrieve Apple ID token.');
        return false;
      }

      final credential = firebase_auth.OAuthProvider('apple.com').credential(
        idToken: idToken,
        accessToken: appleCredential.authorizationCode,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        state = AuthState.error('Failed to sign in with Apple.');
        return false;
      }

      final firebaseIdToken = await user.getIdToken();
      if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
        state = AuthState.error('Failed to retrieve Firebase ID token.');
        return false;
      }

      final displayName = user.displayName ??
          '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'.trim();

      return await _authenticateWithBackend(
        idToken: firebaseIdToken,
        authProvider: 'apple',
        name: displayName.isNotEmpty ? displayName : user.email ?? '',
        email: user.email ?? '',
      );
    } catch (e) {
      _logger.e('Apple sign-in error: $e');
      state = AuthState.error('Error signing in with Apple');
      _logAnalyticsEvent('social_login', {
        'provider': 'apple',
        'success': 'false',
        'error': e.toString(),
      });
      return false;
    }
  }

  /// Log analytics event
  void _logAnalyticsEvent(
    String eventName,
    Map<String, dynamic> parameters,
  ) async {
    try {
      final analytics = await AnalyticsService.getInstance();
      if (eventName.startsWith('login')) {
        analytics.logLogin(
          method: parameters['method'] ?? 'email',
          success:
              parameters['success'] ??
              'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('sign_up')) {
        analytics.logSignUp(
          method: parameters['method'] ?? 'email',
          success:
              parameters['success'] ??
              'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('token_refresh')) {
        analytics.logTokenRefresh(
          success:
              parameters['success'] ??
              'false', // Changed from boolean false to string 'false'
          errorMessage: parameters['error'],
        );
      } else if (eventName.startsWith('logout')) {
        analytics.logLogout(reason: parameters['reason']);
      } else if (eventName.startsWith('social_login')) {
        analytics.logSocialLogin(
          provider: parameters['provider'] ?? 'unknown',
          success:
              parameters['success'] ??
              'false', // Changed from boolean false to string 'false'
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
    } catch (e, stackTrace) {
      AppLogger.error('Error retrieving auth token', e, stackTrace);
      return null;
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
}
