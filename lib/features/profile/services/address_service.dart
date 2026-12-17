import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('AddressService');

class AddressService {
  final SupabaseClient _client;

  AddressService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  Map<String, dynamic> _addressPayload(AddressModel address) => {
    'full_name': address.fullName,
    'phone_number': address.phoneNumber,
    'address_line1': address.addressLine1,
    'address_line2': address.addressLine2,
    'city': address.city,
    'state': address.state,
    'postal_code': address.postalCode,
    'country': address.country,
    'is_default': address.isDefault,
  };

  AddressModel _parseAddressResponse(dynamic response) {
    if (response is! Map) {
      throw ApiException('Invalid address response');
    }
    return AddressModel.fromJson(Map<String, dynamic>.from(response));
  }

  // Get all addresses for current user
  Future<List<AddressModel>> getAddresses() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client
          .from('addresses')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false);

      final List<dynamic> data = response;
      return data.map((json) => AddressModel.fromJson(json)).toList();
    } catch (e) {
      logger.e('Error fetching addresses from Supabase: $e');
      throw ApiException('Failed to fetch addresses');
    }
  }

  // Get address by ID
  Future<AddressModel> getAddressById(String addressId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');
      final response = await _client
          .from('addresses')
          .select()
          .eq('id', addressId)
          .eq('user_id', user.id)
          .single();
      return AddressModel.fromJson(response);
    } catch (e) {
      logger.e('Error fetching address from Supabase: $e');
      throw ApiException('Failed to fetch address');
    }
  }

  // Create an address atomically, including default-address replacement.
  Future<AddressModel> createAddress(AddressModel address) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client.rpc(
        'save_user_address',
        params: {
          'p_address_id': null,
          'p_address': _addressPayload(address),
        },
      );
      return _parseAddressResponse(response);
    } catch (e) {
      logger.e('Error creating address in Supabase: $e');
      throw ApiException('Failed to create address');
    }
  }

  // Update an address atomically, including default-address replacement.
  Future<AddressModel> updateAddress(
    String addressId,
    AddressModel address,
  ) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client.rpc(
        'save_user_address',
        params: {
          'p_address_id': addressId,
          'p_address': _addressPayload(address),
        },
      );
      return _parseAddressResponse(response);
    } catch (e) {
      logger.e('Error updating address in Supabase: $e');
      throw ApiException('Failed to update address');
    }
  }

  // Delete address
  Future<void> deleteAddress(String addressId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');
      await _client.from('addresses').delete().eq('id', addressId).eq('user_id', user.id);
    } catch (e) {
      logger.e('Error deleting address from Supabase: $e');
      throw ApiException('Failed to delete address');
    }
  }

  // Switch the default address under a per-user database lock.
  Future<AddressModel> setDefaultAddress(String addressId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final response = await _client.rpc(
        'set_user_default_address',
        params: {'p_address_id': addressId},
      );
      return _parseAddressResponse(response);
    } catch (e) {
      logger.e('Error setting default address in Supabase: $e');
      throw ApiException('Failed to set default address');
    }
  }
}
