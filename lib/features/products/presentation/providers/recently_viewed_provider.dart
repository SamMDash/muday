import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/features/products/data/models/product.dart';

/// State class to hold recently viewed products for the active account.
class RecentlyViewedState {
  final List<Product> products;
  final bool isLoading;

  RecentlyViewedState({this.products = const [], this.isLoading = false});

  RecentlyViewedState copyWith({List<Product>? products, bool? isLoading}) {
    return RecentlyViewedState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Account-scoped, SQLite-backed recently viewed products.
class RecentlyViewedNotifier extends StateNotifier<RecentlyViewedState> {
  static const String _entityType = 'recently_viewed_product';
  static const String _legacyStorageKey = 'recently_viewed_products';
  static const int _maxItems = 10;

  final LocalEntityStore _store = LocalEntityStore();
  final SupabaseClient _client = Supabase.instance.client;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<LocalEntity>>? _localSubscription;
  int _generation = 0;

  String? get _activeOwner {
    final auth = _client.auth;
    final userId = auth.currentUser?.id;
    return userId != null && userId.isNotEmpty && auth.currentSession != null
        ? userId
        : null;
  }

  RecentlyViewedNotifier() : super(RecentlyViewedState()) {
    _authSubscription = _client.auth.onAuthStateChange.listen((_) {
      _generation++;
      _localSubscription?.cancel();
      _localSubscription = null;
      state = RecentlyViewedState();
      unawaited(loadRecentlyViewed());
    });
    unawaited(loadRecentlyViewed());
  }

  @override
  void dispose() {
    _generation++;
    _authSubscription?.cancel();
    _localSubscription?.cancel();
    super.dispose();
  }

  List<Product> _productsFromRows(List<LocalEntity> rows) {
    final sorted = [...rows]
      ..sort((a, b) {
        final aViewed = int.tryParse('${a.payload['viewed_at'] ?? ''}') ?? a.updatedAt;
        final bViewed = int.tryParse('${b.payload['viewed_at'] ?? ''}') ?? b.updatedAt;
        return bViewed.compareTo(aViewed);
      });
    return sorted
        .map((row) => Product.fromJson(row.payload))
        .where((product) =>
            product.status.toLowerCase() == 'approved' &&
            product.listingState.toLowerCase() == 'active')
        .take(_maxItems)
        .toList(growable: false);
  }

  Future<void> loadRecentlyViewed() async {
    if (kIsWeb) {
      state = RecentlyViewedState();
      return;
    }
    final owner = _activeOwner;
    final generation = ++_generation;
    if (owner == null) {
      state = RecentlyViewedState();
      return;
    }

    state = state.copyWith(isLoading: true);
    try {
      await _localSubscription?.cancel();
      if (_activeOwner != owner || generation != _generation) return;

      _localSubscription = _store.watch(_entityType).listen((rows) {
        if (!mounted ||
            generation != _generation ||
            _activeOwner != owner) {
          return;
        }
        state = RecentlyViewedState(
          products: _productsFromRows(rows),
          isLoading: false,
        );
      });

      final rows = await _store.getAll(
        _entityType,
        expectedUserId: owner,
      );
      if (!mounted || generation != _generation || _activeOwner != owner) return;
      state = RecentlyViewedState(
        products: _productsFromRows(rows),
        isLoading: false,
      );

      // The previous global key had no owner UID and could leak one account's
      // browsing history into another account. Discard it rather than guessing
      // which account owns that legacy data.
      final prefs = await SharedPreferences.getInstance();
      if (_activeOwner == owner && generation == _generation) {
        await prefs.remove(_legacyStorageKey);
      }
    } catch (_) {
      if (!mounted || generation != _generation || _activeOwner != owner) return;
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> addProduct(Product product) async {
    if (kIsWeb ||
        product.status.toLowerCase() != 'approved' ||
        product.listingState.toLowerCase() != 'active') return;
    final owner = _activeOwner;
    if (owner == null) return;
    final generation = _generation;
    try {
      final current = List<Product>.from(state.products)
        ..removeWhere((item) => item.id == product.id)
        ..insert(0, product);
      final updated = current.take(_maxItems).toList(growable: false);
      final now = DateTime.now().millisecondsSinceEpoch;
      final records = <String, Map<String, dynamic>>{};
      for (var index = 0; index < updated.length; index++) {
        final item = updated[index];
        if (item.id.isEmpty) continue;
        records[item.id] = {
          ...item.toJson(),
          'viewed_at': now - index,
        };
      }
      await _store.replaceSnapshot(
        entityType: _entityType,
        records: records,
        expectedUserId: owner,
      );
      if (!mounted || generation != _generation || _activeOwner != owner) return;
      state = state.copyWith(products: updated, isLoading: false);
    } catch (_) {
      // Recently viewed is best-effort; never write to an unscoped fallback.
    }
  }

  Future<void> clearRecentlyViewed() async {
    if (kIsWeb) {
      state = RecentlyViewedState();
      return;
    }
    final owner = _activeOwner;
    if (owner == null) {
      state = RecentlyViewedState();
      return;
    }
    final generation = _generation;
    try {
      await _store.replaceSnapshot(
        entityType: _entityType,
        records: const {},
        expectedUserId: owner,
      );
      if (!mounted || generation != _generation || _activeOwner != owner) return;
      state = RecentlyViewedState();
    } catch (_) {
      // Preserve the existing view if local deletion did not commit.
    }
  }
}

/// Provider for account-scoped recently viewed products.
final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, RecentlyViewedState>((ref) {
  return RecentlyViewedNotifier();
});
