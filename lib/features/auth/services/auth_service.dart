import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState, User;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import 'package:zemen/features/auth/services/auth_state.dart';
import 'package:zemen/features/auth/services/identity_provider.dart';
import 'package:zemen/features/auth/services/supabase_auth_provider.dart';
import 'package:zemen/features/auth/services/local_storage_service.dart';
import 'package:zemen/features/profile/data/models/user.dart' as model;
import 'package:zemen/features/notifications/data/services/fcm_push_service.dart';

export 'auth_state.dart';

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

/// Provider of the application's authentication state.
final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((
  ref,
) {
  return AuthService();
});

/// Service managing user sessions, logins, registrations, and account states.
class AuthService extends StateNotifier<AuthState> {
  AuthService({
    IdentityProvider? identityProvider,
    AuthApiService? authApiService,
    LocalStorageService? localStorageService,
  }) : _identityProvider = identityProvider ?? SupabaseAuthProvider(),
       _authApiService = authApiService ?? AuthApiService(),
       _localStorageService = localStorageService ?? LocalStorageService(),
       super(AuthState.loading) {
    _initSupabaseListener();
    _watchSyncedProfileChanges();
    ConnectivityHandler.instance.addOnlineCallback(
      _handleConnectivityRestored,
    );
  }

  /// Named constructor for use in tests only.
  /// Pre-seeds [initialState] and deliberately skips [_initSupabaseListener]
  /// so no WebSocket connections or pending timers are created.
  @visibleForTesting
  AuthService.forTesting(super.initialState)
    : _identityProvider = _NoOpIdentityProvider(),
      _authApiService = _NoOpAuthApiService(),
      _localStorageService = LocalStorageService();

  final ModuleLogger _logger = AppLogger.getModuleLogger('AuthService');
  final IdentityProvider _identityProvider;
  final AuthApiService _authApiService;
  final LocalStorageService _localStorageService;
  final _client = Supabase.instance.client;
  final LocalEntityStore _localEntityStore = LocalEntityStore();
  StreamSubscription<dynamic>? _authSubscription;
  StreamSubscription<List<LocalEntity>>? _profileChangesSubscription;
  StreamSubscription<List<LocalEntity>>? _sellerProfileChangesSubscription;
  Timer? _initialSessionTimeout;
  Future<void> _authEventQueue = Future<void>.value();
  Future<void> _profileReconciliationQueue = Future<void>.value();

  // Invalidates asynchronous work started by an older auth event. Auth stream
  // callbacks can overlap while secure storage and profile requests are pending.
  int _sessionGeneration = 0;

  bool _isCurrentSession(Session session, int generation) =>
      mounted &&
      generation == _sessionGeneration &&
      _client.auth.currentUser?.id == session.user.id;

  /// Set to true when a registration flow is in progress so that
  /// [_handleSignIn] can include [isNewUser: true] in the resulting state.
  bool _pendingNewUser = false;

  bool _requiresRegistrationFee(model.User user) =>
      user.role.toLowerCase() == 'buyer';

  void _watchSyncedProfileChanges() {
    _profileChangesSubscription = _localEntityStore.watch('profile').listen(
      (rows) {
        final session = _client.auth.currentSession;
        final current = state.user;
        if (!mounted || session == null || current == null ||
            session.user.id != current.id) {
          return;
        }
        for (final row in rows) {
          if (row.ownerUserId != current.id ||
              row.entityId != current.id ||
              row.syncState != 'synced' ||
              row.deletedAt != null) {
            continue;
          }
          _enqueueProfileReconciliation(() => _applySyncedProfileChange(
                session,
                row.payload,
                generation: _sessionGeneration,
              ));
          break;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _logger.w('Profile change stream deferred: ' + error.runtimeType.toString());
      },
    );

    _sellerProfileChangesSubscription =
        _localEntityStore.watch('seller_profile').listen(
      (rows) {
        final session = _client.auth.currentSession;
        final current = state.user;
        if (!mounted || session == null || current == null ||
            session.user.id != current.id || !current.isSeller) {
          return;
        }
        for (final row in rows) {
          if (row.ownerUserId != current.id ||
              row.entityId != current.id ||
              row.syncState != 'synced' ||
              row.deletedAt != null) {
            continue;
          }
          final seller = row.payload['seller'];
          if (seller is Map) {
            _enqueueProfileReconciliation(() =>
                _applySyncedSellerProfileChange(
                  session,
                  Map<String, dynamic>.from(seller),
                  generation: _sessionGeneration,
                ));
          }
          break;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _logger.w('Seller profile change stream deferred: ' + error.runtimeType.toString());
      },
    );
  }

  Future<Map<String, dynamic>> _pendingProfilePatch(String ownerId) =>
      _localStorageService.loadPendingProfileUpdates(ownerId);

  void _enqueueProfileReconciliation(Future<void> Function() operation) {
    _profileReconciliationQueue =
        _profileReconciliationQueue.then((_) => operation()).catchError(
      (Object error, StackTrace stackTrace) {
        _logger.w(
          'Profile delta reconciliation deferred: ' +
              error.runtimeType.toString(),
        );
      },
    );
  }

  Future<void> _applySyncedProfileChange(
    Session session,
    Map<String, dynamic> payload, {
    required int generation,
  }) async {
    final initial = state.user;
    if (!_isCurrentSession(session, generation) ||
        initial == null ||
        initial.id != session.user.id ||
        payload['id']?.toString() != initial.id) {
      return;
    }
    final pending = await _pendingProfilePatch(initial.id);
    final current = state.user;
    if (!_isCurrentSession(session, generation) ||
        current == null ||
        current.id != session.user.id) {
      return;
    }
    final merged = <String, dynamic>{
      ...current.toJson(),
      ...payload,
      if (payload.containsKey('photo_url')) 'photoUrl': payload['photo_url'],
      if (payload.containsKey('phone_number'))
        'phoneNumber': payload['phone_number'],
    };
    if (pending.containsKey('name')) {
      merged['name'] = pending['name'];
      merged['display_name'] = pending['display_name'] ?? pending['name'];
    }
    if (pending.containsKey('phoneNumber')) {
      merged['phone_number'] = pending['phoneNumber'];
      merged['phoneNumber'] = pending['phoneNumber'];
    }
    if (pending.containsKey('photoUrl')) {
      merged['photo_url'] = pending['photoUrl'];
      merged['photoUrl'] = pending['photoUrl'];
    }
    final updated = model.User.fromJson(merged);
    await _localStorageService.persistUser(updated);
    if (!_isCurrentSession(session, generation) ||
        state.user?.id != session.user.id) {
      return;
    }
    final skippedFee = await _localStorageService.hasSkippedRegistrationFee(
      updated.id,
    );
    if (!_isCurrentSession(session, generation) ||
        state.user?.id != session.user.id) {
      return;
    }
    state = state.update(AuthStateUpdate(
      user: updated,
      pendingRegistrationFee: _requiresRegistrationFee(updated) &&
          !updated.registrationFeePaid &&
          !skippedFee,
    ));
  }

  Future<void> _applySyncedSellerProfileChange(
    Session session,
    Map<String, dynamic> sellerPayload, {
    required int generation,
  }) async {
    final initial = state.user;
    if (!_isCurrentSession(session, generation) ||
        initial == null ||
        initial.id != session.user.id ||
        sellerPayload['id']?.toString() != initial.id) {
      return;
    }
    final pending = await _pendingProfilePatch(initial.id);
    final current = state.user;
    if (!_isCurrentSession(session, generation) ||
        current == null ||
        current.id != session.user.id) {
      return;
    }
    final serverSeller = sellerPayload['seller_profile'];
    if (serverSeller is! Map) return;
    final mergedSeller = <String, dynamic>{
      ...?current.sellerProfile,
      ...Map<String, dynamic>.from(serverSeller),
    };
    final pendingSeller = pending['seller_profile'];
    if (pendingSeller is Map) {
      mergedSeller.addAll(Map<String, dynamic>.from(pendingSeller));
    }
    final updated = model.User.fromJson({
      ...current.toJson(),
      'seller_profile': mergedSeller,
    });
    await _localStorageService.persistUser(updated);
    if (!_isCurrentSession(session, generation) ||
        state.user?.id != session.user.id) {
      return;
    }
    state = state.update(AuthStateUpdate(user: updated));
  }

  Future<void> _cacheProfileChangeSnapshot(model.User profile) async {
    if (_client.auth.currentUser?.id != profile.id ||
        _client.auth.currentSession == null) {
      return;
    }
    await _localEntityStore.replaceSnapshot(
      entityType: 'profile',
      expectedUserId: profile.id,
      records: {
        profile.id: {
          'id': profile.id,
          'name': profile.name,
          'display_name': profile.displayName,
          'role': profile.role,
          'phone_number': profile.phoneNumber,
          'photo_url': profile.photoUrl,
        },
      },
    );
  }

  void _initSupabaseListener() {
    try {
      _authSubscription = _client.auth.onAuthStateChange.listen(
        (data) {
          // Auth callbacks can overlap because Stream.listen does not await an
          // async listener. Serialize them so an old sign-out purge cannot run
          // after a newer account has started restoring its local data.
          _authEventQueue = _authEventQueue.then((_) async {
            _initialSessionTimeout?.cancel();
            final event = data.event;
            final session = data.session;

            if (event == AuthChangeEvent.passwordRecovery && session != null) {
              state = state.update(
                const AuthStateUpdate(
                  isLoading: true,
                  isPasswordRecovery: true,
                ),
              );
              await _handleSignIn(session, passwordRecovery: true);
            } else if (event == AuthChangeEvent.signedIn ||
                event == AuthChangeEvent.tokenRefreshed ||
                event == AuthChangeEvent.userUpdated) {
              if (session != null) await _handleSignIn(session);
            } else if (event == AuthChangeEvent.signedOut) {
              await _handleSignOut();
            } else if (event == AuthChangeEvent.initialSession) {
              if (session != null) {
                await _handleSignIn(session);
              } else {
                // A local profile or cached catalogue is never a substitute
                // for a Supabase session.
                await _handleSignOut();
              }
            }
          }).catchError((Object e) {
            if (!mounted) return;
            _logger.e('Supabase auth event handling failed (${e.runtimeType})');
            _sessionGeneration++;
            state = AuthState.initial;
          });
        },
        onError: (e) {
          if (!mounted) return;
          _sessionGeneration++;
          _logger.e('Supabase auth listener failed (${e.runtimeType})');
          state = AuthState.initial;
        },
      );

      // Safety timeout: If no initial session event is received within 7 seconds,
      // assume no session and transition out of loading state.
      _initialSessionTimeout = Timer(const Duration(seconds: 7), () {
        if (mounted && state.isLoading) {
          _logger.w('Initial session timeout - forcing initial state');
          state = AuthState.initial;
        }
      });
    } catch (e) {
      _logger.e('Failed to initialize Supabase listener (${e.runtimeType})');
      state = AuthState.initial;
    }
  }

  /// Handles sign-in: if profile exists, log in; if not, create it
  /// This implements the "upsert" pattern for profiles
  Future<void> _handleSignIn(
    Session session, {
    bool passwordRecovery = false,
  }) async {
    final generation = ++_sessionGeneration;
    final isNewUser = _pendingNewUser;
    _pendingNewUser = false;

    try {
      // If a different account replaces the current one, lock the old UI and
      // purge its local records/outbox before hydrating the new account.
      if (state.isAuthenticated && state.user?.id != session.user.id) {
        state = AuthState.loading;
        await _localStorageService.clearLocalData();
        if (!_isCurrentSession(session, generation)) return;
      }

      // The Supabase SDK restores its persisted session locally. Once that
      // authenticated session is available, hydrate the UI from the matching
      // local profile before attempting any profile API request.
      final cachedProfile = await _localStorageService.loadUser(session.user.id);
      if (!_isCurrentSession(session, generation)) return;
      final metadata = session.user.userMetadata ?? const <String, dynamic>{};
      final profile = cachedProfile ?? model.User.fromJson({
        'id': session.user.id,
        'email': session.user.email ?? '',
        'name': metadata['full_name'] ?? metadata['name'] ?? '',
        'display_name': metadata['full_name'] ?? metadata['name'] ?? session.user.email ?? '',
        'role': metadata['role'] ?? 'buyer',
        'photo_url': metadata['avatar_url'] ?? metadata['picture'],
      });

      final skippedFee = await _localStorageService.hasSkippedRegistrationFee(
        profile.id,
      );
      if (!_isCurrentSession(session, generation)) return;
      final pendingFee =
          _requiresRegistrationFee(profile) &&
          !profile.registrationFeePaid &&
          !skippedFee;

      if (!_isCurrentSession(session, generation)) return;
      state = AuthState(
        isAuthenticated: true,
        user: profile,
        token: session.accessToken,
        tokenExpiry: session.expiresAt == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(session.expiresAt! * 1000),
        pendingRegistrationFee: pendingFee,
        isNewUser: isNewUser,
        isPasswordRecovery: passwordRecovery || state.isPasswordRecovery,
      );

      // Refresh the profile in the background. A timeout, airplane mode, or
      // transient API failure must never turn a valid persisted session into
      // a signed-out state or block the first authenticated frame.
      unawaited(_refreshProfile(
        session,
        generation: generation,
        createIfMissing: isNewUser,
      ));
    } catch (e) {
      if (!_isCurrentSession(session, generation)) return;
      _logger.e('Local session restoration failed (${e.runtimeType})');
      // A valid Supabase session still represents an authenticated user.
      // Keep a minimal identity instead of incorrectly showing the login UI.
      final metadata = session.user.userMetadata ?? const <String, dynamic>{};
      final profile = model.User.fromJson({
        'id': session.user.id,
        'email': session.user.email ?? '',
        'name': metadata['full_name'] ?? metadata['name'] ?? '',
        'display_name': metadata['full_name'] ?? metadata['name'] ?? session.user.email ?? '',
        'role': metadata['role'] ?? 'buyer',
      });
      final skippedFee = await _localStorageService.hasSkippedRegistrationFee(
        profile.id,
      );
      if (!_isCurrentSession(session, generation)) return;
      state = AuthState(
        isAuthenticated: true,
        user: profile,
        token: session.accessToken,
        tokenExpiry: session.expiresAt == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(session.expiresAt! * 1000),
        pendingRegistrationFee: _requiresRegistrationFee(profile) &&
            !profile.registrationFeePaid &&
            !skippedFee,
        isPasswordRecovery: passwordRecovery || state.isPasswordRecovery,
      );
    }
  }

  Future<void> _refreshProfile(
    Session session, {
    required int generation,
    bool createIfMissing = false,
  }) async {
    try {
      // A pending secure profile patch must reach the server before a remote
      // profile read can replace the optimistic local snapshot.
      final pendingSynced = await _syncPendingProfileUpdates(
        session,
        generation: generation,
      );
      if (!pendingSynced || !_isCurrentSession(session, generation)) return;

      model.User profile;
      try {
        profile = await _authApiService.fetchProfile(session.user.id, true);
      } catch (_) {
        if (!createIfMissing) rethrow;
        profile = await _authApiService.createProfileFromAuth(session.user);
      }

      if (!_isCurrentSession(session, generation)) return;
      await _cacheProfileChangeSnapshot(profile);
      if (!_isCurrentSession(session, generation)) return;
      await _localStorageService.persistUser(profile);
      if (!_isCurrentSession(session, generation)) return;
      final skippedFee = await _localStorageService.hasSkippedRegistrationFee(
        profile.id,
      );
      if (!_isCurrentSession(session, generation)) return;
      final pendingFee = _requiresRegistrationFee(profile) &&
          !profile.registrationFeePaid &&
          !skippedFee;

      if (!_isCurrentSession(session, generation) ||
          state.user?.id != session.user.id) return;
      state = AuthState(
        isAuthenticated: true,
        user: profile,
        token: session.accessToken,
        tokenExpiry: session.expiresAt == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(session.expiresAt! * 1000),
        pendingRegistrationFee: pendingFee,
        isNewUser: state.isNewUser,
        isPasswordRecovery: state.isPasswordRecovery,
      );
    } catch (e) {
      _logger.w('Background profile refresh deferred; keeping local profile (${e.runtimeType})');
    }
  }

  Future<void> _handleSignOut() async {
    // Invalidate every pending sign-in/profile continuation before cleanup.
    _sessionGeneration++;
    // Lock protected UI synchronously before any disk cleanup begins.
    if (mounted) state = AuthState.initial;
    await _localStorageService.clearLocalData();
  }

  @override
  void dispose() {
    _sessionGeneration++;
    _initialSessionTimeout?.cancel();
    _authSubscription?.cancel();
    _profileChangesSubscription?.cancel();
    _sellerProfileChangesSubscription?.cancel();
    ConnectivityHandler.instance.removeOnlineCallback(
      _handleConnectivityRestored,
    );
    super.dispose();
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.withLoading();
    try {
      // Trigger login in API. The onAuthStateChange stream handles the session setup/fetching.
      await _authApiService.login(email: email, password: password);
      _logEvent('login', {'method': 'email', 'success': 'true'});
      return true;
    } catch (e) {
      final failure = AuthFailure.fromSupabase(e);
      state = AuthState.error('Email or password is incorrect. Please try again.');
      _logEvent('login', {
        'method': 'email',
        'success': 'false',
        'error': failure.code,
      });
      return false;
    }
  }

  Future<bool> resendSignupConfirmation(String email) async {
    try {
      await _authApiService.resendSignupConfirmation(email);
      return true;
    } catch (e) {
      _logger.e('Resend signup confirmation failed (${AuthFailure.fromSupabase(e).code})');
      return false;
    }
  }

  Future<(bool, bool)> register({
    required String name,
    required String email,
    required String password,
    String role = 'buyer',
    String? businessCategory,
  }) async {
    state = state.withLoading();
    _pendingNewUser = true;
    try {
      _logger.i('Starting account registration');
      final (success, needsEmailConfirmation) = await _authApiService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        businessCategory: businessCategory,
      );
      // Stream listener handles state update with isNewUser: true via _pendingNewUser flag if session exists
      _logEvent('sign_up', {'method': 'email', 'success': 'true'});
      // If email confirmation is needed, reset state back to initial since we won't get a session from Supabase!
      if (needsEmailConfirmation) {
        _pendingNewUser = false;
        state = AuthState.initial;
      }
      return (success, needsEmailConfirmation);
    } catch (e) {
      _pendingNewUser = false;
      final failure = AuthFailure.fromSupabase(e);
      _logger.e('Auth service registration failed (${failure.code})');
      state = AuthState.error(
        'We could not create the account with those details. If you already have an account, sign in or reset your password.',
      );
      return (false, false);
    }
  }

  Future<bool> logout({bool localOnly = false}) async {
    // Invalidate pending profile/session work and lock the app immediately.
    _sessionGeneration++;
    if (mounted) state = AuthState.initial;
    try {
      if (!localOnly) {
        try {
          await FcmPushService.instance
              .unregisterCurrentDevice()
              .timeout(const Duration(seconds: 2));
        } catch (e) {
          _logger.w('Push-token unregister deferred during logout (${e.runtimeType})');
        }
      }

      // Supabase owns the persisted session. Use local scope so offline logout
      // does not depend on a successful server revocation request.
      Object? signOutError;
      try {
        await _client.auth
            .signOut(scope: SignOutScope.local)
            .timeout(const Duration(seconds: 5));
      } catch (e) {
        signOutError = e;
      }

      // Purge local data even if the secure-session adapter reports an error.
      await _localStorageService.clearLocalData();
      if (signOutError != null) {
        throw StateError('The local Supabase session could not be cleared.');
      }
      return true;
    } catch (e) {
      _logger.e('Local logout cleanup failed (${e.runtimeType})');
      return false;
    }
  }

  /// Revoke refresh-token sessions on every device and browser for this user.
  /// Already-issued access tokens remain valid until their JWT expiry.
  Future<bool> logoutEverywhere() async {
    try {
      // Push-token cleanup is best-effort. A stale device token must not prevent
      // the user from revoking their authentication sessions.
      try {
        await FcmPushService.instance
            .unregisterCurrentDevice()
            .timeout(const Duration(seconds: 3));
      } catch (e) {
        _logger.w('Push-token unregister deferred during global logout (${e.runtimeType})');
      }

      await _client.auth.signOut(scope: SignOutScope.global);
      return true;
    } catch (e) {
      _logger.e('Global session revocation failed (${e.runtimeType})');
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
      await _authApiService.verifyPhoneOtp(phoneNumber: phoneNumber, otp: otp);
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

  void _logEvent(String name, Map<String, dynamic> params) async {
    try {
      await AnalyticsService.instance.logEvent(name, parameters: params);
    } catch (e) {
      _logger.e('Failed to log analytics event: $e');
    }
  }

  Future<void> skipRegistrationFee() async {
    final user = state.user;
    if (user != null) {
      await _localStorageService.setRegistrationFeeSkipped(user.id, true);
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
    } on UserCanceledSignInException {
      // User canceled - no error, just reset to initial state
      debugPrint('Google sign in canceled by user');
      state = AuthState.initial;
      return false;
    } catch (e) {
      state = AuthState.error('Google sign-in could not be completed. Please try again.');
      return false;
    }
  }

  Future<bool> signInWithApple() async {
    state = state.withLoading();
    try {
      await _identityProvider.signInWithApple();
      return true;
    } on UserCanceledSignInException {
      // User canceled - no error, just reset to initial state
      debugPrint('Apple sign in canceled by user');
      state = AuthState.initial;
      return false;
    } catch (e) {
      state = AuthState.error('Apple sign-in could not be completed. Please try again.');
      return false;
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? email,
    String? emailChangeNonce,
    String? phoneNumber,
    String? photoUrl,
    String? businessName,
    String? businessCategory,
    String? businessDescription,
    String? website,
    Map<String, dynamic>? businessAddress,
    Map<String, dynamic>? socialMedia,
    List<String>? specialties,
  }) async {
    final user = state.user;
    final generation = _sessionGeneration;
    final session = _client.auth.currentSession;
    if (user == null || session == null || session.user.id != user.id) {
      return false;
    }
    // Derive the owner from the validated active session so it is non-null
    // for secure-storage keys and all subsequent profile operations.
    final ownerId = session.user.id;

    try {
      // Email identity changes remain online-only and continue through
      // Supabase's verified email-change flow. They are never queued as a
      // generic profile patch.
      if (email != null &&
          email.trim().toLowerCase() != user.email.toLowerCase()) {
        final emailUpdated = await updateEmail(email, nonce: emailChangeNonce);
        if (!emailUpdated) return false;
      }

      final updates = <String, dynamic>{};
      if (name != null) {
        updates['name'] = name;
        updates['display_name'] = name;
      }
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;

      if (user.isSeller) {
        // Queue only fields explicitly edited in this form. Sending the full
        // cached seller profile could overwrite newer values from another
        // device when this account reconnects later.
        final sellerUpdates = <String, dynamic>{};
        if (businessName != null) sellerUpdates['businessName'] = businessName;
        if (businessCategory != null) {
          sellerUpdates['businessCategory'] = businessCategory;
        }
        if (businessDescription != null) {
          sellerUpdates['businessDescription'] = businessDescription;
        }
        if (website != null) sellerUpdates['website'] = website;
        if (businessAddress != null) {
          sellerUpdates['businessAddress'] = businessAddress;
        }
        if (socialMedia != null) sellerUpdates['socialMedia'] = socialMedia;
        if (specialties != null) sellerUpdates['specialties'] = specialties;
        if (sellerUpdates.isNotEmpty) {
          updates['seller_profile'] = sellerUpdates;
        }
      }

      if (updates.isEmpty) return true;
      if (!_isCurrentSession(session, generation) ||
          state.user?.id != ownerId) {
        return false;
      }

      final optimisticSellerProfile = Map<String, dynamic>.from(
        user.sellerProfile ?? const <String, dynamic>{},
      );
      final sellerUpdates = updates['seller_profile'];
      if (sellerUpdates is Map) {
        optimisticSellerProfile.addAll(
          Map<String, dynamic>.from(sellerUpdates),
        );
      }
      final optimisticUser = user.copyWith(
        name: name ?? user.name,
        displayName: name ?? user.displayName,
        phoneNumber: phoneNumber ?? user.phoneNumber,
        photoUrl: photoUrl ?? user.photoUrl,
        sellerProfile: optimisticSellerProfile,
      );

      // Persist the patch and optimistic profile at the secure account
      // boundary. If the process stops or the network is unavailable, the
      // same owner can retry the patch after reconnecting.
      await _localStorageService.mergePendingProfileUpdates(ownerId, updates);
      if (!_isCurrentSession(session, generation)) return false;
      await _localStorageService.persistUser(optimisticUser);
      if (!_isCurrentSession(session, generation)) return false;
      state = state.update(AuthStateUpdate(user: optimisticUser));

      try {
        await _authApiService.updateProfile(updates);
        if (!_isCurrentSession(session, generation)) return false;
        final updatedUser = await _authApiService.fetchProfile(ownerId);
        if (!_isCurrentSession(session, generation)) return false;
        await _localStorageService.persistUser(updatedUser);
        if (!_isCurrentSession(session, generation) ||
            state.user?.id != ownerId) {
          return false;
        }
        await _localStorageService.clearPendingProfileUpdates(ownerId);
        state = state.update(AuthStateUpdate(user: updatedUser));
        return true;
      } catch (error) {
        if (!_isCurrentSession(session, generation)) return false;
        if (_isTransientProfileSyncError(error)) {
          _logger.w(
            'Profile edits saved securely and queued for reconnect (${error.runtimeType})',
          );
          return true;
        }

        // Permanent validation/authorization failures must not be retried
        // forever or leave a misleading optimistic profile on screen.
        await _localStorageService.clearPendingProfileUpdates(ownerId);
        await _localStorageService.persistUser(user);
        if (_isCurrentSession(session, generation) &&
            state.user?.id == ownerId) {
          state = state.update(AuthStateUpdate(user: user));
        }
        return false;
      }
    } catch (e) {
      _logger.e('Profile update could not be saved (${e.runtimeType})');
      return false;
    }
  }

  bool _isTransientProfileSyncError(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException) {
      return true;
    }
    final message = error.toString().toLowerCase();
    final isNetworkFailure = message.contains('socket') ||
        message.contains('network') ||
        message.contains('connection') ||
        message.contains('timeout') ||
        message.contains('handshake') ||
        message.contains('host lookup') ||
        message.contains('failed to fetch') ||
        message.contains('connection refused') ||
        message.contains('connection reset') ||
        message.contains('no address associated') ||
        message.contains('xmlhttprequest') ||
        message.contains('networkerror') ||
        message.contains('network request failed');
    if (isNetworkFailure) return true;
    if (error is PostgrestException) return false;
    return false;
  }

  Future<bool> _syncPendingProfileUpdates(
    Session session, {
    required int generation,
  }) async {
    try {
      if (!_isCurrentSession(session, generation)) return false;
      final pending = await _localStorageService.loadPendingProfileUpdates(
        session.user.id,
      );
      if (pending.isEmpty) return true;
      if (!_isCurrentSession(session, generation)) return false;

      await _authApiService.updateProfile(pending);
      if (!_isCurrentSession(session, generation)) return false;
      await _localStorageService.clearPendingProfileUpdates(session.user.id);
      return _isCurrentSession(session, generation);
    } catch (error) {
      if (_isTransientProfileSyncError(error)) {
        _logger.w(
          'Pending profile edits remain securely queued (${error.runtimeType})',
        );
        return false;
      }
      // A permanent server-side validation/authorization failure should not
      // block all future profile hydration. Drop the invalid patch and let the
      // authoritative profile read reconcile the local snapshot.
      _logger.w(
        'Discarding a profile patch rejected by the server (${error.runtimeType})',
      );
      try {
        await _localStorageService.clearPendingProfileUpdates(session.user.id);
      } catch (_) {
        // A later secure-storage cleanup can retry this without unlocking
        // another account's data.
      }
      return _isCurrentSession(session, generation);
    }
  }

  Future<void> _handleConnectivityRestored() async {
    final session = _client.auth.currentSession;
    if (session == null || _client.auth.currentUser?.id != session.user.id) {
      return;
    }
    await _refreshProfile(session, generation: _sessionGeneration);
  }

  /// Updates the currently authenticated user's password.
  Future<bool> updatePassword(
    String newPassword, {
    String? currentPassword,
    String? nonce,
  }) async {
    try {
      final response = await _client.auth.updateUser(
        UserAttributes(
          password: newPassword,
          currentPassword: currentPassword,
          nonce: nonce,
        ),
      );
      if (response.user == null) return false;
      state = state.update(
        const AuthStateUpdate(isPasswordRecovery: false),
      );
      return true;
    } catch (e) {
      _logger.e('Password update failed (${e.runtimeType})');
      return false;
    }
  }

  /// Sends a one-time reauthentication nonce to the signed-in user's email.
  /// The caller must collect the code and pass it to a sensitive update.
  Future<bool> requestReauthentication() async {
    if (_client.auth.currentUser == null) return false;
    try {
      await _client.auth.reauthenticate();
      return true;
    } catch (e) {
      _logger.e('Reauthentication request failed (${e.runtimeType})');
      return false;
    }
  }

  /// Starts Supabase's verified email-change flow. The profile email is
  /// synchronized by the database only after Supabase confirms the change.
  Future<bool> updateEmail(String email, {String? nonce}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || _client.auth.currentUser == null) {
      return false;
    }
    try {
      final response = await _client.auth.updateUser(
        UserAttributes(email: normalizedEmail, nonce: nonce),
        emailRedirectTo: kIsWeb
            ? SupabaseConfig.webOrigin
            : OAuthConfig.supabaseRedirectUrl,
      );
      return response.user != null;
    } catch (e) {
      _logger.e('Email change request failed (${e.runtimeType})');
      return false;
    }
  }

  Future<String> uploadProfilePicture(dynamic file) async {
    final ownerId = state.user?.id;
    final generation = _sessionGeneration;
    if (ownerId == null || _client.auth.currentUser?.id != ownerId || _client.auth.currentSession == null) {
      throw StateError('An authenticated account is required.');
    }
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
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != ownerId) {
        throw StateError('Account changed during profile image upload.');
      }
      final updatedUser = await _authApiService.fetchProfile(ownerId);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != ownerId) {
        throw StateError('Account changed during profile refresh.');
      }
      await _localStorageService.persistUser(updatedUser);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != ownerId || state.user?.id != ownerId) {
        throw StateError('Account changed before profile image update completed.');
      }
      state = state.update(AuthStateUpdate(user: updatedUser));
      return url;
    } catch (e) {
      _logger.e('Profile picture upload failed (${e.runtimeType})');
      rethrow;
    }
  }

  Future<String> uploadSellerImage(XFile file) {
    return _authApiService.uploadSellerImage(file.path);
  }

  Future<List<model.User>> getAllUsers() async {
    return await _authApiService.getAllUsers();
  }

  Future<void> updateUserRole(
    String userId,
    String role, {
    bool? markVerified,
  }) async {
    await _authApiService.updateUserRole(
      userId,
      role,
      markVerified: markVerified,
    );
  }

  Future<void> deleteUser(String userId) async {
    await _authApiService.deleteUser(userId);
  }

  /// Permanently deletes the current user's account and all associated data.
  /// Complies with Apple App Store Guideline 5.1.1(v) and Google Play account deletion requirements.
  Future<bool> deleteAccount() async {
    final user = state.user;
    if (user == null) return false;

    state = state.withLoading();
    try {
      _logger.i('Initiating account deletion for user: ${user.id}');

      // 1. Delete account records on the backend
      await _authApiService.deleteAccount(user.id);

      // 2. Clear all local storage, SQLite database, and caches
      await _localStorageService.clearLocalData();

      // 3. Sign out of identity provider & Supabase
      try {
        await _identityProvider.signOut();
      } catch (_) {}
      try {
        await _client.auth.signOut();
      } catch (_) {}

      // 4. Reset state to unauthenticated
      state = AuthState.initial;
      _logEvent('delete_account', {'user_id': user.id, 'status': 'success'});
      return true;
    } catch (e, st) {
      _logger.e('Account deletion failed', error: e, stackTrace: st);
      state = state.withError('Failed to delete account. Please try again.');
      return false;
    }
  }

  Future<model.User?> refreshCurrentUserProfile() async {
    final id = state.user?.id;
    final generation = _sessionGeneration;
    if (id == null || _client.auth.currentUser?.id != id || _client.auth.currentSession == null) return null;

    try {
      final updatedUser = await _authApiService.fetchProfile(id, true);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id) return null;
      await _localStorageService.persistUser(updatedUser);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id) return null;
      final hasPaid = updatedUser.registrationFeePaid;
      final skippedFee = await _localStorageService.hasSkippedRegistrationFee(id);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id) return null;
      final pendingFee =
          _requiresRegistrationFee(updatedUser) && !hasPaid && !skippedFee;
      if (state.user?.id == id) {
        state = state.update(
          AuthStateUpdate(
            user: updatedUser,
            pendingRegistrationFee: pendingFee,
          ),
        );
      }
      return updatedUser;
    } catch (e) {
      _logger.e('User profile refresh failed (${e.runtimeType})');
      return null;
    }
  }

  Future<bool> markRegistrationFeePaid({
    String? userId,
    String? paymentMethod,
    String? transactionId,
  }) async {
    final id = userId ?? state.user?.id;
    final generation = _sessionGeneration;
    if (id == null || state.user?.id != id || _client.auth.currentUser?.id != id || _client.auth.currentSession == null) return false;

    try {
      await _authApiService.markRegistrationFeePaid(
        id,
        paymentMethod: paymentMethod,
        transactionId: transactionId,
      );
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id) return false;
      final updatedUser = await _authApiService.fetchProfile(id, true);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id) return false;
      await _localStorageService.persistUser(updatedUser);
      if (_sessionGeneration != generation || _client.auth.currentUser?.id != id || state.user?.id != id) return false;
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

  Future<(bool, bool)> registerSeller({
    required String name,
    required String email,
    required String password,
    required Map<String, dynamic> sellerProfile,
  }) async {
    state = state.withLoading();
    _pendingNewUser = true;
    try {
      final (success, needsEmailConfirmation) = await _authApiService.registerSeller(
        name: name,
        email: email,
        password: password,
        sellerProfile: sellerProfile,
      );
      // Stream listener handles state update with isNewUser: true via _pendingNewUser flag if session exists
      _logEvent('sign_up', {'method': 'email', 'role': 'seller', 'success': 'true'});
      // If email confirmation is needed, reset state back to initial since we won't get a session from Supabase!
      if (needsEmailConfirmation) {
        _pendingNewUser = false;
        state = AuthState.initial;
      }
      return (success, needsEmailConfirmation);
    } catch (e) {
      _logger.e(
        'Seller registration failed (${e.runtimeType})',
        stackTrace: StackTrace.current,
      );
      _pendingNewUser = false;
      final failure = AuthFailure.fromSupabase(e);
      _logger.e('Seller signup failed (${failure.code})');
      state = AuthState.error(
        'We could not create the seller account with those details. If you already have an account, sign in or contact support.',
      );
      return (false, false);
    }
  }

  Future<bool> refreshToken() async {
    try {
      final response = await _client.auth.refreshSession();
      return response.session != null;
    } catch (e) {
      _logger.e('Token refresh failed (${e.runtimeType})');
      return false;
    }
  }

  bool get restoreComplete => state.status != AuthStatus.loading;
}

/// A no-op [IdentityProvider] used only by [AuthService.forTesting].
class _NoOpIdentityProvider implements IdentityProvider {
  @override
  Future<IdentityAuthResult> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<IdentityAuthResult> signInWithApple() => throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

/// A no-op [AuthApiService] used only by [AuthService.forTesting].
/// Passes a dummy SupabaseClient placeholder so no real network calls fire.
class _NoOpAuthApiService extends AuthApiService {
  _NoOpAuthApiService() : super(client: Supabase.instance.client);
}
