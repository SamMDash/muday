import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'wrappers/google_sign_in_wrapper.dart';

class IdentityAuthResult {
  final String idToken;
  final String? accessToken;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String provider;

  const IdentityAuthResult({
    required this.idToken,
    this.accessToken,
    required this.email,
    required this.displayName,
    required this.provider,
    this.photoUrl,
  });
}

abstract class FirebaseAuthProvider {
  Future<IdentityAuthResult> signInWithGoogle();
  Future<IdentityAuthResult> signInWithApple();
  Future<void> signOut();
}

class FirebaseAuthProviderImpl implements FirebaseAuthProvider {
  FirebaseAuthProviderImpl({
    firebase_auth.FirebaseAuth? firebaseAuth,
    GoogleSignInWrapper? googleSignInWrapper,
  }) : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
       _googleSignInWrapper = googleSignInWrapper ?? GoogleSignInWrapper();

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final GoogleSignInWrapper _googleSignInWrapper;

  bool _isUserCancelledGoogleFlow(String? message) {
    if (message == null) return false;
    final normalized = message.toLowerCase();
    return normalized.contains('canceled') ||
        normalized.contains('cancelled') ||
        normalized.contains('popup-closed-by-user');
  }

  @override
  Future<IdentityAuthResult> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = firebase_auth.GoogleAuthProvider();
      provider.addScope('email');
      provider.setCustomParameters({'prompt': 'select_account'});

      final userCredential = await _firebaseAuth.signInWithPopup(provider);
      final user = userCredential.user;
      final idToken = await user?.getIdToken();
      final credential =
          userCredential.credential as firebase_auth.OAuthCredential?;
      if (user == null || idToken == null || idToken.isEmpty) {
        throw firebase_auth.FirebaseAuthException(
          code: 'google-signin-failed',
          message: 'Failed to complete Google sign-in.',
        );
      }

      return IdentityAuthResult(
        idToken: idToken,
        accessToken: credential?.accessToken,
        email: user.email ?? '',
        displayName: user.displayName ?? user.email ?? '',
        photoUrl: user.photoURL,
        provider: 'google',
      );
    }

    final result = await _googleSignInWrapper.signIn();
    if (!result.success || result.idToken == null || result.idToken!.isEmpty) {
      final message = result.errorMessage;
      throw firebase_auth.FirebaseAuthException(
        code:
            _isUserCancelledGoogleFlow(message)
                ? 'popup-closed-by-user'
                : 'google-signin-failed',
        message: message ?? 'Google sign-in failed.',
      );
    }

    return IdentityAuthResult(
      idToken: result.idToken!,
      accessToken: result.accessToken,
      email: result.email ?? '',
      displayName: result.displayName ?? result.email ?? '',
      photoUrl: result.photoUrl,
      provider: 'google',
    );
  }

  @override
  Future<IdentityAuthResult> signInWithApple() async {
    if (kIsWeb) {
      final provider = firebase_auth.OAuthProvider('apple.com');
      provider.addScope('email');
      provider.addScope('name');

      final userCredential = await _firebaseAuth.signInWithPopup(provider);
      final user = userCredential.user;
      final idToken = await user?.getIdToken();
      if (user == null || idToken == null || idToken.isEmpty) {
        throw firebase_auth.FirebaseAuthException(
          code: 'apple-signin-failed',
          message: 'Failed to complete Apple sign-in.',
        );
      }

      return IdentityAuthResult(
        idToken: idToken,
        email: user.email ?? '',
        displayName: user.displayName ?? user.email ?? '',
        photoUrl: user.photoURL,
        provider: 'apple',
      );
    }

    if (kIsWeb || (!Platform.isIOS && !Platform.isMacOS)) {
      throw firebase_auth.FirebaseAuthException(
        code: 'apple-not-supported',
        message: 'Apple sign-in is only available on iOS/macOS.',
      );
    }

    if (!await SignInWithApple.isAvailable()) {
      throw firebase_auth.FirebaseAuthException(
        code: 'apple-not-available',
        message: 'Apple sign-in is not available on this device.',
      );
    }

    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: const [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final identityToken = appleCredential.identityToken;
    if (identityToken == null || identityToken.isEmpty) {
      throw firebase_auth.FirebaseAuthException(
        code: 'apple-token-missing',
        message: 'Failed to retrieve Apple identity token.',
      );
    }

    final credential = firebase_auth.OAuthProvider('apple.com').credential(
      idToken: identityToken,
      accessToken: appleCredential.authorizationCode,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;
    final idToken = await user?.getIdToken();
    if (user == null || idToken == null || idToken.isEmpty) {
      throw firebase_auth.FirebaseAuthException(
        code: 'apple-signin-failed',
        message: 'Failed to complete Apple sign-in.',
      );
    }

    final displayName =
        user.displayName ??
        '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'
            .trim();

    return IdentityAuthResult(
      idToken: idToken,
      email: user.email ?? '',
      displayName: displayName.isNotEmpty ? displayName : (user.email ?? ''),
      provider: 'apple',
      photoUrl: user.photoURL,
    );
  }

  @override
  Future<void> signOut() async {
    await _googleSignInWrapper.signOut();
    await _firebaseAuth.signOut();
  }
}
