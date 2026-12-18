import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

final notifyMeProvider = StateNotifierProvider<NotifyMeNotifier, NotifyMeState>((ref) {
  return NotifyMeNotifier(ref);
});

class NotifyMeNotifier extends StateNotifier<NotifyMeState> {
  NotifyMeNotifier(this._ref) : super(NotifyMeState()) {
    _loadInitialNotifyMeList();
  }

  final Ref _ref;
  final _client = Supabase.instance.client;

  void clearError() {
    state = NotifyMeState(items: state.items);
  }

  Future<void> _loadInitialNotifyMeList() async {
    final localItems = await NotifyMeStorage.getLocalNotifyMeList();
    if (localItems.isNotEmpty) {
      state = NotifyMeState(items: localItems);
    }
    await fetchNotifyMeList();
  }

  Future<void> fetchNotifyMeList() async {
    if (state.items.isEmpty) {
      state = NotifyMeState(isLoading: true, items: state.items);
    }

    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        final localItems = await NotifyMeStorage.getLocalNotifyMeList();
        state = NotifyMeState(items: localItems, isLoading: false);
        return;
      }

      final response = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', user.id)
          .maybeSingle();

      if (response != null && response['notify_me_items'] != null) {
        final notifyMeItems = response['notify_me_items'] as List;
        final serverItems = notifyMeItems
            .map((json) {
              try {
                return NotifyMeItem.fromJson(Map<String, dynamic>.from(json));
              } catch (e) {
                return null;
              }
            })
            .whereType<NotifyMeItem>()
            .toList();

        final mergedItems = await NotifyMeStorage.mergeWithServerNotifyMeList(serverItems);

        state = NotifyMeState(items: mergedItems);
        await NotifyMeStorage.saveLocalNotifyMeList(mergedItems);
      } else {
        final localItems = await NotifyMeStorage.getLocalNotifyMeList();
        state = NotifyMeState(items: localItems);
      }
    } catch (e) {
      final localItems = await NotifyMeStorage.getLocalNotifyMeList();
      final fallbackItems = state.items.isNotEmpty ? state.items : localItems;

      if (fallbackItems.isEmpty) {
        state = NotifyMeState(items: const [], isLoading: false);
        return;
      }

      state = NotifyMeState(error: 'Connection error', items: fallbackItems);
    }
  }

  Future<void> addToNotifyMeList(NotifyMeItem item) async {
    try {
      final authState = _ref.read(authServiceProvider);
      if (!authState.isAuthenticated) {
        state = NotifyMeState(
          error: 'Please sign in to set up restock alerts.',
          items: state.items,
        );
        return;
      }

      final user = _client.auth.currentUser;
      if (user == null) return;

      await NotifyMeStorage.addToLocalNotifyMeList(item);
      final localItems = await NotifyMeStorage.getLocalNotifyMeList();
      state = NotifyMeState(items: localItems);

      final currentList = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', user.id)
          .maybeSingle();

      List<dynamic> items = [];
      if (currentList != null && currentList['notify_me_items'] != null) {
        items = List<dynamic>.from(currentList['notify_me_items']);
      }

      if (!items.any((i) => i['productId'] == item.productId && i['size'] == item.size)) {
        items.add(item.toJson());
        await _client.from('wishlists').upsert({
          'user_id': user.id,
          'notify_me_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      state = NotifyMeState(error: e.toString(), items: state.items);
    }
  }

  Future<void> removeFromNotifyMeList(String productId, [String? size]) async {
    try {
      await NotifyMeStorage.removeFromLocalNotifyMeList(productId, size);
      final localItems = await NotifyMeStorage.getLocalNotifyMeList();
      state = NotifyMeState(items: localItems);

      final user = _client.auth.currentUser;
      if (user == null) return;

      final currentList = await _client
          .from('wishlists')
          .select('notify_me_items')
          .eq('user_id', user.id)
          .maybeSingle();

      if (currentList != null && currentList['notify_me_items'] != null) {
        List<dynamic> items = List<dynamic>.from(currentList['notify_me_items']);
        items.removeWhere((i) => i['productId'] == productId && i['size'] == size);

        await _client.from('wishlists').update({
          'notify_me_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('user_id', user.id);
      }
    } catch (e) {
      state = NotifyMeState(error: e.toString(), items: state.items);
    }
  }

  Future<void> syncLocalNotifyMeListToServer() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      final localItems = await NotifyMeStorage.getLocalNotifyMeList();
      if (localItems.isEmpty) return;

      await _client.from('wishlists').upsert({
        'user_id': user.id,
        'notify_me_items': localItems.map((e) => e.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      await fetchNotifyMeList();
    } catch (_) {}
  }
}

