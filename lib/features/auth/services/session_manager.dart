import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState, User;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import 'package:zemen/features/auth/services/auth_state.dart';
import 'package:zemen/features/auth/services/identity_provider.dart';
import 'package:zemen/features/auth/services/supabase_auth_provider.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/profile/data/models/user.dart' as model;

class AuthFailure implements Exception {
  final String code;
  final String message;

  const AuthFailure(this.code, this.message);

  @override
  String toString() => message;

  static AuthFailure fromSupabase(Object e) {
    if (e is AuthException) {
      return AuthFailure(e.statusCode ?? 'auth_error', e.message);
    }
    return AuthFailure('error', e.toString());
  }
}

class SessionManager extends StateNotifier<AuthState> {
  SessionManager({
    IdentityProvider? identityProvider,
    AuthApiService? authApiService,
  }) : _identityProvider = identityProvider ?? SupabaseAuthProvider(),
       _authApiService = authApiService ?? AuthApiService(),
       super(AuthState.loading) {
    _initSupabaseListener();
  }

  final ModuleLogger _logger = AppLogger.getModuleLogger('SessionManager');
  final IdentityProvider _identityProvider;
  final AuthApiService _authApiService;
  final _client = Supabase.instance.client;

  static const String _userDataKey = 'user_data';
  static const String _registrationFeeSkippedPrefix =
      'registration_fee_skipped_';

  bool _requiresRegistrationFee(model.User user) =>
      user.role.toLowerCase() == 'buyer';

  String _registrationFeeSkippedKey(String userId) =>
      '$_registrationFeeSkippedPrefix$userId';

  Future<bool> _hasSkippedRegistrationFee(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_registrationFeeSkippedKey(userId)) ?? false;
  }

  void _initSupabaseListener() {
    try {
      _client.auth.onAuthStateChange.listen((data) async {
        final event = data.event;
        final session = data.session;

        if (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.tokenRefreshed) {
          if (session != null) {
            await _handleSignIn(session, forceRefresh: true);
          }
        } else if (event == AuthChangeEvent.signedOut) {
          await _handleSignOut();
        } else if (event == AuthChangeEvent.initialSession) {
          if (session != null) {
            await _handleSignIn(session, forceRefresh: true);
          } else {
            state = AuthState.initial;
          }
        }
      }, onError: (e) {
        _logger.e('Supabase auth listener error: $e');
        state = AuthState.initial; // Fallback to initial state on error
      });

      // Safety timeout: If no initial session event is received within 7 seconds, 
      // assume no session and transition out of loading state.
      Future.delayed(const Duration(seconds: 7), () {
        if (state.isLoading) {
          _logger.w('Initial session timeout - forcing initial state');
          state = AuthState.initial;
        }
      });
    } catch (e) {
      _logger.e('Failed to initialize Supabase listener: $e');
      state = AuthState.initial;
    }
  }

  Future<void> _handleSignIn(Session session, {bool forceRefresh = false}) async {
    try {
      model.User profile;
      try {
        // If it's a new sign in, wait a bit for triggers to finish
        if (forceRefresh) {
          await Future.delayed(const Duration(milliseconds: 500));
        }
        profile = await _authApiService.fetchProfile(session.user.id, forceRefresh);
      } catch (e) {
        _logger.e('Error fetching profile, using fallback: $e');
        // Create a fallback user object from session metadata
        profile = model.User(
          id: session.user.id,
          email: session.user.email ?? '',
          name:
              session.user.userMetadata?['full_name']?.toString() ??
              session.user.userMetadata?['name']?.toString() ??
              'User',
          displayName:
              session.user.userMetadata?['full_name']?.toString() ??
              session.user.userMetadata?['name']?.toString() ??
              'User',
          role: 'buyer',
          registrationFeePaid: false,
        );
      }

      await _persistUser(profile);

      final skippedFee = await _hasSkippedRegistrationFee(profile.id);
      final pendingFee =
          _requiresRegistrationFee(profile) &&
          !profile.registrationFeePaid &&
          !skippedFee;

      state = AuthState(
        isAuthenticated: true,
        user: profile,
        token: session.accessToken,
        tokenExpiry: DateTime.fromMillisecondsSinceEpoch(
          session.expiresAt! * 1000,
        ),
        pendingRegistrationFee: pendingFee,
      );
    } catch (e) {
      _logger.e('Error handling sign in: $e');
      state = AuthState.error('Authentication failed: $e');
    }
  }

  Future<void> _handleSignOut() async {
    await _clearLocalData();
    state = AuthState.initial;
  }

  Future<void> _persistUser(model.User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(user.toJson()));
  }

  Future<void> _clearLocalData() async {
    await TokenStorage.deleteTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);
    await AppDatabase.instance.clearAllUserData();
    await LocalPersistenceManager.instance.clearAllCache();
    await ImageCacheManager.instance.clearCache();
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.withLoading();
    try {
      final session = await _authApiService.login(
        email: email,
        password: password,
      );

      await _persistUser(session.user);

      final skippedFee = await _hasSkippedRegistrationFee(session.user.id);
      final pendingFee =
          _requiresRegistrationFee(session.user) &&
          !session.user.registrationFeePaid &&
          !skippedFee;

      state = AuthState(
        isAuthenticated: true,
        user: session.user,
        token: session.accessToken,
        pendingRegistrationFee: pendingFee,
      );
      _logEvent('login', {'method': 'email', 'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error(failure.message);
      _logEvent('login', {
        'method': 'email',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String role = 'buyer',
    String? businessCategory,
  }) async {
    state = state.withLoading();
    try {
      await _authApiService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        businessCategory: businessCategory,
      );
      state = state.update(const AuthStateUpdate(isNewUser: true));
      _logEvent('sign_up', {'method': 'email', 'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error(failure.message);
      return false;
    }
  }

  Future<bool> logout({bool localOnly = false}) async {
    try {
      if (!localOnly) {
        await _client.auth.signOut();
      } else {
        await _handleSignOut();
      }
      return true;
    } catch (e) {
      _logger.e('Logout error: $e');
      return false;
    }
  }

  /// Sign in with phone number via OTP (SMS)
  Future<bool> signInWithPhone(String phoneNumber) async {
    state = state.withLoading();
    try {
      await _authApiService.signInWithPhone(phoneNumber);
      _logEvent('phone_signin_requested', {'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error(failure.message);
      _logEvent('phone_signin_requested', {
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  /// Verify OTP from SMS to complete phone sign-in
  Future<bool> verifyPhoneOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    state = state.withLoading();
    try {
      await _authApiService.verifyPhoneOtp(
        phoneNumber: phoneNumber,
        otp: otp,
      );
      _logEvent('phone_signin_verified', {'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error(failure.message);
      _logEvent('phone_signin_verified', {
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }


  void _logEvent(String name, Map<String, dynamic> params) {
    AnalyticsService.instance.logEvent(name, parameters: params);
  }

  Future<void> skipRegistrationFee() async {
    final user = state.user;
    if (user != null) {
      await (await SharedPreferences.getInstance()).setBool(
        _registrationFeeSkippedKey(user.id),
        true,
      );
      state = state.update(
        const AuthStateUpdate(pendingRegistrationFee: false),
      );
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.withLoading();
    try {
      await _identityProvider.signInWithGoogle();
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    state = state.withLoading();
    try {
      await _identityProvider.signInWithApple();
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  // Missing Methods for Compatibility
  Future<bool> updateProfile({
    String? name,
    String? email,
    String? photoUrl,
    String? businessName,
    String? businessCategory,
    String? businessDescription,
    String? website,
    Map<String, dynamic>? businessAddress,
    Map<String, dynamic>? socialMedia,
    List<String>? specialties,
  }) async {
    try {
      final user = state.user;
      if (user == null) return false;

      final Map<String, dynamic> updates = {};
      if (name != null) updates['name'] = name;
      if (email != null) updates['email'] = email;
      if (photoUrl != null) updates['photo_url'] = photoUrl;

      if (user.isSeller) {
        final Map<String, dynamic> sellerProfile = Map<String, dynamic>.from(
          user.sellerProfile ?? {},
        );
        if (businessName != null) {
          sellerProfile['businessName'] = businessName;
        }
        if (businessCategory != null) {
          sellerProfile['businessCategory'] = businessCategory;
        }
        if (businessDescription != null) {
          sellerProfile['businessDescription'] = businessDescription;
        }
        if (website != null) {
          sellerProfile['website'] = website;
        }
        if (businessAddress != null) {
          sellerProfile['businessAddress'] = businessAddress;
        }
        if (socialMedia != null) {
          sellerProfile['socialMedia'] = socialMedia;
        }
        if (specialties != null) {
          sellerProfile['specialties'] = specialties;
        }
        updates['seller_profile'] = sellerProfile;
      }

      await _authApiService.updateProfile(updates);
      final updatedUser = await _authApiService.fetchProfile(user.id);
      await _persistUser(updatedUser);
      state = state.update(AuthStateUpdate(user: updatedUser));
      return true;
    } catch (e) {
      _logger.e('Update profile error: $e');
      return false;
    }
  }

  Future<String> uploadProfilePicture(dynamic file) async {
    try {
      String path;
      if (file is XFile) {
        path = file.path;
      } else if (file is File) {
        path = file.path;
      } else if (file is String) {
        path = file;
      } else {
        throw Exception('Unsupported file type');
      }

      final url = await _authApiService.uploadProfilePicture(path);
      if (state.user != null) {
        final updatedUser = await _authApiService.fetchProfile(state.user!.id);
        await _persistUser(updatedUser);
        state = state.update(AuthStateUpdate(user: updatedUser));
      }
      return url;
    } catch (e) {
      _logger.e('Upload profile picture error: $e');
      rethrow;
    }
  }

  Future<List<model.User>> getAllUsers() async {
    return await _authApiService.getAllUsers();
  }

  Future<void> updateUserRole(String userId, String role) async {
    await _authApiService.updateUserRole(userId, role);
  }

  Future<void> deleteUser(String userId) async {
    await _authApiService.deleteUser(userId);
  }

  Future<bool> markRegistrationFeePaid({
    String? userId,
    String? paymentMethod,
    String? transactionId,
  }) async {
    final id = userId ?? state.user?.id;
    if (id == null) return false;

    try {
      await _authApiService.markRegistrationFeePaid(
        id,
        paymentMethod: paymentMethod,
        transactionId: transactionId,
      );
      final updatedUser = await _authApiService.fetchProfile(id, true);
      await _persistUser(updatedUser);
      if (state.user?.id == id) {
        state = state.update(
          AuthStateUpdate(user: updatedUser, pendingRegistrationFee: false),
        );
      }
      return true;
    } catch (e) {
      _logger.e('Mark registration fee paid error: $e');
      return false;
    }
  }

  Future<bool> continueWithoutRegistrationFee() async {
    try {
      await skipRegistrationFee();
      return true;
    } catch (e) {
      _logger.e('Continue without registration fee error: $e');
      return false;
    }
  }

  Future<bool> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
  }) async {
    state = state.withLoading();
    try {
      await _authApiService.registerSeller(
        name: name,
        email: email,
        password: password,
        sellerProfile: sellerProfile,
      );
      state = state.update(const AuthStateUpdate(isNewUser: true));
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error(failure.message);
      return false;
    }
  }

  Future<bool> refreshToken() async {
    try {
      final response = await _client.auth.refreshSession();
      return response.session != null;
    } catch (e) {
      _logger.e('Token refresh error: $e');
      return false;
    }
  }

  bool get restoreComplete => state.status != AuthStatus.loading;
}
