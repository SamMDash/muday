import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/database/local_entity_store.dart';

/// Shared SQLite repository for migrated local-first features.
final localEntityStoreProvider = Provider<LocalEntityStore>((ref) {
  final store = LocalEntityStore();
  ref.onDispose(() => store.dispose());
  return store;
});

/// Subscribe to one entity collection for the active authenticated account.
/// The store emits an empty collection immediately on sign-out/account change.
final localEntitiesProvider =
    StreamProvider.family<List<LocalEntity>, String>((ref, entityType) {
  return ref.watch(localEntityStoreProvider).watch(entityType);
});
