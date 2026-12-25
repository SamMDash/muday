import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('AddressService');

class AddressService {
  final SupabaseClient _client;
  final LocalEntityStore _localStore;

  AddressService({SupabaseClient? client, LocalEntityStore? localStore})
      : _client = client ?? Supabase.instance.client,
        _localStore = localStore ?? LocalEntityStore();

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null || _client.auth.currentSession == null) {
      throw ApiException('Not authenticated');
    }
    return user.id;
  }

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

  Map<String, dynamic> _localJson(AddressModel address) => {
        'id': address.id,
        'user_id': address.userId,
        ..._addressPayload(address),
        'created_at': address.createdAt.toIso8601String(),
        'updated_at': address.updatedAt.toIso8601String(),
      };

  Future<void> _cacheAddresses(
    String userId,
    List<AddressModel> addresses,
  ) async {
    if (_client.auth.currentUser?.id != userId) return;
    await _localStore.replaceSnapshot(
      entityType: 'profile_address',
      records: {
        for (final address in addresses) address.id: _localJson(address),
      },
      expectedUserId: userId,
    );
  }

  Future<List<AddressModel>> _readLocalAddresses(String userId) async {
    final rows = await _localStore.getAll(
      'profile_address',
      expectedUserId: userId,
    );
    return rows.map((row) => AddressModel.fromJson(row.payload)).toList()
      ..sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
  }

  /// Reads the active account's address snapshot without making a network
  /// request. Used to hydrate the UI before remote reconciliation begins.
  Future<List<AddressModel>> getCachedAddresses() async {
    final userId = _requireUserId();
    final addresses = await _readLocalAddresses(userId);
    return _client.auth.currentUser?.id == userId &&
            _client.auth.currentSession != null
        ? addresses
        : const [];
  }

  Future<List<AddressModel>> getAddresses() async {
    final userId = _requireUserId();
    try {
      final response = await _client
          .from('addresses')
          .select()
          .eq('user_id', userId)
          .order('is_default', ascending: false);
      if (_client.auth.currentUser?.id != userId) return const [];
      final addresses = (response as List)
          .map((json) => AddressModel.fromJson(
                Map<String, dynamic>.from(json as Map),
              ))
          .toList();
      await _cacheAddresses(userId, addresses);
      return _client.auth.currentUser?.id == userId ? addresses : const [];
    } catch (e) {
      logger.w('Using cached addresses after remote fetch failed: $e');
      if (_client.auth.currentUser?.id != userId) return const [];
      try {
        return await _readLocalAddresses(userId);
      } catch (_) {
        throw ApiException('Failed to fetch addresses');
      }
    }
  }

  Future<AddressModel> getAddressById(String addressId) async {
    final userId = _requireUserId();
    try {
      final response = await _client
          .from('addresses')
          .select()
          .eq('id', addressId)
          .eq('user_id', userId)
          .single();
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final address = AddressModel.fromJson(response);
      final current = await _readLocalAddresses(userId);
      final updated = [
        for (final item in current)
          if (item.id != address.id) item,
        address,
      ];
      await _cacheAddresses(userId, updated);
      return address;
    } catch (e) {
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      try {
        return (await _readLocalAddresses(userId))
            .firstWhere((address) => address.id == addressId);
      } catch (_) {
        throw ApiException('Failed to fetch address');
      }
    }
  }

  Future<void> _upsertCachedAddress(
    String userId,
    AddressModel address,
  ) async {
    if (_client.auth.currentUser?.id != userId) return;
    final current = await _readLocalAddresses(userId);
    final updated = [
      for (final item in current)
        if (item.id != address.id)
          (address.isDefault && item.isDefault)
              ? item.copyWith(isDefault: false)
              : item,
      address,
    ];
    if (_client.auth.currentUser?.id != userId) return;
    await _localStore.upsertRecords(
      entityType: 'profile_address',
      records: {
        for (final item in updated) item.id: _localJson(item),
      },
      expectedUserId: userId,
    );
  }

  bool _isTransientAddressError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('socket') ||
        message.contains('network') ||
        message.contains('connection') ||
        message.contains('timeout') ||
        message.contains('handshake') ||
        message.contains('host lookup') ||
        message.contains('failed to fetch') ||
        message.contains('xmlhttprequest') ||
        message.contains('networkerror') ||
        message.contains('network request failed');
  }

  bool _isAddressUuid(String value) => RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
    if (response is! Map) {
      throw ApiException('Invalid address response');
    }
    return AddressModel.fromJson(Map<String, dynamic>.from(response));
  }

  Future<AddressModel> createAddress(AddressModel address) async {
    final userId = _requireUserId();
    try {
      final response = await _client.rpc(
        'save_user_address',
        params: {'p_address_id': null, 'p_address': _addressPayload(address)},
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error creating address in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to create address');
    }
  }

  Future<AddressModel> updateAddress(
    String addressId,
    AddressModel address,
  ) async {
    final userId = _requireUserId();
    if (ConnectivityHandler.instance.isOffline) {
      return _queueAddressUpdate(userId, addressId, address);
    }
    try {
      final response = await _client.rpc(
        'save_user_address',
        params: {
          'p_address_id': addressId,
          'p_address': _addressPayload(address),
        },
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = await _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error updating address in Supabase: $e');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(e)) {
        return _queueAddressUpdate(userId, addressId, address);
      }
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update address');
    }
  }

  Future<void> deleteAddress(String addressId) async {
    final userId = _requireUserId();
    if (ConnectivityHandler.instance.isOffline) {
      await _queueAddressDelete(userId, addressId);
      return;
    }
    try {
      await _client
          .from('addresses')
          .delete()
          .eq('id', addressId)
          .eq('user_id', userId);
      if (_client.auth.currentUser?.id != userId) return;
      final remaining = (await _readLocalAddresses(userId))
          .where((address) => address.id != addressId)
          .toList();
      await _cacheAddresses(userId, remaining);
    } catch (e) {
      logger.e('Error deleting address from Supabase: $e');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(e)) {
        await _queueAddressDelete(userId, addressId);
        return;
      }
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete address');
    }
  }

  Future<AddressModel> setDefaultAddress(String addressId) async {
    final userId = _requireUserId();
    if (ConnectivityHandler.instance.isOffline) {
      return _queueDefaultAddress(userId, addressId);
    }
    try {
      final response = await _client.rpc(
        'set_user_default_address',
        params: {'p_address_id': addressId},
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = await _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error setting default address in Supabase: $e');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(e)) {
        return _queueDefaultAddress(userId, addressId);
      }
      if (e is ApiException) rethrow;
      throw ApiException('Failed to set default address');
    }
  }
}
,
        caseSensitive: false,
      ).hasMatch(value);

  Future<AddressModel> _queueAddressUpdate(
    String userId,
    String addressId,
    AddressModel address,
  ) async {
    if (!_isAddressUuid(addressId) ||
        (address.userId.isNotEmpty && address.userId != userId)) {
      throw ApiException('Invalid address ownership or identifier.');
    }
    final current = await _readLocalAddresses(userId);
    if (!current.any((item) => item.id == addressId)) {
      throw ApiException('Address must be synced on this device before editing offline.');
    }
    final now = DateTime.now().toUtc();
    final optimistic = address.copyWith(
      id: addressId,
      userId: userId,
      updatedAt: now,
    );
    final updated = [
      for (final item in current)
        if (item.id != addressId)
          (optimistic.isDefault && item.isDefault)
              ? item.copyWith(isDefault: false)
              : item,
      optimistic,
    ];
    final otherRecords = <String, Map<String, dynamic>>{
      for (final item in updated)
        if (item.id != addressId) item.id: _localJson(item),
    };
    await _localStore.replaceSnapshotAndEnqueueMutation(
      entityType: 'profile_address',
      records: otherRecords,
      mutationEntityType: 'profile_address',
      mutationEntityId: addressId,
      mutationPayload: _localJson(optimistic),
      mutationType: 'address_update',
      mutationId: 'address-update-' + addressId + '-' + now.microsecondsSinceEpoch.toString(),
      expectedUserId: userId,
    );
    return optimistic;
  }

  Future<void> _queueAddressDelete(String userId, String addressId) async {
    if (!_isAddressUuid(addressId)) {
      throw ApiException('Invalid address identifier.');
    }
    final current = await _readLocalAddresses(userId);
    if (!current.any((item) => item.id == addressId)) return;
    await _localStore.delete(
      entityType: 'profile_address',
      entityId: addressId,
      mutationId: 'address-delete-' + addressId,
      expectedUserId: userId,
    );
  }

  Future<AddressModel> _queueDefaultAddress(
    String userId,
    String addressId,
  ) async {
    if (!_isAddressUuid(addressId)) {
      throw ApiException('Invalid address identifier.');
    }
    final current = await _readLocalAddresses(userId);
    AddressModel? target;
    for (final item in current) {
      if (item.id == addressId) {
        target = item;
        break;
      }
    }
    if (target == null) {
      throw ApiException('Address must be synced on this device before changing the default offline.');
    }
    final now = DateTime.now().toUtc();
    final optimistic = target.copyWith(isDefault: true, updatedAt: now);
    final records = <String, Map<String, dynamic>>{
      for (final item in current)
        if (item.id != addressId)
          item.id: _localJson(item.copyWith(isDefault: false, updatedAt: now)),
    };
    await _localStore.replaceSnapshotAndEnqueueMutation(
      entityType: 'profile_address',
      records: records,
      mutationEntityType: 'profile_address',
      mutationEntityId: addressId,
      mutationPayload: _localJson(optimistic),
      mutationType: 'address_set_default',
      mutationId: 'address-default-' + addressId + '-' + now.microsecondsSinceEpoch.toString(),
      expectedUserId: userId,
    );
    return optimistic;
  }

  AddressModel _parseAddressResponse(dynamic response) {
    if (response is! Map) {
      throw ApiException('Invalid address response');
    }
    return AddressModel.fromJson(Map<String, dynamic>.from(response));
  }

  Future<AddressModel> createAddress(AddressModel address) async {
    final userId = _requireUserId();
    try {
      final response = await _client.rpc(
        'save_user_address',
        params: {'p_address_id': null, 'p_address': _addressPayload(address)},
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error creating address in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to create address');
    }
  }

  Future<AddressModel> updateAddress(
    String addressId,
    AddressModel address,
  ) async {
    final userId = _requireUserId();
    try {
      final response = await _client.rpc(
        'save_user_address',
        params: {
          'p_address_id': addressId,
          'p_address': _addressPayload(address),
        },
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = await _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error updating address in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update address');
    }
  }

  Future<void> deleteAddress(String addressId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('addresses')
          .delete()
          .eq('id', addressId)
          .eq('user_id', userId);
      if (_client.auth.currentUser?.id != userId) return;
      final remaining = (await _readLocalAddresses(userId))
          .where((address) => address.id != addressId)
          .toList();
      await _cacheAddresses(userId, remaining);
    } catch (e) {
      logger.e('Error deleting address from Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete address');
    }
  }

  Future<AddressModel> setDefaultAddress(String addressId) async {
    final userId = _requireUserId();
    try {
      final response = await _client.rpc(
        'set_user_default_address',
        params: {'p_address_id': addressId},
      );
      if (_client.auth.currentUser?.id != userId) {
        throw ApiException('Account changed');
      }
      final saved = await _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (e) {
      logger.e('Error setting default address in Supabase: $e');
      if (e is ApiException) rethrow;
      throw ApiException('Failed to set default address');
    }
  }
}
