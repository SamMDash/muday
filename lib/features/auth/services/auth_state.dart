import 'package:zemen/features/profile/data/models/user.dart';
import 'package:flutter/foundation.dart';

/// Parameters for updating AuthState
@immutable
class AuthStateUpdate {
  final bool? isLoading;
  final bool? isAuthenticated;
  final User? user;
  final String? errorMessage;
  final DateTime? tokenExpiry;
  final String? token;
  final bool? pendingRegistrationFee;
  final bool? isNewUser;
  final bool? isPasswordRecovery;

  const AuthStateUpdate({
    this.isLoading,
    this.isAuthenticated,
    this.user,
    this.errorMessage,
    this.tokenExpiry,
    this.token,
    this.pendingRegistrationFee,
    this.isNewUser,
    this.isPasswordRecovery,
  });
}

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

/// The authentication state of the application
///
/// Holds all relevant authentication info, including loading, error, user, and token data.
@immutable
class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final User? user;
  final String? errorMessage;
  final DateTime? tokenExpiry;
  final String? token; // Adding token field
  final bool pendingRegistrationFee; // User logged in but hasn't paid registration fee
  final bool isNewUser; // Flag to indicate if the user just signed up
  final bool isPasswordRecovery;

  AuthStatus get status {
    if (isLoading) return AuthStatus.loading;
    if (isAuthenticated) return AuthStatus.authenticated;
    if (errorMessage != null) return AuthStatus.error;
    return AuthStatus.unauthenticated;
  }

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.errorMessage,
    this.tokenExpiry,
    this.token,
    this.pendingRegistrationFee = false,
    this.isNewUser = false,
    this.isPasswordRecovery = false,
  });
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AuthState) return false;

    return isLoading == other.isLoading &&
        isAuthenticated == other.isAuthenticated &&
        user == other.user &&
        errorMessage == other.errorMessage &&
        tokenExpiry == other.tokenExpiry &&
        token == other.token &&
        pendingRegistrationFee == other.pendingRegistrationFee &&
        isNewUser == other.isNewUser &&
        isPasswordRecovery == other.isPasswordRecovery;
  }

  @override
  int get hashCode => Object.hash(
    isLoading,
    isAuthenticated,
    user,
    errorMessage,
    tokenExpiry,
    token,
    pendingRegistrationFee,
    isNewUser,
    isPasswordRecovery,
  );

  /// Creates a copy of this state using an update object
  AuthState update(AuthStateUpdate updates) {
    return AuthState(
      isLoading: updates.isLoading ?? isLoading,
      isAuthenticated: updates.isAuthenticated ?? isAuthenticated,
      user: updates.user ?? user,
      errorMessage: updates.errorMessage ?? errorMessage,
      tokenExpiry: updates.tokenExpiry ?? tokenExpiry,
      token: updates.token ?? token,
      pendingRegistrationFee:
          updates.pendingRegistrationFee ?? pendingRegistrationFee,
      isNewUser: updates.isNewUser ?? isNewUser,
      isPasswordRecovery: updates.isPasswordRecovery ?? isPasswordRecovery,
    );
  }

  /// Creates a copy with authentication data
  AuthState withAuth({
    required User user,
    required String token,
    DateTime? tokenExpiry,
  }) {
    return update(
      AuthStateUpdate(
        isLoading: false,
        isAuthenticated: true,
        user: user,
        token: token,
        tokenExpiry: tokenExpiry,
        errorMessage: null,
      ),
    );
  }

  /// Creates a copy with loading state
  AuthState withLoading([bool loading = true]) {
    return update(AuthStateUpdate(isLoading: loading, errorMessage: null));
  }

  /// Creates a copy with error state
  AuthState withError(String error) {
    return update(AuthStateUpdate(isLoading: false, errorMessage: error));
  }

  /// Creates a copy with logout state
  AuthState withLogout() {
    return update(
      AuthStateUpdate(
        isLoading: false,
        isAuthenticated: false,
        user: null,
        token: null,
        tokenExpiry: null,
        errorMessage: null,
        pendingRegistrationFee: false,
        isPasswordRecovery: false,
      ),
    );
  }

  /// The initial unauthenticated state
  static AuthState get initial => const AuthState();

  /// State when authentication is in progress
  static AuthState get loading => const AuthState(isLoading: true);

  /// State when an error occurred during authentication
  static AuthState error(String message) => AuthState(errorMessage: message);

  /// Check if token is expired
  bool get isTokenExpired {
    if (tokenExpiry == null) return true;
    return DateTime.now().isAfter(tokenExpiry!);
  }

  /// Time until token expiry in seconds (negative if expired)
  int get secondsUntilExpiry {
    if (tokenExpiry == null) return -1;
    return tokenExpiry!.difference(DateTime.now()).inSeconds;
  }

  /// User is logged in but has intentionally skipped fee payment.
  bool get hasLimitedAccess {
    final currentUser = user;
    if (!isAuthenticated || currentUser == null) {
      return false;
    }
    return currentUser.role.toLowerCase() == 'buyer' &&
        !currentUser.registrationFeePaid &&
        !pendingRegistrationFee;
  }

  @override
  String toString() {
    return 'AuthState(isLoading: $isLoading, isAuthenticated: $isAuthenticated, '
        'user: ${user?.email}, errorMessage: $errorMessage, tokenExpiry: $tokenExpiry, '
        'hasToken: ${token != null})';
  }
}
