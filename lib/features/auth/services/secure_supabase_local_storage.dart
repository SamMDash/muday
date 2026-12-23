import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Secure persistence adapter for the Supabase mobile session.
///
/// Supabase's default Flutter adapter stores the session in preferences. This
/// adapter moves the complete serialized session (including the rotating
/// refresh token) into Android Keystore / iOS Keychain-backed storage.
class SecureSupabaseLocalStorage extends LocalStorage {
  SecureSupabaseLocalStorage({required this.persistSessionKey});

  final String persistSessionKey;
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  @override
  Future<void> initialize() async {
    // Migrate the existing v2 SharedPreferences session without signing users
    // out on upgrade. The project-scoped key matches Supabase's default key.
    final preferences = await SharedPreferences.getInstance();
    final secureSession = await _secureStorage.read(key: persistSessionKey);
    final legacySession = preferences.getString(persistSessionKey);

    if (secureSession == null && legacySession != null && legacySession.isNotEmpty) {
      await _secureStorage.write(
        key: persistSessionKey,
        value: legacySession,
      );
    }
    if (legacySession != null) {
      await preferences.remove(persistSessionKey);
    }
  }

  @override
  Future<String?> accessToken() => _secureStorage.read(key: persistSessionKey);

  @override
  Future<bool> hasAccessToken() async =>
      await _secureStorage.read(key: persistSessionKey) != null;

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _secureStorage.write(
      key: persistSessionKey,
      value: persistSessionString,
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(persistSessionKey);
  }

  @override
  Future<void> removePersistedSession() async {
    await _secureStorage.delete(key: persistSessionKey);
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(persistSessionKey);
  }
}
