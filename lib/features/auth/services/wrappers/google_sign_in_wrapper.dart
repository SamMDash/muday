import 'dart:async';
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

  // Use GoogleSignIn singleton instance (v7.x API)
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  /// Initialize Google Sign In (must be called once before use)
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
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

      // Use the new authenticate API
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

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
          displayName: null,
          email: null,
          photoUrl: null,
        );
      }
    } catch (e) {
      _logger.e('Error in Google sign in wrapper: $e');
      return GoogleSignInResult(
        success: false,
        errorMessage: e.toString(),
        idToken: null,
        displayName: null,
        email: null,
        photoUrl: null,
      );
    } finally {
      _isSigningIn = false;
    }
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
}

/// Result class for Google Sign In operation
class GoogleSignInResult {
  final bool success;
  final String? errorMessage;
  final String? idToken;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  GoogleSignInResult({
    required this.success,
    required this.errorMessage,
    required this.idToken,
    required this.displayName,
    required this.email,
    required this.photoUrl,
  });
}
