import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/persistence/local_persistence_manager.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/profile/data/models/user.dart' as model;

/// Service responsible for managing local caching, local SQLite data, 
/// image caching, and user data persistence.
class LocalStorageService {
  static const String _userDataKey = 'user_data';
  static const String _registrationFeeSkippedPrefix = 'registration_fee_skipped_';

  String _registrationFeeSkippedKey(String userId) =>
      '$_registrationFeeSkippedPrefix$userId';

  /// Check if the user has opted to skip the registration fee page.
  Future<bool> hasSkippedRegistrationFee(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_registrationFeeSkippedKey(userId)) ?? false;
  }

  /// Mark whether the user skipped the registration fee page.
  Future<void> setRegistrationFeeSkipped(String userId, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_registrationFeeSkippedKey(userId), value);
  }

  /// Persist the strongly typed user object locally for offline caching.
  Future<void> persistUser(model.User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, json.encode(user.toJson()));
  }

  /// Clean all local caches, SQLite databases, tokens, and settings during sign-out.
  Future<void> clearLocalData() async {
    await TokenStorage.deleteTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userDataKey);
    await AppDatabase.instance.clearAllUserData();
    await LocalPersistenceManager.instance.clearAllCache();
    await ImageCacheManager.instance.clearCache();
  }
}
