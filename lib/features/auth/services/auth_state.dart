import 'package:zemen/features/profile/data/models/user.dart';
import 'package:meta/meta.dart';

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
  final String? token;  // Adding token field
  
  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.errorMessage,
    this.tokenExpiry,
    this.token,
  });
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthState &&
          runtimeType == other.runtimeType &&
          isLoading == other.isLoading &&
          isAuthenticated == other.isAuthenticated &&
          user == other.user &&
          errorMessage == other.errorMessage &&
          tokenExpiry == other.tokenExpiry &&
          token == other.token;

  @override
  int get hashCode => Object.hash(
    isLoading,
    isAuthenticated,
    user,
    errorMessage,
    tokenExpiry,
    token,
  );
  
  /// Creates a copy of this state with the given fields replaced
  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    User? user,
    String? errorMessage,
    DateTime? tokenExpiry,
    String? token,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
      tokenExpiry: tokenExpiry ?? this.tokenExpiry,
      token: token ?? this.token,
    );
  }
  
  /// The initial unauthenticated state
  static AuthState get initial => const AuthState();
  
  /// State when authentication is in progress
  static AuthState get loading => const AuthState(isLoading: true);
  
  /// State when an error occurred during authentication
  static AuthState withError(String message) => AuthState(errorMessage: message);
  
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
  
  @override
  String toString() {
    return 'AuthState(isLoading: $isLoading, isAuthenticated: $isAuthenticated, '
           'user: ${user?.email}, errorMessage: $errorMessage, tokenExpiry: $tokenExpiry, '
           'hasToken: ${token != null})';
  }
}