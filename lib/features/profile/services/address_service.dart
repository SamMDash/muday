import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/database/local_entity_store.dart';
import 'package:zemen/core/error/api_exception.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';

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

  bool _isAddressUuid(String value) => RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      ).hasMatch(value);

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

  AddressModel _parseAddressResponse(dynamic response) {
    if (response is! Map) {
      throw ApiException('Invalid address response');
    }
    return AddressModel.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> _cacheAddresses(
    String userId,
    List<AddressModel> addresses,
  ) async {
    if (_client.auth.currentUser?.id != userId ||
        _client.auth.currentSession == null) {
      return;
    }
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
    if (_client.auth.currentUser?.id != userId ||
        _client.auth.currentSession == null) {
      return const [];
    }
    return rows.map((row) => AddressModel.fromJson(row.payload)).toList()
      ..sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
  }

  Future<List<AddressModel>> getCachedAddresses() async {
    final userId = _requireUserId();
    return _readLocalAddresses(userId);
  }

  /// Reactive account-scoped address view. Durable feed changes and local
  /// optimistic mutations both update this stream through SQLite.
  Stream<List<AddressModel>> watchAddresses() {
    return _localStore.watch('profile_address').map((rows) {
      final userId = _client.auth.currentUser?.id;
      if (userId == null || _client.auth.currentSession == null) {
        return const <AddressModel>[];
      }
      final addresses = rows
          .where((row) => row.ownerUserId == userId &&
              row.payload['user_id']?.toString() == userId)
          .map((row) => AddressModel.fromJson(row.payload))
          .toList();
      addresses.sort((a, b) {
        if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return addresses;
    });
  }

  Future<List<AddressModel>> getAddresses() async {
    final userId = _requireUserId();
    try {
      final response = await _client
          .from('addresses')
          .select()
          .eq('user_id', userId)
          .order('is_default', ascending: false);
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        return const [];
      }
      final addresses = (response as List)
          .map((json) => AddressModel.fromJson(
                Map<String, dynamic>.from(json as Map),
              ))
          .toList();
      await _cacheAddresses(userId, addresses);
      return _readLocalAddresses(userId);
    } catch (error) {
      logger.w('Using cached addresses after remote fetch failed: $error');
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        return const [];
      }
      return _readLocalAddresses(userId);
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
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        throw ApiException('Account changed');
      }
      final address = AddressModel.fromJson(response);
      final current = await _readLocalAddresses(userId);
      await _cacheAddresses(userId, [
        for (final item in current)
          if (item.id != address.id) item,
        address,
      ]);
      final reconciled = await _readLocalAddresses(userId);
      return reconciled.firstWhere((item) => item.id == addressId);
    } catch (error) {
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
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
    if (_client.auth.currentUser?.id != userId ||
        _client.auth.currentSession == null) {
      return;
    }
    final current = await _readLocalAddresses(userId);
    final updated = [
      for (final item in current)
        if (item.id != address.id)
          (address.isDefault && item.isDefault)
              ? item.copyWith(isDefault: false)
              : item,
      address,
    ];
    await _localStore.upsertRecords(
      entityType: 'profile_address',
      records: {
        for (final item in updated) item.id: _localJson(item),
      },
      expectedUserId: userId,
    );
  }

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
      throw ApiException(
        'Address must be synced on this device before editing offline.',
      );
    }
    final now = DateTime.now().toUtc();
    final optimistic = address.copyWith(
      id: addressId,
      userId: userId,
      updatedAt: now,
    );
    final updated = <String, Map<String, dynamic>>{
      for (final item in current)
        if (item.id != addressId)
          item.id: _localJson(
            optimistic.isDefault && item.isDefault
                ? item.copyWith(isDefault: false, updatedAt: now)
                : item,
          ),
      addressId: _localJson(optimistic),
    };
    await _localStore.replaceSnapshotAndEnqueueMutation(
      entityType: 'profile_address',
      records: updated,
      mutationEntityType: 'profile_address',
      mutationEntityId: addressId,
      mutationPayload: _localJson(optimistic),
      mutationType: 'address_update',
      mutationId: 'address-update-' + addressId + '-' +
          now.microsecondsSinceEpoch.toString(),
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
      throw ApiException(
        'Address must be synced on this device before changing the default offline.',
      );
    }
    final now = DateTime.now().toUtc();
    final optimistic = target.copyWith(isDefault: true, updatedAt: now);
    final records = <String, Map<String, dynamic>>{
      for (final item in current)
        if (item.id != addressId)
          item.id: _localJson(
            item.copyWith(isDefault: false, updatedAt: now),
          ),
    };
    await _localStore.replaceSnapshotAndEnqueueMutation(
      entityType: 'profile_address',
      records: records,
      mutationEntityType: 'profile_address',
      mutationEntityId: addressId,
      mutationPayload: _localJson(optimistic),
      mutationType: 'address_set_default',
      mutationId: 'address-default-' + addressId + '-' +
          now.microsecondsSinceEpoch.toString(),
      expectedUserId: userId,
    );
    return optimistic;
  }

  Future<AddressModel> createAddress(AddressModel address) async {
    final userId = _requireUserId();
    if (ConnectivityHandler.instance.isOffline) {
      throw ApiException(
        'Creating a new address requires a connection. Existing saved addresses can be edited offline.',
      );
    }
    try {
      final response = await _client.rpc(
        'save_user_address',
        params: {'p_address_id': null, 'p_address': _addressPayload(address)},
      );
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        throw ApiException('Account changed');
      }
      final saved = _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (error) {
      logger.e('Error creating address in Supabase: $error');
      if (error is ApiException) rethrow;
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
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        throw ApiException('Account changed');
      }
      final saved = _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (error) {
      logger.e('Error updating address in Supabase: $error');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(error)) {
        return _queueAddressUpdate(userId, addressId, address);
      }
      if (error is ApiException) rethrow;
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
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        return;
      }
      final remaining = (await _readLocalAddresses(userId))
          .where((address) => address.id != addressId)
          .toList();
      await _cacheAddresses(userId, remaining);
    } catch (error) {
      logger.e('Error deleting address from Supabase: $error');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(error)) {
        await _queueAddressDelete(userId, addressId);
        return;
      }
      if (error is ApiException) rethrow;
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
      if (_client.auth.currentUser?.id != userId ||
          _client.auth.currentSession == null) {
        throw ApiException('Account changed');
      }
      final saved = _parseAddressResponse(response);
      await _upsertCachedAddress(userId, saved);
      return saved;
    } catch (error) {
      logger.e('Error setting default address in Supabase: $error');
      if (_client.auth.currentUser?.id == userId &&
          _client.auth.currentSession != null &&
          _isTransientAddressError(error)) {
        return _queueDefaultAddress(userId, addressId);
      }
      if (error is ApiException) rethrow;
      throw ApiException('Failed to set default address');
    }
  }
}
