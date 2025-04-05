// This file provides backward compatibility for code that uses the old auth provider
// It's a bridge to migrate from the old auth implementation to the new consolidated one
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/authentication/core/auth_service.dart';
import '../services/authentication/core/auth_state.dart';

// DEPRECATED: Use authServiceProvider from services/authentication/core/auth_service.dart instead
// This provider exists only for backward compatibility during migration
final authProvider = Provider<AuthState>((ref) {
  // Redirect to the new auth service
  return ref.watch(authServiceProvider);
});

// Example usage for migration:
// 
// Old code:
// final authState = ref.watch(authProvider);
// if (authState.isAuthenticated) { ... }
//
// New code:
// final authState = ref.watch(authServiceProvider);
// if (authState.isAuthenticated) { ... }
//
// Old code:
// await ref.read(authProvider.notifier).login(email, password);
//
// New code:
// await ref.read(authServiceProvider.notifier).login(email: email, password: password);
//
// Note the named parameters in the new implementation vs positional in the old one