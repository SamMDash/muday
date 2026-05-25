import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService(Supabase.instance.client);
});

class SupabaseService {
  final SupabaseClient client;

  SupabaseService(this.client);

  /// Get current user
  User? get currentUser => client.auth.currentUser;

  /// Check if user is logged in
  bool get isAuthenticated => currentUser != null;

  /// Generic method to fetch data from a table
  Future<dynamic> fetch(
    String table, {
    String select = '*',
    Map<String, dynamic>? filter,
    int? limit,
    int? offset,
    String? orderBy,
    bool ascending = true,
  }) async {
    dynamic query = client.from(table).select(select);

    if (filter != null) {
      filter.forEach((key, value) {
        query = query.eq(key, value);
      });
    }

    if (orderBy != null) {
      query = query.order(orderBy, ascending: ascending);
    }

    if (limit != null) {
      query = query.limit(limit);
    }

    if (offset != null) {
      query = query.range(offset, offset + (limit ?? 10) - 1);
    }

    return await query;
  }

  /// Generic method to upsert data into a table
  /// (insert if new, update if exists by ID)
  Future<void> upsert(String table, Map<String, dynamic> data) async {
    await client.from(table).upsert(data);
  }

  /// Generic method to update data in a table
  Future<void> update(
    String table,
    Map<String, dynamic> data,
    String idField,
    dynamic idValue,
  ) async {
    await client.from(table).update(data).eq(idField, idValue);
  }

  /// Generic method to delete data from a table
  Future<void> delete(String table, String idField, dynamic idValue) async {
    await client.from(table).delete().eq(idField, idValue);
  }
}
