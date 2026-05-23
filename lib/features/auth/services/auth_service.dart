import 'package:flutter_riverpod/flutter_riverpod.dart';
export 'auth_state.dart';
import 'auth_state.dart';
import 'session_manager.dart';

/// Provider kept for backwards compatibility with existing UI imports.
final authServiceProvider = StateNotifierProvider<AuthService, AuthState>((ref) {
  return AuthService();
});

/// Compatibility wrapper so existing imports and usages stay unchanged.
class AuthService extends SessionManager {
  AuthService() : super();
}
