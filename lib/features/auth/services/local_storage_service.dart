import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/core/services/cache/cache_service.dart';
import 'package:zemen/core/services/database/database_service.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/profile/data/models/user.dart' as model;

/// Service responsible for managing local caching, local SQLite data, 
/// image caching, and user data persistence.
class LocalStorageService {
  static const String _legacyUserDataKey = 'user_data';
  static String _userDataKey(String userId) => 'muday_profile_$userId';
  static String _pendingProfileUpdatesKey(String userId) =>
      'muday_pending_profile_updates_$userId';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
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

  /// Restore only the profile belonging to the authenticated Supabase user.
  /// A local profile is never treated as proof of authentication.
  Future<model.User?> loadUser(String userId) async {
    if (userId.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final scoped = await _secureStorage.read(key: _userDataKey(userId));
    if (scoped != null) {
      try {
        final user = model.User.fromJson(
          Map<String, dynamic>.from(json.decode(scoped) as Map),
        );
        if (user.id == userId) return user;
        await _secureStorage.delete(key: _userDataKey(userId));
        return null;
      } catch (_) {
        await _secureStorage.delete(key: _userDataKey(userId));
      }
    }

    // Migrate the old unscoped profile only when its embedded account ID
    // exactly matches the authenticated Supabase session.
    final legacy = prefs.getString(_legacyUserDataKey);
    if (legacy == null) return null;
    try {
      final user = model.User.fromJson(
        Map<String, dynamic>.from(json.decode(legacy) as Map),
      );
      if (user.id != userId) {
        await prefs.remove(_legacyUserDataKey);
        return null;
      }
      await persistUser(user);
      await prefs.remove(_legacyUserDataKey);
      return user;
    } catch (_) {
      await prefs.remove(_legacyUserDataKey);
      return null;
    }
  }

  /// Persist the profile under its account ID to prevent account crossover.
  Future<void> persistUser(model.User user) async {
    await _secureStorage.write(
      key: _userDataKey(user.id),
      value: json.encode(user.toJson()),
    );
  }

  /// Merge pending profile edits into a secure, account-keyed retry record.
  /// This queue intentionally lives in secure storage rather than the generic
  /// SQLite outbox because profile fields contain personal information.
  Future<void> mergePendingProfileUpdates(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    if (userId.isEmpty || updates.isEmpty) return;
    final key = _pendingProfileUpdatesKey(userId);
    final stored = await _secureStorage.read(key: key);
    final pending = stored == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(json.decode(stored) as Map);
    for (final entry in updates.entries) {
      if (entry.key == 'seller_profile' && entry.value is Map) {
        final existingSeller = pending['seller_profile'] is Map
            ? Map<String, dynamic>.from(pending['seller_profile'] as Map)
            : <String, dynamic>{};
        existingSeller.addAll(
          Map<String, dynamic>.from(entry.value as Map),
        );
        pending['seller_profile'] = existingSeller;
      } else {
        pending[entry.key] = entry.value;
      }
    }
    await _secureStorage.write(key: key, value: json.encode(pending));
  }

  Future<Map<String, dynamic>> loadPendingProfileUpdates(
    String userId,
  ) async {
    if (userId.isEmpty) return <String, dynamic>{};
    final stored = await _secureStorage.read(
      key: _pendingProfileUpdatesKey(userId),
    );
    if (stored == null || stored.isEmpty) return <String, dynamic>{};
    try {
      return Map<String, dynamic>.from(json.decode(stored) as Map);
    } catch (_) {
      await _secureStorage.delete(key: _pendingProfileUpdatesKey(userId));
      return <String, dynamic>{};
    }
  }

  Future<void> clearPendingProfileUpdates(String userId) async {
    if (userId.isEmpty) return;
    await _secureStorage.delete(key: _pendingProfileUpdatesKey(userId));
  }

  /// Clean all local caches, SQLite databases, tokens, and settings during sign-out.
  Future<void> clearLocalData() async {
    await TokenStorage.deleteTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyUserDataKey);
    for (final key in prefs.getKeys().where((key) =>
        key.startsWith('user_data_') ||
        key.startsWith(_registrationFeeSkippedPrefix) ||
        key.startsWith('local_cart_items') ||
        key.startsWith('local_wishlist_items') ||
        key == 'local_notify_me_items' ||
        key == 'recently_viewed_products' ||
        key == 'recent_searches' ||
        key.startsWith('recent_searches_') ||
        key.startsWith('product_drafts_') ||
        key.startsWith('last_product_draft_') ||
        key.startsWith('user_blocked_ids_') ||
        key.startsWith('pending_order_idempotency_'))) {
      await prefs.remove(key);
    }
    final secureValues = await _secureStorage.readAll();
    for (final key in secureValues.keys.where((key) =>
        key.startsWith('muday_profile_') ||
        key.startsWith('muday_pending_profile_updates_'))) {
      await _secureStorage.delete(key: key);
    }
    await AppDatabase.instance.clearAllUserData();
    await DatabaseService.instance.clearAllData();
    await CacheService.clearAll();
    await ImageCacheManager.instance.clearCache();
    await DataPreloader.clearPreloadedData();
  }
}
