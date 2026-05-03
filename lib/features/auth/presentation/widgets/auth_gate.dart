import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/auth_service.dart';
import '../screens/login_signup_screen.dart';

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
    // Use the new unified auth service instead of the old auth provider
    final authState = ref.watch(authServiceProvider);

    if (authState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // If authenticated, show the child content
    if (authState.isAuthenticated) {
      return child;
    }

    // If not authenticated, show the login/signup screen
    return LoginSignupScreen(
      message: message ?? 'Please log in or sign up to continue',
    );
  }
}
