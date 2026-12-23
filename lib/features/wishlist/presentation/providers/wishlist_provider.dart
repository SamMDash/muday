import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/services/auth_service.dart';
import '../../utils/wishlist_storage.dart';
import '../../../../core/sync/sync_manager.dart';

class WishlistState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  WishlistState({this.isLoading = false, this.items = const [], this.error});

  int get itemCount => items.length;

  bool isInWishlist(String? itemId) {
    if (itemId == null) return false;
    return items.any((item) => item.id == itemId || item.productId == itemId);
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>(
  (ref) {
    return WishlistNotifier(ref);
  },
);

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier(this._ref) : super(WishlistState()) {
    _syncManager.registerOperationHandler('wishlist', _processQueuedWishlistOperation);
    _ref.listen<AuthState>(authServiceProvider, (previous, next) {
      if (previous?.user?.id != next.user?.id) {
        unawaited(_handleAccountChange(next.user?.id));
      }
    });
    _loadInitialWishlist();
  }

  final Ref _ref;
  final _client = Supabase.instance.client;
  final SyncManager _syncManager = SyncManager.instance;
  String? get _currentUserId => _client.auth.currentUser?.id;

  Future<void> _processQueuedWishlistOperation(SyncOperation operation) async {
    final data = operation.data ?? const <String, dynamic>{};
    final ownerUserId = data['ownerUserId']?.toString() ?? '';
    if (ownerUserId.isEmpty || _currentUserId != ownerUserId) {
      throw const SyncOperationDeferred(
        'Waiting for the account that created this wishlist change.',
      );
    }
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems.map((item) => Map<String, dynamic>.from(item as Map)).toList()
        : <Map<String, dynamic>>[];
    await _client.from('wishlists').upsert({
      'user_id': ownerUserId,
      'wishlist_items': items,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _queueWishlistWrite(
    String ownerUserId,
    List<CartItem> items,
  ) async {
    await _syncManager.queueOperation(
      endpoint: 'wishlist/set',
      method: 'PUT',
      data: {
        'ownerUserId': ownerUserId,
        'items': items.map((item) => item.toJson()).toList(),
      },
      entityType: 'wishlist',
      entityId: '$ownerUserId|wishlist',
      priority: 1,
    );
  }

  void clearError() {
    state = WishlistState(items: state.items);
  }

  @override
  void dispose() {
    _syncManager.unregisterOperationHandler('wishlist');
    super.dispose();
  }

  /// Load wishlist on initialization - starts with local storage
  Future<void> _loadInitialWishlist() async {
    final userId = _currentUserId;
    if (userId == null) {
      state = WishlistState();
      return;
    }
    final localItems = await WishlistStorage.getLocalWishlist(userId: userId);
    if (_currentUserId != userId) return;
    state = WishlistState(items: localItems);
    unawaited(fetchWishlist());
  }

  Future<void> _handleAccountChange(String? userId) async {
    if (userId == null) {
      state = WishlistState();
      return;
    }
    final localItems = await WishlistStorage.getLocalWishlist(userId: userId);
    if (_currentUserId != userId) return;
    state = WishlistState(items: localItems);
    unawaited(fetchWishlist());
  }

  Future<void> fetchWishlist() async {
    final requestUserId = _currentUserId;
    if (requestUserId == null) {
      state = WishlistState();
      return;
    }

    try {
      final user = _client.auth.currentUser;

      if (user == null || user.id != requestUserId) {
        if (_currentUserId == null) state = WishlistState();
        return;
      }

      final response = await _client
          .from('wishlists')
          .select('wishlist_items')
          .eq('user_id', user.id)
          .maybeSingle();

      if (_currentUserId != requestUserId) return;
      if (response != null && response['wishlist_items'] != null) {
        final wishlistItems = response['wishlist_items'] as List;

        final serverItems =
            wishlistItems
                .map((json) {
                  try {
                    return CartItem.fromJson(Map<String, dynamic>.from(json));
                  } catch (e) {
                    return null;
                  }
                })
                .whereType<CartItem>()
                .toList();

        final mergedItems = await WishlistStorage.mergeWithServerWishlist(
          serverItems,
          userId: user.id,
        );

        state = WishlistState(items: mergedItems);
        await WishlistStorage.saveLocalWishlist(mergedItems, userId: user.id);
      } else {
        final localItems = await WishlistStorage.getLocalWishlist(userId: requestUserId);
        if (_currentUserId != requestUserId) return;
        state = WishlistState(items: localItems);
      }
    } catch (e) {
      if (_currentUserId != requestUserId) return;
      final localItems = await WishlistStorage.getLocalWishlist(userId: requestUserId);
      final fallbackItems = state.items.isNotEmpty ? state.items : localItems;

      // If there are no items to show, treat fetch failures as an empty state
      // instead of an error screen. This keeps an empty wishlist from looking
      // like a broken connection.
      if (fallbackItems.isEmpty) {
        state = WishlistState(items: const [], isLoading: false);
        return;
      }

      state = WishlistState(
        error: 'Connection error',
        items: fallbackItems,
      );
    }
  }

  Future<void> addToWishlist(CartItem item) async {
    final authState = _ref.read(authServiceProvider);
    final ownerUserId = authState.isAuthenticated ? authState.user?.id : null;
    if (ownerUserId == null || ownerUserId != _currentUserId) {
      state = WishlistState(error: 'Please sign in to save items to your wishlist.');
      return;
    }

    try {
      await WishlistStorage.addToLocalWishlist(item, userId: ownerUserId);
      final localItems = await WishlistStorage.getLocalWishlist(userId: ownerUserId);
      if (_currentUserId != ownerUserId) return;
      state = WishlistState(items: localItems);

      try {
        await _client.from('wishlists').upsert({
          'user_id': ownerUserId,
          'wishlist_items': localItems.map((entry) => entry.toJson()).toList(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {
        await _queueWishlistWrite(ownerUserId, localItems);
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  Future<void> removeFromWishlist(String productId) async {
    final user = _client.auth.currentUser;
    if (user == null || !_ref.read(authServiceProvider).isAuthenticated) {
      state = WishlistState();
      return;
    }
    final ownerUserId = user.id;
    try {
      await WishlistStorage.removeFromLocalWishlist(productId, userId: ownerUserId);
      final localItems = await WishlistStorage.getLocalWishlist(userId: ownerUserId);
      if (_currentUserId != ownerUserId) return;
      state = WishlistState(items: localItems);

      try {
        await _client.from('wishlists').upsert({
          'user_id': ownerUserId,
          'wishlist_items': localItems.map((entry) => entry.toJson()).toList(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {
        await _queueWishlistWrite(ownerUserId, localItems);
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  Future<void> moveToCart(String productId) async {
    try {
      // Find the item to ensure it exists in the wishlist
      state.items.firstWhere((i) => i.productId == productId);
      
      // Remove it from wishlist after it has been moved (UI handles adding to cart)
      await removeFromWishlist(productId);
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  Future<void> clearWishlist() async {
    final user = _client.auth.currentUser;
    if (user == null || !_ref.read(authServiceProvider).isAuthenticated) {
      state = WishlistState();
      return;
    }
    final ownerUserId = user.id;
    try {
      await WishlistStorage.clearLocalWishlist(userId: ownerUserId);
      state = WishlistState();
      try {
        await _client.from('wishlists').upsert({
          'user_id': ownerUserId,
          'wishlist_items': <Map<String, dynamic>>[],
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {
        await _queueWishlistWrite(ownerUserId, const <CartItem>[]);
      }
    } catch (e) {
      state = WishlistState(error: 'Failed to clear wishlist');
    }
  }

  Future<void> syncLocalWishlistToServer() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      final applied = await _syncManager.processPendingOperationsForEntity(
        entityType: 'wishlist',
        entityIdPrefix: user.id,
      );
      if (!applied || _currentUserId != user.id) return;

      final localItems = await WishlistStorage.getLocalWishlist(userId: user.id);
      if (localItems.isEmpty) return;

      await _client.from('wishlists').upsert({
        'user_id': user.id,
        'wishlist_items': localItems.map((e) => e.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      await fetchWishlist();
    } catch (e) {
      // Ignore errors during sync for better UX
    }
  }
}
