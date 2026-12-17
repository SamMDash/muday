import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('AddressService');

class AddressService {
  final SupabaseClient _client;

  AddressService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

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

  // Create new address
  Future<AddressModel> createAddress(AddressModel address) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final addressData = {
        'user_id': user.id,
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

      // If setting as default, unset others first (handled by trigger ideally, but manual here for now)
      if (address.isDefault) {
        await _client.from('addresses').update({'is_default': false}).eq('user_id', user.id);
      }

      final response = await _client.from('addresses').insert(addressData).select().single();
      return AddressModel.fromJson(response);
    } catch (e) {
      logger.e('Error creating address in Supabase: $e');
      throw ApiException('Failed to create address');
    }
  }

  // Update address
  Future<AddressModel> updateAddress(
    String addressId,
    AddressModel address,
  ) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      final addressData = {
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

      if (address.isDefault) {
        await _client.from('addresses').update({'is_default': false}).eq('user_id', user.id);
      }

      final response = await _client.from('addresses').update(addressData).eq('id', addressId).select().single();
      return AddressModel.fromJson(response);
    } catch (e) {
      logger.e('Error updating address in Supabase: $e');
      throw ApiException('Failed to update address');
    }
  }

  // Delete address
  Future<void> deleteAddress(String addressId) async {
    try {
      await _client.from('addresses').delete().eq('id', addressId);
    } catch (e) {
      logger.e('Error deleting address from Supabase: $e');
      throw ApiException('Failed to delete address');
    }
  }

  // Set default address
  Future<AddressModel> setDefaultAddress(String addressId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw ApiException('Not authenticated');

      await _client.from('addresses').update({'is_default': false}).eq('user_id', user.id);
      final response = await _client.from('addresses').update({'is_default': true}).eq('id', addressId).select().single();
      
      return AddressModel.fromJson(response);
    } catch (e) {
      logger.e('Error setting default address in Supabase: $e');
      throw ApiException('Failed to set default address');
    }
  }
}
