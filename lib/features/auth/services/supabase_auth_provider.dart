import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'identity_provider.dart';
import 'package:zemen/app/config/config.dart';

/// Supabase-backed implementation of the app's social sign-in contract.
///
/// Google uses the native Google Sign-In SDK on web and mobile, then exchanges
/// the resulting ID token with Supabase.
/// Apple uses native Sign in with Apple on iOS/macOS and Supabase OAuth on web.
class SupabaseAuthProvider implements IdentityProvider {
  SupabaseAuthProvider();

  GoogleSignIn get _googleSignIn => GoogleSignIn.instance;

  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;

    if (OAuthConfig.googleWebClientId.isEmpty) {
      throw StateError(
        'Google Sign-In is not configured. Provide GOOGLE_WEB_CLIENT_ID.',
      );
    }

    if (kIsWeb) {
      await _googleSignIn.initialize(clientId: OAuthConfig.googleWebClientId);
    } else if (Platform.isIOS || Platform.isMacOS) {
      await _googleSignIn.initialize(
        clientId: OAuthConfig.googleIOSClientId,
        serverClientId: OAuthConfig.googleWebClientId,
      );
    } else if (Platform.isAndroid) {
      // For Android, we must use the Web Client ID as serverClientId 
      // to get an ID token that Supabase can verify.
      await _googleSignIn.initialize(
        serverClientId: OAuthConfig.googleWebClientId,
      );
    } else {
      throw UnsupportedError(
        'Google sign-in is not supported on this platform.',
      );
    }

    _googleInitialized = true;
  }

  Future<IdentityAuthResult> _exchangeSupabaseSession({
    required AuthResponse response,
    required String provider,
  }) async {
    final session = response.session;
    final user = response.user;

    if (session == null) {
      throw StateError(
        'Supabase did not return a session for $provider sign-in.',
      );
    }

    final supabaseUser = user ?? session.user;
    return IdentityAuthResult(
      idToken: session.accessToken,
      accessToken: session.refreshToken,
      email: supabaseUser.email ?? '',
      displayName:
          supabaseUser.userMetadata?['full_name']?.toString() ??
          supabaseUser.userMetadata?['name']?.toString() ??
          supabaseUser.email ??
          '',
      photoUrl:
          supabaseUser.userMetadata?['avatar_url']?.toString() ??
          supabaseUser.userMetadata?['picture']?.toString(),
      provider: provider,
    );
  }

  Future<IdentityAuthResult> _awaitSupabaseSession(String provider) async {
    final supabase = Supabase.instance.client;
    final session = supabase.auth.currentSession;
    if (session != null) {
      return _exchangeSupabaseSession(
        response: AuthResponse(session: session),
        provider: provider,
      );
    }

    final completer = Completer<IdentityAuthResult>();
    late final StreamSubscription<AuthState> subscription;
    subscription = supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn && !completer.isCompleted) {
        final nextSession = data.session ?? supabase.auth.currentSession;
        if (nextSession != null) {
          completer.complete(
            _exchangeSupabaseSession(
              response: AuthResponse(session: nextSession),
              provider: provider,
            ),
          );
        }
      }
    });

    try {
      return await completer.future.timeout(const Duration(seconds: 60));
    } finally {
      await subscription.cancel();
    }
  }

  @override
  Future<IdentityAuthResult> signInWithGoogle() async {
    final supabase = Supabase.instance.client;

    if (kIsWeb) {
      // On web, the google_sign_in package requires rendering Google's
      // sign-in button widget. To avoid that requirement we use Supabase's
      // OAuth flow which opens a popup and writes the session back to the app.
      final oAuthResponse = await supabase.auth.getOAuthSignInUrl(
        provider: OAuthProvider.google,
        // GitHub Pages is served from a repository subpath.  Explicitly
        // returning to the configured app URL prevents Supabase from falling
        // back to a different default Site URL after OAuth completes.
        redirectTo: SupabaseConfig.webOrigin,
      );

      await launchUrl(
        Uri.parse(oAuthResponse.url),
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',
      );

      return _awaitSupabaseSession('google');
    }

    await _ensureGoogleInitialized();

    const scopes = ['email', 'openid', 'profile'];
    GoogleSignInAccount? googleAccount;
    try {
      googleAccount = await _googleSignIn.authenticate(scopeHint: scopes);
    } on GoogleSignInException catch (e) {
      final details = e.description ?? e.toString();
      debugPrint('Google sign-in exception (${e.code}): $details');

      if (e.code == GoogleSignInExceptionCode.canceled) {
        // Android Credential Manager can report OAuth configuration failures
        // as "canceled" after the user selects an account. Do not silently
        // convert that case into a normal user cancellation.
        if (Platform.isAndroid) {
          throw StateError(
            'Android Google sign-in was canceled by Credential Manager. '
            'If you selected an account, verify that Google Cloud has an '
            'Android OAuth client for the exact package ID and signing SHA-1 '
            'of this build (debug: com.mudayshop.app.debug; release: '
            'com.mudayshop.app). Details: $details',
          );
        }
        throw const UserCanceledSignInException();
      }
      rethrow;
    }

    final googleAuth = googleAccount.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google did not return an ID token.');
    }

    // Supabase requires Google's access token as well as the ID token for
    // native Google sign-in. Check existing authorization first, then request
    // the scopes explicitly if this account has not granted them yet.
    final authorizationClient = googleAccount.authorizationClient;
    String? accessToken;
    try {
      accessToken = (await authorizationClient
              .authorizationForScopes(scopes))
          ?.accessToken;
    } catch (e) {
      debugPrint('Existing Google scope authorization unavailable: $e');
    }

    if (accessToken == null || accessToken.isEmpty) {
      final authorization =
          await authorizationClient.authorizeScopes(scopes);
      accessToken = authorization.accessToken;
    }

    if (accessToken.isEmpty) {
      throw StateError(
        'Google did not grant the required access token. Check the Android '
        'OAuth client ID, signing certificate SHA-1, and Google consent scopes.',
      );
    }

    final response = await Supabase.instance.client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );

    return _exchangeSupabaseSession(response: response, provider: 'google');
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256OfString(String input) {
    final bytes = utf8.encode(input);
    return sha256.convert(bytes).toString();
  }

  @override
  Future<IdentityAuthResult> signInWithApple() async {
    final supabase = Supabase.instance.client;

    if (kIsWeb) {
      // Web Apple sign-in is handled by Supabase OAuth so the browser popup can
      // complete the flow and write the session back to the app.
      final oAuthResponse = await supabase.auth.getOAuthSignInUrl(
        provider: OAuthProvider.apple,
        redirectTo: SupabaseConfig.webOrigin,
      );

      await launchUrl(
        Uri.parse(oAuthResponse.url),
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',
      );

      return _awaitSupabaseSession('apple');
    }

    if (!await SignInWithApple.isAvailable()) {
      throw StateError('Sign in with Apple is not available on this device.');
    }

    if (!Platform.isIOS && !Platform.isMacOS) {
      // Android/other platforms should use the Supabase OAuth web flow.
      final oAuthResponse = await supabase.auth.getOAuthSignInUrl(
        provider: OAuthProvider.apple,
        redirectTo: SupabaseConfig.webOrigin,
      );
      await launchUrl(
        Uri.parse(oAuthResponse.url),
        mode: LaunchMode.externalApplication,
      );
      return _awaitSupabaseSession('apple');
    }

    final rawNonce = _generateNonce();
    final hashedNonce = _sha256OfString(rawNonce);

    AuthorizationCredentialAppleID? credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
    } catch (e) {
      // Check if it's a cancellation error
      if (e is SignInWithAppleAuthorizationException && e.code == AuthorizationErrorCode.canceled) {
        debugPrint('Apple sign in canceled by user');
        throw const UserCanceledSignInException();
      }
      // For web and other platforms, check if it's a cancellation
      if (e.toString().toLowerCase().contains('cancel')) {
        debugPrint('Apple sign in canceled by user');
        throw const UserCanceledSignInException();
      }
      rethrow;
    }

    final idToken = credential.identityToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Apple did not return an identity token.');
    }

    final response = await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );

    return _exchangeSupabaseSession(response: response, provider: 'apple');
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}

    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Caller will handle local cleanup even if Supabase logout fails.
    }
  }
}
