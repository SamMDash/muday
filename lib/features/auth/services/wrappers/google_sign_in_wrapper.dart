import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:logger/logger.dart';

import 'package:zemen/app/config/config.dart';

/// Custom wrapper for Google Sign In to handle race conditions and prevent "Future already completed" errors
class GoogleSignInWrapper {
  final Logger _logger = Logger();
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  // Flag to prevent multiple simultaneous sign in attempts
  bool _isSigningIn = false;
  bool _isInitialized = false;

  // Use GoogleSignIn singleton instance (v7.x API)
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  /// Initialize Google Sign In (must be called once before use)
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      final isApplePlatform =
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS;

      final String? clientId =
          isApplePlatform
              ? (OAuthConfig.googleIOSClientId.isNotEmpty
                  ? OAuthConfig.googleIOSClientId
                  : null)
              : null;

      final String? serverClientId =
          OAuthConfig.googleWebClientId.isNotEmpty
              ? OAuthConfig.googleWebClientId
              : null;

      await _googleSignIn.initialize(
        clientId: clientId,
        serverClientId: serverClientId,
      );
      _isInitialized = true;
      _logger.d('GoogleSignIn initialized');
    }
  }

  /// Safe sign in with Google that prevents race conditions
  Future<GoogleSignInResult> signIn() async {
    // If already signing in, return to prevent duplicate attempts
    if (_isSigningIn) {
      return GoogleSignInResult(
        success: false,
        errorMessage: 'Sign in process already in progress',
        idToken: null,
        accessToken: null,
        displayName: null,
        email: null,
        photoUrl: null,
      );
    }

    try {
      _isSigningIn = true;
      _logger.d('Starting safe Google sign-in');

      // Ensure GoogleSignIn is initialized
      await _ensureInitialized();

      // Use the new authenticate API and retry once when Google Play services
      // returns account reauth errors that often surface as cancellation.
      final GoogleSignInAccount googleUser = await _authenticateWithRetry();

      // Get Google authentication tokens (no await needed in v7.x)
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      // Create Firebase credential using the ID token directly
      final credential = firebase_auth.GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        // Note: accessToken may not be available in GoogleSignIn 7.x
      );

      // Sign in to Firebase
      try {
        final userCredential = await _firebaseAuth.signInWithCredential(
          credential,
        );
        final user = userCredential.user;

        if (user == null) {
          return GoogleSignInResult(
            success: false,
            errorMessage: 'Failed to authenticate with Google',
            idToken: null,
            accessToken: null,
            displayName: null,
            email: null,
            photoUrl: null,
          );
        }

        // Get id token for backend authentication (use Firebase token)
        final idToken = await user.getIdToken();

        return GoogleSignInResult(
          success: true,
          errorMessage: null,
          idToken: idToken,
          accessToken: null,
          displayName: user.displayName,
          email: user.email,
          photoUrl: user.photoURL,
        );
      } on firebase_auth.FirebaseAuthException catch (e) {
        String errorMessage = _getFirebaseErrorMessage(e, 'Google');
        _logger.e('Firebase auth exception: $e');

        return GoogleSignInResult(
          success: false,
          errorMessage: errorMessage,
          idToken: null,
          accessToken: null,
          displayName: null,
          email: null,
          photoUrl: null,
        );
      }
    } catch (e) {
      _logger.e('Error in Google sign in wrapper: $e');
      return GoogleSignInResult(
        success: false,
        errorMessage: _getGoogleSignInErrorMessage(e),
        idToken: null,
        accessToken: null,
        displayName: null,
        email: null,
        photoUrl: null,
      );
    } finally {
      _isSigningIn = false;
    }
  }

  Future<GoogleSignInAccount> _authenticateWithRetry() async {
    const maxAttempts = 3;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _googleSignIn.authenticate();
      } catch (e) {
        if (!_shouldRetryAfterReauthFailure(e) || attempt == maxAttempts) {
          rethrow;
        }

        _logger.w(
          'Recoverable Google reauth failure (attempt $attempt/$maxAttempts): $e',
        );
        await _resetGoogleSessionForRetry();
      }
    }

    throw StateError('Google authentication retry exhausted unexpectedly.');
  }

  Future<void> _resetGoogleSessionForRetry() async {
    await _googleSignIn.signOut();
    try {
      await _googleSignIn.disconnect();
    } catch (disconnectError) {
      _logger.w('Google disconnect failed during retry: $disconnectError');
    }
  }

  bool _shouldRetryAfterReauthFailure(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('reauth failed') ||
        message.contains('account reauth failed') ||
        message.contains('google signin exception.canceled');
  }

  /// Sign out from Google
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
    } catch (e) {
      _logger.e('Error signing out: $e');
    }
  }

  /// Get user-friendly error message for Firebase auth errors
  String _getFirebaseErrorMessage(
    firebase_auth.FirebaseAuthException e,
    String provider,
  ) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email address but different sign-in credentials.';
      case 'invalid-credential':
        return 'Your $provider credentials are invalid or expired. Please try again.';
      case 'operation-not-allowed':
        return '$provider sign-in is not enabled. Please contact support.';
      case 'user-disabled':
        return 'Your account has been disabled. Please contact support.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection and try again.';
      case 'timeout':
        return 'The operation has timed out. Please try again.';
      case 'popup-closed-by-user':
        return 'The sign-in popup was closed before completing authentication.';
      default:
        return e.message ??
            "An error occurred during $provider sign-in. Please try again.";
    }
  }

  String _getGoogleSignInErrorMessage(Object e) {
    if (e is GoogleSignInException) {
      final details = e.toString().toLowerCase();
      if (details.contains('reauth failed') ||
          details.contains('account reauth failed')) {
        return 'Google could not verify the selected account. Please try again.';
      }
      if (details.contains('canceled')) {
        return 'Google sign-in could not be completed. Please try again.';
      }
      if (details.contains('network')) {
        return 'Network error during Google sign-in. Please check your internet connection and try again.';
      }
      return e.description ?? 'Google sign-in failed. Please try again.';
    }

    return e.toString();
  }
}

/// Result class for Google Sign In operation
class GoogleSignInResult {
  final bool success;
  final String? errorMessage;
  final String? idToken;
  final String? accessToken;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  GoogleSignInResult({
    required this.success,
    required this.errorMessage,
    required this.idToken,
    required this.accessToken,
    required this.displayName,
    required this.email,
    required this.photoUrl,
  });
}
