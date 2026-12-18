import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

/// Provides the initialized Supabase client instance.
/// Ensure `Supabase.initialize(...)` is called in `main.dart` before using this.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Convenience provider for the GoTrue auth client (may be used by auth adapters).
final supabaseAuthProvider = Provider<GoTrueClient>((ref) {
  final client = ref.read(supabaseClientProvider);
  return client.auth;
});
