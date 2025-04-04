import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_signup_screen.dart';

/// A widget that checks if the user is authenticated and shows the auth screen if not.
/// Wrap content that requires authentication with this widget.
class AuthGate extends ConsumerWidget {
  /// The child widget to display if the user is authenticated
  final Widget child;
  
  /// Optional message to display on the login/signup screen
  final String? message;

  const AuthGate({
    Key? key,
    required this.child,
    this.message,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    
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