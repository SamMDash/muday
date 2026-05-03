import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/auth_service.dart';
import '../screens/login_screen.dart';

/// AuthGate widget
///
/// Checks if the user is authenticated and shows the login/signup screen if not.
/// Wrap any content that requires authentication with this widget for access control.
class AuthGate extends ConsumerWidget {
  /// The child widget to display if the user is authenticated
  final Widget child;

  /// Optional message to display on the login/signup screen
  final String? message;

  const AuthGate({super.key, required this.child, this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.read(authServiceProvider.notifier);
    final authState = ref.watch(authServiceProvider);

    return FutureBuilder<void>(
      future: authService.restoreComplete,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done || authState.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authState.isAuthenticated) {
          return child;
        }

        return LoginScreen(
          initialEmail: authState.user?.email,
        );
      },
    );
  }
}
