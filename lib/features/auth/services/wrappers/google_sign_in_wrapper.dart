import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:logger/logger.dart';
import 'package:zemen/app/config/config.dart';

/// Custom wrapper for Google Sign In to handle race conditions and prevent "Future already completed" errors
class GoogleSignInWrapper {
  final Logger _logger = Logger();
  final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  
  // Flag to prevent multiple simultaneous sign in attempts
  bool _isSigningIn = false;
  
  // Configure Google Sign In with platform-specific settings
  final GoogleSignIn _googleSignIn = kIsWeb
      ? GoogleSignIn(clientId: OAuthConfig.googleWebClientId)
      : _isIOSPlatform()
          ? GoogleSignIn(clientId: OAuthConfig.googleIOSClientId)
          : GoogleSignIn(scopes: ['email', 'profile']);
  
  // Helper method to safely check if we're on iOS
  static bool _isIOSPlatform() {
    if (kIsWeb) return false;
    try {
      return !kIsWeb && Platform.isIOS;
    } catch (e) {
      return false;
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
        photoUrl: null
      );
    }
    
    try {
      _isSigningIn = true;
      _logger.d('Starting safe Google sign-in');
      
      // For web, we use a different approach to avoid race conditions
      if (kIsWeb) {
        return await _webSignIn();
      } else {
        return await _nativeSignIn();
      }
    } catch (e) {
      _logger.e('Error in Google sign in wrapper: $e');
      return GoogleSignInResult(
        success: false,
        errorMessage: e.toString(),
        idToken: null,
        displayName: null,
        email: null,
        photoUrl: null
      );
    } finally {
      _isSigningIn = false;
    }
  }
  
  /// Special handling for web platform to avoid race conditions
  Future<GoogleSignInResult> _webSignIn() async {
    try {
      // Use a direct sign in approach without silent sign in for web
      GoogleSignInAccount? googleUser;
      try {
        _logger.d('Attempting web sign in');
        googleUser = await _googleSignIn.signIn();
      } catch (e) {
        _logger.e('Error during web Google sign in: $e');
        return GoogleSignInResult(
          success: false, 
          errorMessage: 'Web sign in error: $e',
          idToken: null,
          displayName: null,
          email: null,
          photoUrl: null
        );
      }
      
      if (googleUser == null) {
        return GoogleSignInResult(
          success: false, 
          errorMessage: 'Sign in canceled by user',
          idToken: null,
          displayName: null,
          email: null,
          photoUrl: null
        );
      }
      
      // Get Google authentication tokens
      late GoogleSignInAuthentication googleAuth;
      try {
        googleAuth = await googleUser.authentication;
      } catch (e) {
        _logger.e('Error getting Google authentication: $e');
        return GoogleSignInResult(
          success: false, 
          errorMessage: 'Failed to get authentication tokens: $e',
          idToken: null,
          displayName: null,
          email: null,
          photoUrl: null
        );
      }
      
      // Create Firebase credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      // Sign in to Firebase
      try {
        final userCredential = await _firebaseAuth.signInWithCredential(credential);
        final user = userCredential.user;
        
        if (user == null) {
          return GoogleSignInResult(
            success: false, 
            errorMessage: 'Failed to authenticate with Google',
            idToken: null,
            displayName: null,
            email: null,
            photoUrl: null
          );
        }
        
        // Get id token for backend authentication
        final idToken = await user.getIdToken();
        
        return GoogleSignInResult(
          success: true,
          errorMessage: null,
          idToken: idToken,
          displayName: user.displayName,
          email: user.email, 
          photoUrl: user.photoURL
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
          photoUrl: null
        );
      }
    } catch (e) {
      _logger.e('Unexpected error in web Google sign in: $e');
      return GoogleSignInResult(
        success: false, 
        errorMessage: 'Unexpected error: $e',
        idToken: null,
        displayName: null,
        email: null,
        photoUrl: null
      );
    }
  }
  
  /// Native platform sign in flow
  Future<GoogleSignInResult> _nativeSignIn() async {
    try {
      // For native platforms, we can use the standard flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        return GoogleSignInResult(
          success: false, 
          errorMessage: 'Sign in canceled by user',
          idToken: null,
          displayName: null,
          email: null,
          photoUrl: null
        );
      }
      
      // Get Google authentication
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      // Create Firebase credential
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      
      // Sign in to Firebase
      try {
        final userCredential = await _firebaseAuth.signInWithCredential(credential);
        final user = userCredential.user;
        
        if (user == null) {
          return GoogleSignInResult(
            success: false, 
            errorMessage: 'Failed to authenticate with Google',
            idToken: null,
            displayName: null,
            email: null,
            photoUrl: null
          );
        }
        
        // Get id token for backend authentication
        final idToken = await user.getIdToken();
        
        return GoogleSignInResult(
          success: true,
          errorMessage: null,
          idToken: idToken,
          displayName: user.displayName,
          email: user.email,
          photoUrl: user.photoURL
        );
      } on firebase_auth.FirebaseAuthException catch (e) {
        String errorMessage = _getFirebaseErrorMessage(e, 'Google');
        
        return GoogleSignInResult(
          success: false, 
          errorMessage: errorMessage,
          idToken: null,
          displayName: null,
          email: null,
          photoUrl: null
        );
      }
    } catch (e) {
      _logger.e('Native Google sign-in error: $e');
      return GoogleSignInResult(
        success: false, 
        errorMessage: e.toString(),
        idToken: null,
        displayName: null,
        email: null,
        photoUrl: null
      );
    }
  }
  
  /// Get user-friendly error message for Firebase auth errors
  String _getFirebaseErrorMessage(firebase_auth.FirebaseAuthException e, String provider) {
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
        return e.message ?? "An error occurred during $provider sign-in. Please try again.";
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