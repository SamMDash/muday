
class UserCanceledSignInException implements Exception {
  const UserCanceledSignInException();
}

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

abstract class IdentityProvider {
  Future<IdentityAuthResult> signInWithGoogle();
  Future<IdentityAuthResult> signInWithApple();
  Future<void> signOut();
}
