import 'package:zemen/features/profile/data/models/user.dart';

/// The authentication state of the application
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