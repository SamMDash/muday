import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/services/auth_service.dart';
import '../../utils/wishlist_storage.dart';
import '../../../../core/sync/local_outbox_processor.dart';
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
    _syncManager.registerOperationHandler('wishlist', _processLegacyWishlistOperation);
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

  Future<void> _processLegacyWishlistOperation(SyncOperation operation) async {
    final data = operation.data ?? const <String, dynamic>{};
    final owner = data['ownerUserId']?.toString() ?? '';
    if (owner.isEmpty || owner != _currentUserId) {
      throw const SyncOperationDeferred(
        'Waiting for the account that created this wishlist change.',
      );
    }
    final items = data['items'];
    if (items is! List) {
      throw const FormatException('Legacy wishlist payload is invalid.');
    }
    await _client.from('wishlists').upsert({
      'user_id': owner,
      'wishlist_items': items,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id');
  }

  @override
  void dispose() {
    _syncManager.unregisterOperationHandler('wishlist');
    super.dispose();
  }

  void clearError() {
    state = WishlistState(items: state.items);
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
      await LocalOutboxProcessor.instance.processPending();
      if (_currentUserId != requestUserId) return;
      if (await LocalOutboxProcessor.instance.hasPendingWishlistSync(requestUserId)) {
        return;
      }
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
      final localItems = List<CartItem>.of(
        await WishlistStorage.getLocalWishlist(userId: ownerUserId),
      );
      if (_currentUserId != ownerUserId) return;
      if (!localItems.any((entry) => entry.productId == item.productId)) {
        localItems.add(item);
      }
      await WishlistStorage.saveLocalWishlist(
        localItems,
        userId: ownerUserId,
        queueSync: true,
      );
      if (_currentUserId != ownerUserId) return;
      state = WishlistState(items: localItems);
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
      final localItems = List<CartItem>.of(
        await WishlistStorage.getLocalWishlist(userId: ownerUserId),
      );
      if (_currentUserId != ownerUserId) return;
      localItems.removeWhere((item) => item.productId == productId);
      await WishlistStorage.saveLocalWishlist(
        localItems,
        userId: ownerUserId,
        queueSync: true,
      );
      if (_currentUserId != ownerUserId) return;
      state = WishlistState(items: localItems);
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
      await WishlistStorage.saveLocalWishlist(
        const <CartItem>[],
        userId: ownerUserId,
        queueSync: true,
      );
      state = WishlistState();
    } catch (e) {
      state = WishlistState(error: 'Failed to clear wishlist');
    }
  }

  Future<void> syncLocalWishlistToServer() async {
    final userId = _currentUserId;
    if (userId == null) return;
    await LocalOutboxProcessor.instance.processPending();
    if (_currentUserId != userId) return;
    await fetchWishlist();
  }
}
