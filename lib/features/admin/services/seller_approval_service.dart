import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and updates seller applications through the signed-in admin session.
/// Existing Supabase RLS policies and database triggers remain authoritative.
class SellerApprovalService {
  SellerApprovalService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> fetchApplications() async {
    final response = await _client
        .from('seller_profiles')
        .select(
          '*, profile:profiles!seller_profiles_id_fkey('
          'id, name, display_name, email, phone_number, photo_url, role, created_at'
          ')',
        )
        .eq('registration_type', 'self-registered')
        .order('created_at', ascending: false);

    return (response as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }

  Future<void> updateApplicationStatus({
    required String sellerId,
    required String status,
  }) async {
    const allowedStatuses = {'pending', 'approved', 'rejected'};
    if (!allowedStatuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported seller status');
    }
    if (sellerId.trim().isEmpty) {
      throw ArgumentError.value(sellerId, 'sellerId', 'Seller ID is required');
    }

    final result = await _client
        .from('seller_profiles')
        .update({
          'approval_status': status,
          'is_verified': status == 'approved',
        })
        .eq('id', sellerId)
        .select('id, approval_status, is_verified')
        .maybeSingle();

    if (result == null) {
      throw StateError(
        'The seller application was not updated. Check administrator access and try again.',
      );
    }
  }
}
