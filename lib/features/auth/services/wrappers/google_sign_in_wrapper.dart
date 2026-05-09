import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:logger/logger.dart';

/// Custom wrapper for Google Sign In to handle race conditions and prevent "Future already completed" errors
class GoogleSignInWrapper {
  final Logger _logger = Logger();
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;

  // Flag to prevent multiple simultaneous sign in attempts
  bool _isSigningIn = false;
  bool _isInitialized = false;

  // Configure GoogleSignIn with server client ID for proper authentication
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  /// Initialize Google Sign In (must be called once before use)
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      // Let the platform-specific Firebase/Google config files supply client
      // IDs. Passing explicit IDs here can override the generated values and
      // trigger account reauth failures on Android.
      await _googleSignIn.initialize();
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

      final GoogleSignInAccount googleUser = await _authenticateWithRetry();

      // Get Google authentication tokens (getter is synchronous in this plugin)
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final String? idToken = googleAuth.idToken;

      if (idToken == null || idToken.isEmpty) {
        // No ID token available — this commonly indicates a configuration issue
        // (missing SHA fingerprints or incorrect client IDs). Provide a clear
        // actionable error message for the developer/user.
        return GoogleSignInResult(
          success: false,
          errorMessage:
              'Google did not return an ID token. Ensure your Android SHA-1/256 fingerprints are registered and google-services.json / GoogleService-Info.plist match the Firebase project.',
          idToken: null,
          accessToken: null,
          displayName: googleUser.displayName,
          email: googleUser.email,
          photoUrl: googleUser.photoUrl,
        );
      }

      // Create Firebase credential using the ID token
      final firebase_auth.AuthCredential credential =
          firebase_auth.GoogleAuthProvider.credential(idToken: idToken);

      // Sign in to Firebase
      try {
        final userCredential = await _firebaseAuth.signInWithCredential(credential);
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

        // Force refresh so backend gets a fresh Firebase token.
        final idToken = await user.getIdToken(true);
        _logTokenClaimsForDebug(idToken);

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

  void _logTokenClaimsForDebug(String? idToken) {
    if (idToken == null || idToken.isEmpty) {
      _logger.w('Firebase ID token is empty after Google sign-in');
      return;
    }

    try {
      final parts = idToken.split('.');
      if (parts.length != 3) {
        _logger.w('Firebase ID token has unexpected JWT format');
        return;
      }

      final payload = _decodeBase64Url(parts[1]);
      final Map<String, dynamic> claims =
          jsonDecode(payload) as Map<String, dynamic>;

      _logger.i(
        'Firebase token claims: '
        'aud=${claims['aud']}, '
        'iss=${claims['iss']}, '
        'sub=${claims['sub']}, '
        'provider=${claims['firebase'] is Map ? (claims['firebase'] as Map)['sign_in_provider'] : 'unknown'}',
      );
    } catch (e) {
      _logger.w('Failed to decode Firebase ID token claims: $e');
    }
  }

  String _decodeBase64Url(String input) {
    var normalized = input.replaceAll('-', '+').replaceAll('_', '/');
    while (normalized.length % 4 != 0) {
      normalized += '=';
    }
    return utf8.decode(base64.decode(normalized));
  }

  Future<GoogleSignInAccount> _authenticateWithRetry() async {
    try {
      return await _googleSignIn.authenticate();
    } on GoogleSignInException catch (error) {
      if (!_shouldRetryAfterReauthFailure(error)) {
        rethrow;
      }

      _logger.w(
        'Google authenticate returned an account reauth failure; '
        'resetting the session and retrying interactive authentication: $error',
      );
      await _resetGoogleSessionForRetry();

      // Retry with full interactive authentication after resetting stale
      // account state. Some Android devices only recover with this path.
      return await _googleSignIn.authenticate();
    }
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
    if (error is! GoogleSignInException ||
        error.code != GoogleSignInExceptionCode.canceled) {
      return false;
    }

    final message = error.toString().toLowerCase();
    return message.contains('reauth failed') ||
        message.contains('account reauth failed');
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
        return 'Google could not verify the selected account. Confirm Firebase Auth Google provider is enabled and Android SHA-1/SHA-256 fingerprints are registered for this app package.';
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
