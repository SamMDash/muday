import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import 'package:zemen/features/auth/services/auth_state.dart';
import 'package:zemen/features/auth/services/firebase_auth_provider.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/profile/data/models/user.dart';

class AuthFailure implements Exception {
  final String code;
  final String message;

  const AuthFailure(this.code, this.message);

  @override
  String toString() => message;

  static AuthFailure fromFirebase(Object e) {
    if (e is firebase_auth.FirebaseAuthException) {
      final message = (e.message ?? '').toLowerCase();
      if (e.code == 'popup-closed-by-user') {
        return const AuthFailure(
          'popup_closed',
          'Google sign-in was canceled.',
        );
      }

      if (e.code == 'network-request-failed') {
        return const AuthFailure(
          'network_error',
          'Network error. Please check your internet connection and try again.',
        );
      }

      if (e.code == 'google-signin-failed' &&
          (message.contains('reauth') || message.contains('account reauth'))) {
        return const AuthFailure(
          'google_reauth_failed',
          'Google could not verify the selected account. Please try again.',
        );
      }

      return AuthFailure(
        e.code,
        e.message ?? 'Authentication failed. Please try again.',
      );
    }

    if (e is Exception && e.toString().contains('popup-closed-by-user')) {
      return const AuthFailure('popup_closed', 'Google sign-in was canceled.');
    }

    return AuthFailure('firebase_error', e.toString());
  }

  static AuthFailure fromBackend(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      final message =
          data is Map<String, dynamic>
              ? (data['message']?.toString() ?? 'Authentication failed.')
              : (e.message ?? 'Authentication failed.');
      return AuthFailure('backend_error', message);
    }
    return AuthFailure('backend_error', e.toString());
  }
}

class SessionManager extends StateNotifier<AuthState> {
  SessionManager({
    FirebaseAuthProvider? identityProvider,
    AuthApiService? authApiService,
  }) : _identityProvider = identityProvider ?? FirebaseAuthProviderImpl(),
       _authApiService = authApiService ?? AuthApiService(),
       super(AuthState.loading) {
    unawaited(_restoreSession());
  }

  final ModuleLogger _logger = AppLogger.getModuleLogger('SessionManager');
  final FirebaseAuthProvider _identityProvider;
  final AuthApiService _authApiService;
  final Completer<void> _restoreCompleter = Completer<void>();

  static const String _userDataKey = 'user_data';
  static const String _registrationFeeSkippedPrefix =
      'registration_fee_skipped_';
  Timer? _autoRefreshTimer;
  Future<bool>? _refreshInFlight;

  bool _requiresRegistrationFee(User user) =>
      user.role.toLowerCase() == 'buyer';

  Future<void> get restoreComplete => _restoreCompleter.future;

  String _registrationFeeSkippedKey(String userId) =>
      '$_registrationFeeSkippedPrefix$userId';

  Future<bool> _hasSkippedRegistrationFee(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_registrationFeeSkippedKey(userId)) ?? false;
  }

  Future<void> _setRegistrationFeeSkipped(String userId, bool skipped) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_registrationFeeSkippedKey(userId), skipped);
  }

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawUser = prefs.getString(_userDataKey);
      final accessToken = await TokenStorage.getAccessToken();
      User? cachedUser;

      if (accessToken == null || accessToken.isEmpty) {
        if (rawUser != null) {
          cachedUser = User.fromJson(
            json.decode(rawUser) as Map<String, dynamic>,
          );
          final skippedFee = await _hasSkippedRegistrationFee(cachedUser.id);
          state = _buildRestoredState(
            cachedUser,
            token: null,
            expiry: null,
            skippedFee: skippedFee,
          );
          _scheduleRefresh();
          return;
        }

        state = AuthState.initial;
        return;
      }

      final expiry = await TokenStorage.getStoredTokenExpiry();
      final skippedFee =
          rawUser == null
              ? false
              : await _hasSkippedRegistrationFee(
                User.fromJson(json.decode(rawUser) as Map<String, dynamic>).id,
              );

      if (rawUser != null) {
        cachedUser = User.fromJson(json.decode(rawUser) as Map<String, dynamic>);
        state = _buildRestoredState(
          cachedUser,
          token: accessToken,
          expiry: expiry,
          skippedFee: skippedFee,
          isLoading: true,
        );
      }

      final hasValidSession = await _ensureValidSession(
        preserveCachedSession: true,
      );
      if (!hasValidSession) {
        if (cachedUser != null) {
          state = _buildRestoredState(
            cachedUser,
            token: accessToken,
            expiry: expiry,
            skippedFee: skippedFee,
          );
          _scheduleRefresh();
        }
        return;
      }

      try {
        final profile = await _authApiService.fetchProfile();
        final token = await TokenStorage.getAccessToken();
        final refreshedExpiry = await TokenStorage.getStoredTokenExpiry();
        final profileSkippedFee = await _hasSkippedRegistrationFee(profile.id);
        await _persistUser(profile);
        state = _buildRestoredState(
          profile,
          token: token,
          expiry: refreshedExpiry,
          skippedFee: profileSkippedFee,
        );
      } catch (e) {
        if (cachedUser == null) {
          rethrow;
        }

        _logger.w('Using cached auth session after profile fetch failed: $e');
        state = state.update(const AuthStateUpdate(isLoading: false));
      }

      _scheduleRefresh();
    } catch (e) {
      _logger.e('Session restore error: $e');
      state = AuthState.error('Session restore failed. Please sign in again.');
    } finally {
      if (!_restoreCompleter.isCompleted) {
        _restoreCompleter.complete();
      }
    }
  }

  AuthState _buildRestoredState(
    User user, {
    required String? token,
    required DateTime? expiry,
    required bool skippedFee,
    bool isLoading = false,
  }) {
    final pendingFee =
        _requiresRegistrationFee(user) &&
        !user.registrationFeePaid &&
        !skippedFee;

    return AuthState(
      isLoading: isLoading,
      isAuthenticated: token != null && token.isNotEmpty,
      user: user,
      token: token,
      tokenExpiry: expiry,
      pendingRegistrationFee: pendingFee,
    );
  }

  Future<void> _persistUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(user.toJson()));
  }

  Future<void> _clearSession() async {
    _autoRefreshTimer?.cancel();
    await TokenStorage.deleteTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);

    // Keep auth/session cleanup and offline data cleanup together on logout.
    await AppDatabase.instance.clearAllUserData();
    await LocalPersistenceManager.instance.clearAllCache();
    await ImageCacheManager.instance.clearCache();
  }

  void _scheduleRefresh() {
    _autoRefreshTimer?.cancel();
    final expiry = state.tokenExpiry;
    if (expiry == null) return;

    final seconds = expiry.difference(DateTime.now()).inSeconds - 300;
    if (seconds <= 0) {
      unawaited(refreshToken());
      return;
    }

    _autoRefreshTimer = Timer(Duration(seconds: seconds), () {
      unawaited(refreshToken());
    });
  }

  Future<bool> _ensureValidSession({bool preserveCachedSession = false}) async {
    final hasToken = (await TokenStorage.getAccessToken()) != null;
    if (!hasToken) return false;

    if (await TokenStorage.isTokenExpired()) {
      final refreshed = await refreshToken();
      if (!refreshed) {
        if (!preserveCachedSession) {
          await logout(localOnly: true);
        }
        return false;
      }
    }
    return true;
  }

  Future<void> _applyBackendSession(BackendAuthSession session) async {
    if (session.accessToken.isEmpty) {
      throw const AuthFailure('missing_token', 'Missing access token.');
    }

    await TokenStorage.saveAccessToken(session.accessToken);
    if (session.refreshToken != null && session.refreshToken!.isNotEmpty) {
      await TokenStorage.saveRefreshToken(session.refreshToken!);
    }

    final token = await TokenStorage.getAccessToken();
    final expiry = await TokenStorage.getStoredTokenExpiry();
    final user =
        _requiresRegistrationFee(session.user)
            ? session.user
            : User(
              id: session.user.id,
              name: session.user.name,
              email: session.user.email,
              displayName: session.user.displayName,
              role: session.user.role,
              photoUrl: session.user.photoUrl,
              sellerProfile: session.user.sellerProfile,
              registrationFeePaid: true,
            );

    await _persistUser(user);

    final skippedFee = await _hasSkippedRegistrationFee(user.id);
    final pendingFee =
        _requiresRegistrationFee(user) &&
        !user.registrationFeePaid &&
        !skippedFee;
    state = AuthState(
      isAuthenticated: token != null && token.isNotEmpty,
      user: user,
      token: token,
      tokenExpiry: expiry,
      pendingRegistrationFee: pendingFee,
    );

    _scheduleRefresh();
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.withLoading();
    try {
      final session = await _authApiService.login(
        email: email,
        password: password,
      );
      await _applyBackendSession(session);
      _logEvent('login', {'method': 'email', 'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromBackend(e);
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
      final session = await _authApiService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        businessCategory: businessCategory,
      );
      await _applyBackendSession(session);
      state = state.update(const AuthStateUpdate(isNewUser: true));
      _logEvent('sign_up', {'method': 'email', 'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromBackend(e);
      state = AuthState.error(failure.message);
      _logEvent('sign_up', {
        'method': 'email',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
    List<XFile>? businessImages,
  }) async {
    state = state.withLoading();
    try {
      final session = await _authApiService.registerSeller(
        name: name,
        email: email,
        password: password,
        sellerProfile: sellerProfile,
        businessImages: businessImages,
      );
      await _applyBackendSession(session);
      state = state.update(const AuthStateUpdate(isNewUser: true));
      _logEvent('sign_up', {
        'method': 'seller_registration',
        'success': 'true',
      });
      return true;
    } catch (e) {
      final failure = AuthFailure.fromBackend(e);
      state = AuthState.error(failure.message);
      _logEvent('sign_up', {
        'method': 'seller_registration',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.withLoading();
    try {
      _logger.i('Google sign-in started');
      final identity = await _identityProvider.signInWithGoogle();
      _logger.i(
        'Google identity acquired: email=${identity.email}, '
        'provider=${identity.provider}, idTokenLength=${identity.idToken.length}',
      );

      // Exchange the Firebase idToken with the backend to get a valid session
      final session = await _authApiService.exchangeSocialToken(
        idToken: identity.idToken,
        accessToken: identity.accessToken,
        provider: identity.provider,
        email: identity.email,
        name: identity.displayName,
        photoUrl: identity.photoUrl,
      );

      await _applyBackendSession(session);
      _logger.i('Google sign-in completed successfully');
      _logEvent('social_login', {'provider': 'google', 'success': 'true'});
      return true;
    } catch (e) {
      _logger.e('Google sign-in failed in SessionManager', error: e);
      final failure =
          e is DioException
              ? AuthFailure.fromBackend(e)
              : AuthFailure.fromFirebase(e);
      state = AuthState.error(failure.message);
      _logEvent('social_login', {
        'provider': 'google',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    state = state.withLoading();
    try {
      final identity = await _identityProvider.signInWithApple();
      final session = await _authApiService.exchangeSocialToken(
        idToken: identity.idToken,
        accessToken: identity.accessToken,
        provider: identity.provider,
        email: identity.email,
        name: identity.displayName,
        photoUrl: identity.photoUrl,
      );
      await _applyBackendSession(session);
      _logEvent('social_login', {'provider': 'apple', 'success': 'true'});
      return true;
    } catch (e) {
      final failure =
          e is DioException
              ? AuthFailure.fromBackend(e)
              : AuthFailure.fromFirebase(e);
      state = AuthState.error(failure.message);
      _logEvent('social_login', {
        'provider': 'apple',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> refreshToken() async {
    _refreshInFlight ??= _doRefreshToken();
    final refreshed = await _refreshInFlight!;
    _refreshInFlight = null;
    return refreshed;
  }

  Future<bool> _doRefreshToken() async {
    try {
      final refreshToken = await TokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await TokenStorage.markRefreshFailure();
        return false;
      }

      if (!await TokenStorage.canAttemptTokenRefresh()) {
        return false;
      }

      final data = await _authApiService.refreshToken(refreshToken);
      if (data == null) {
        await TokenStorage.markRefreshFailure();
        return false;
      }

      final accessToken =
          (data['accessToken'] ?? data['token'] ?? '').toString();
      final nextRefresh = data['refreshToken']?.toString();
      if (accessToken.isEmpty) {
        await TokenStorage.markRefreshFailure();
        return false;
      }

      await TokenStorage.saveAccessToken(accessToken);
      if (nextRefresh != null && nextRefresh.isNotEmpty) {
        await TokenStorage.saveRefreshToken(nextRefresh);
      }
      await TokenStorage.markRefreshSuccess();

      final tokenExpiry = await TokenStorage.getStoredTokenExpiry();
      state = state.update(
        AuthStateUpdate(
          isLoading: false,
          isAuthenticated: true,
          token: accessToken,
          tokenExpiry: tokenExpiry,
          errorMessage: null,
        ),
      );
      _scheduleRefresh();
      _logEvent('token_refresh', {'success': 'true'});
      return true;
    } catch (e) {
      await TokenStorage.markRefreshFailure();
      _logEvent('token_refresh', {'success': 'false', 'error': e.toString()});
      return false;
    }
  }

  Future<void> logout({bool localOnly = false}) async {
    _autoRefreshTimer?.cancel();

    try {
      if (!localOnly) {
        final refreshToken = await TokenStorage.getRefreshToken();
        await _authApiService.logout(refreshToken);
      }
    } catch (e) {
      _logger.w('Backend logout failed: $e');
    }

    await _clearSession();

    try {
      await _identityProvider.signOut();
    } catch (e) {
      _logger.w('Firebase sign-out failed: $e');
    }

    state = AuthState.initial;
    _logEvent('logout', {
      'reason': localOnly ? 'refresh_failed' : 'user_initiated',
    });
  }

  Future<bool> markRegistrationFeePaid() async {
    final user = state.user;
    if (user == null) {
      state = AuthState.error('No user logged in');
      return false;
    }

    User updated = user;
    try {
      updated = await _authApiService.markRegistrationFeePaid(userId: user.id);
    } catch (e) {
      _logger.w('Backend registration fee update failed, applying local state: $e');
      updated = User(
        id: user.id,
        name: user.name,
        email: user.email,
        displayName: user.displayName,
        role: user.role,
        photoUrl: user.photoUrl,
        sellerProfile: user.sellerProfile,
        registrationFeePaid: true,
      );
    }

    await _persistUser(updated);
    await _setRegistrationFeeSkipped(updated.id, false);
    state = state.update(
      AuthStateUpdate(
        isAuthenticated: true,
        user: updated,
        pendingRegistrationFee: false,
      ),
    );
    return true;
  }

  Future<bool> continueWithoutRegistrationFee() async {
    final user = state.user;
    if (user == null) {
      state = AuthState.error('No user logged in');
      return false;
    }

    await _persistUser(user);
    await _setRegistrationFeeSkipped(user.id, true);
    state = state.update(
      AuthStateUpdate(
        isAuthenticated: true,
        user: user,
        pendingRegistrationFee: false,
        errorMessage: null,
      ),
    );
    return true;
  }

  bool get hasPendingRegistrationFee => state.pendingRegistrationFee;
  bool get hasRegistrationFeePaid => state.user?.registrationFeePaid ?? false;
  bool get isAdmin => state.user?.role == 'admin';

  Future<bool> get isAdminAsync async {
    if (state.isLoading) {
      await Future.delayed(const Duration(milliseconds: 150));
    }
    return isAdmin;
  }

  Future<List<User>> getAllUsers() async {
    if (!await _ensureValidSession()) {
      throw const AuthFailure('unauthorized', 'Session expired.');
    }
    if (!(await isAdminAsync)) {
      throw const AuthFailure('forbidden', 'Unauthorized access');
    }
    return _authApiService.getAllUsers();
  }

  Future<void> updateUserRole(String userId, String role) async {
    if (!await _ensureValidSession()) {
      throw const AuthFailure('unauthorized', 'Session expired.');
    }
    if (!(await isAdminAsync)) {
      throw const AuthFailure('forbidden', 'Unauthorized access');
    }
    await _authApiService.updateUserRole(userId, role);
  }

  Future<void> deleteUser(String userId) async {
    if (!await _ensureValidSession()) {
      throw const AuthFailure('unauthorized', 'Session expired.');
    }
    if (!(await isAdminAsync)) {
      throw const AuthFailure('forbidden', 'Unauthorized access');
    }
    await _authApiService.deleteUser(userId);
  }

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
    Map<String, dynamic>? businessHours,
  }) async {
    if (!await _ensureValidSession()) {
      throw const AuthFailure('unauthorized', 'Session expired.');
    }

    final userId = state.user?.id;
    if (userId == null || userId.isEmpty) {
      throw const AuthFailure('missing_user', 'No user ID available');
    }

    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name;
    if (email != null) payload['email'] = email;
    if (photoUrl != null) payload['photoUrl'] = photoUrl;
    if (businessName != null) payload['businessName'] = businessName;
    if (businessCategory != null) {
      payload['businessCategory'] = businessCategory;
    }
    if (businessDescription != null) {
      payload['businessDescription'] = businessDescription;
    }
    if (website != null) payload['website'] = website;
    if (businessAddress != null) payload['businessAddress'] = businessAddress;
    if (socialMedia != null) payload['socialMedia'] = socialMedia;
    if (specialties != null) payload['specialties'] = specialties;
    if (businessHours != null) payload['businessHours'] = businessHours;

    final updated = await _authApiService.updateProfile(
      userId: userId,
      payload: payload,
    );
    await _persistUser(updated);

    state = state.withAuth(
      user: updated,
      token: state.token ?? (await TokenStorage.getAccessToken() ?? ''),
      tokenExpiry: await TokenStorage.getStoredTokenExpiry(),
    );
    return true;
  }

  Future<String?> uploadProfilePicture(XFile imageFile) async {
    if (!await _ensureValidSession()) {
      throw const AuthFailure('unauthorized', 'Session expired.');
    }

    final userId = state.user?.id;
    if (userId == null || userId.isEmpty) {
      throw const AuthFailure('missing_user', 'No user ID available');
    }

    final photoUrl = await _authApiService.uploadProfilePicture(
      userId: userId,
      imageFile: imageFile,
    );

    final current = state.user;
    if (current != null && photoUrl != null) {
      final updated = User(
        id: current.id,
        name: current.name,
        email: current.email,
        displayName: current.displayName,
        role: current.role,
        photoUrl: photoUrl,
        sellerProfile: current.sellerProfile,
        registrationFeePaid: current.registrationFeePaid,
      );
      await _persistUser(updated);
      state = state.withAuth(
        user: updated,
        token: state.token ?? (await TokenStorage.getAccessToken() ?? ''),
        tokenExpiry: await TokenStorage.getStoredTokenExpiry(),
      );
    }

    return photoUrl;
  }

  Future<void> _logEvent(String eventName, Map<String, dynamic> params) async {
    try {
      final analytics = await AnalyticsService.getInstance();
      if (eventName == 'login') {
        analytics.logLogin(
          method: params['method']?.toString() ?? 'email',
          success: (params['success']?.toString() ?? 'false') == 'true',
          errorMessage: params['error']?.toString(),
        );
      } else if (eventName == 'sign_up') {
        analytics.logSignUp(
          method: params['method']?.toString() ?? 'email',
          success: (params['success']?.toString() ?? 'false') == 'true',
          errorMessage: params['error']?.toString(),
        );
      } else if (eventName == 'social_login') {
        analytics.logSocialLogin(
          provider: params['provider']?.toString() ?? 'unknown',
          success: (params['success']?.toString() ?? 'false') == 'true',
          errorMessage: params['error']?.toString(),
        );
      } else if (eventName == 'token_refresh') {
        analytics.logTokenRefresh(
          success: (params['success']?.toString() ?? 'false') == 'true',
          errorMessage: params['error']?.toString(),
        );
      } else if (eventName == 'logout') {
        analytics.logLogout(reason: params['reason']?.toString());
      }
    } catch (_) {}
  }
}
