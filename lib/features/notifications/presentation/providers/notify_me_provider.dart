import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../../auth/services/auth_service.dart';
import '../../utils/notify_me_storage.dart';

class NotifyMeState {
  final bool isLoading;
  final List<NotifyMeItem> items;
  final String? error;

  NotifyMeState({this.isLoading = false, this.items = const [], this.error});

  int get itemCount => items.length;

  bool isInNotifyMeList(String productId, [String? size]) {
    if (productId.isEmpty) return false;
    return items.any(
      (item) => item.productId == productId && item.size == size,
    );
  }
}

final notifyMeProvider =
    StateNotifierProvider<NotifyMeNotifier, NotifyMeState>((ref) {
  return NotifyMeNotifier(ref);
});

class NotifyMeNotifier extends StateNotifier<NotifyMeState> {
  NotifyMeNotifier(this._ref) : super(NotifyMeState()) {
    _authSubscription = _client.auth.onAuthStateChange.listen((event) {
      _generation++;
      state = NotifyMeState();
      if (event.session != null) {
        unawaited(fetchNotifyMeList());
      }
    });
    unawaited(fetchNotifyMeList());
  }

  final Ref _ref;
  final supabase.SupabaseClient _client = supabase.Supabase.instance.client;
  StreamSubscription<supabase.AuthState>? _authSubscription;
  int _generation = 0;

  String? get _activeOwner {
    final auth = _client.auth;
    if (auth.currentSession == null) return null;
    return auth.currentUser?.id;
  }

  bool _isCurrent(String owner, int generation) =>
      mounted &&
      generation == _generation &&
      _activeOwner == owner &&
      _ref.read(authServiceProvider).isAuthenticated &&
      _ref.read(authServiceProvider).user?.id == owner;

  @override
  void dispose() {
    _generation++;
    _authSubscription?.cancel();
    super.dispose();
  }

  void clearError() {
    state = NotifyMeState(items: state.items);
  }

  Future<void> fetchNotifyMeList() async {
    final owner = _activeOwner;
    final generation = ++_generation;
    if (owner == null ||
        !_ref.read(authServiceProvider).isAuthenticated ||
        _ref.read(authServiceProvider).user?.id != owner) {
      state = NotifyMeState();
      return;
    }

    state = NotifyMeState(isLoading: true, items: state.items);
    var localItems = <NotifyMeItem>[];
    try {
      localItems = await NotifyMeStorage.getLocalNotifyMeList(userId: owner);
      if (!_isCurrent(owner, generation)) return;
      state = NotifyMeState(isLoading: true, items: localItems);
    } catch (_) {
      // Continue to the remote source if the local snapshot is unavailable.
    }

    try {
      final response = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', owner)
          .maybeSingle();
      if (!_isCurrent(owner, generation)) return;

      if (response != null && response['notify_me_items'] is List) {
        final serverItems = (response['notify_me_items'] as List)
            .map((json) {
              try {
                return NotifyMeItem.fromJson(Map<String, dynamic>.from(json));
              } catch (_) {
                return null;
              }
            })
            .whereType<NotifyMeItem>()
            .toList();
        final mergedItems = await NotifyMeStorage.mergeWithServerNotifyMeList(
          serverItems,
          userId: owner,
        );
        if (!_isCurrent(owner, generation)) return;
        await NotifyMeStorage.saveLocalNotifyMeList(
          mergedItems,
          userId: owner,
        );
        if (!_isCurrent(owner, generation)) return;
        state = NotifyMeState(items: mergedItems);
      } else {
        state = NotifyMeState(items: localItems);
      }
    } catch (error) {
      if (!_isCurrent(owner, generation)) return;
      state = NotifyMeState(
        error: localItems.isEmpty ? 'Connection error' : null,
        items: localItems,
      );
    }
  }

  Future<void> addToNotifyMeList(NotifyMeItem item) async {
    final authState = _ref.read(authServiceProvider);
    final owner = _activeOwner;
    if (!authState.isAuthenticated || owner == null || authState.user?.id != owner) {
      state = NotifyMeState(
        error: 'Please sign in to set up restock alerts.',
        items: state.items,
      );
      return;
    }

    final generation = _generation;
    try {
      await NotifyMeStorage.addToLocalNotifyMeList(item, userId: owner);
      if (!_isCurrent(owner, generation)) return;
      final localItems = await NotifyMeStorage.getLocalNotifyMeList(userId: owner);
      if (!_isCurrent(owner, generation)) return;
      state = NotifyMeState(items: localItems);

      final currentList = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', owner)
          .maybeSingle();
      if (!_isCurrent(owner, generation)) return;

      final items = currentList?['notify_me_items'] is List
          ? List<dynamic>.from(currentList!['notify_me_items'] as List)
          : <dynamic>[];
      final alreadyExists = items.any(
        (entry) =>
            entry is Map &&
            entry['productId'] == item.productId &&
            entry['size'] == item.size,
      );
      if (!alreadyExists) {
        items.add(item.toJson());
        await _client.from('wishlists').upsert({
          'user_id': owner,
          'notify_me_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'user_id');
      }
    } catch (error) {
      if (_activeOwner != owner) return;
      state = NotifyMeState(error: error.toString(), items: state.items);
    }
  }

  Future<void> removeFromNotifyMeList(String productId, [String? size]) async {
    final owner = _activeOwner;
    if (owner == null ||
        !_ref.read(authServiceProvider).isAuthenticated ||
        _ref.read(authServiceProvider).user?.id != owner) {
      state = NotifyMeState();
      return;
    }

    final generation = _generation;
    try {
      await NotifyMeStorage.removeFromLocalNotifyMeList(
        productId,
        size: size,
        userId: owner,
      );
      if (!_isCurrent(owner, generation)) return;
      final localItems = await NotifyMeStorage.getLocalNotifyMeList(userId: owner);
      if (!_isCurrent(owner, generation)) return;
      state = NotifyMeState(items: localItems);

      final currentList = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', owner)
          .maybeSingle();
      if (!_isCurrent(owner, generation)) return;
      if (currentList?['notify_me_items'] is List) {
        final items = List<dynamic>.from(currentList!['notify_me_items'] as List)
          ..removeWhere(
            (entry) =>
                entry is Map &&
                entry['productId'] == productId &&
                entry['size'] == size,
          );
        await _client.from('wishlists').upsert({
          'user_id': owner,
          'notify_me_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'user_id');
      }
    } catch (error) {
      if (_activeOwner != owner) return;
      state = NotifyMeState(error: error.toString(), items: state.items);
    }
  }

  Future<void> syncLocalNotifyMeListToServer() async {
    final owner = _activeOwner;
    if (owner == null ||
        !_ref.read(authServiceProvider).isAuthenticated ||
        _ref.read(authServiceProvider).user?.id != owner) {
      return;
    }
    final generation = _generation;
    try {
      final localItems = await NotifyMeStorage.getLocalNotifyMeList(userId: owner);
      if (!_isCurrent(owner, generation) || localItems.isEmpty) return;
      await _client.from('wishlists').upsert({
        'user_id': owner,
        'notify_me_items': localItems.map((item) => item.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id');
      if (!_isCurrent(owner, generation)) return;
      await fetchNotifyMeList();
    } catch (_) {
      // Retain the account-scoped SQLite snapshot for the next sync attempt.
    }
  }
}
