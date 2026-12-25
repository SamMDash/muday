import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/features/profile/services/address_service.dart';

// Service provider
final addressServiceProvider = Provider<AddressService>((ref) {
  return AddressService();
});

// State provider
final addressProvider = StateNotifierProvider<AddressNotifier, AddressState>((
  ref,
) {
  final service = ref.watch(addressServiceProvider);
  final notifier = AddressNotifier(service);
  ref.listen<AuthState>(authServiceProvider, (previous, next) {
    final previousId = previous?.user?.id;
    final nextId = next.user?.id;
    if (!next.isAuthenticated || previousId != nextId) {
      notifier.clearForAccountChange();
      if (next.isAuthenticated) {
        unawaited(notifier.fetchAddresses());
      }
    }
  });
  if (ref.read(authServiceProvider).isAuthenticated) {
    unawaited(notifier.fetchAddresses());
  }
  return notifier;
});

class AddressState {
  final List<AddressModel> addresses;
  final AddressModel? selectedAddress;
  final bool isLoading;
  final String? error;

  AddressState({
    this.addresses = const [],
    this.selectedAddress,
    this.isLoading = false,
    this.error,
  });

  AddressState copyWith({
    List<AddressModel>? addresses,
    AddressModel? selectedAddress,
    bool? isLoading,
    String? error,
    bool clearSelectedAddress = false,
  }) {
    return AddressState(
      addresses: addresses ?? this.addresses,
      selectedAddress:
          clearSelectedAddress
              ? null
              : (selectedAddress ?? this.selectedAddress),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AddressNotifier extends StateNotifier<AddressState> {
  final AddressService _service;

  AddressNotifier(this._service) : super(AddressState()) {
    _addressSubscription = _service.watchAddresses().listen(
      _applyLocalAddressSnapshot,
      onError: (Object error, StackTrace stackTrace) {
        // A failed local stream must not clear the last visible address list.
      },
    );
  }

  StreamSubscription<List<AddressModel>>? _addressSubscription;

  void _applyLocalAddressSnapshot(List<AddressModel> addresses) {
    final owner = _activeOwner;
    if (owner == null) return;
    final owned = addresses.where((address) => address.userId == owner).toList();
    final selectedId = state.selectedAddress?.id;
    AddressModel? selected;
    for (final address in owned) {
      if (address.id == selectedId) {
        selected = address;
        break;
      }
    }
    state = state.copyWith(
      addresses: owned,
      selectedAddress: selected,
      clearSelectedAddress: selectedId != null && selected == null,
    );
  }

  int _generation = 0;

  String? get _activeOwner {
    final auth = Supabase.instance.client.auth;
    final id = auth.currentUser?.id;
    return id != null && id.isNotEmpty && auth.currentSession != null ? id : null;
  }

  bool _isCurrent(String? owner, int generation) =>
      owner != null && generation == _generation && _activeOwner == owner;

  void clearForAccountChange() {
    _generation++;
    state = AddressState();
  }

  // Fetch all addresses
  Future<void> fetchAddresses() async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) {
      clearForAccountChange();
      return;
    }
    state = state.copyWith(isLoading: true, error: null);

    // Hydrate the saved-address screen from SQLite first. The subsequent
    // remote read reconciles the snapshot without making the first paint
    // depend on network latency.
    try {
      final cachedAddresses = await _service.getCachedAddresses();
      if (!_isCurrent(owner, generation)) return;
      if (cachedAddresses.isNotEmpty) {
        state = state.copyWith(addresses: cachedAddresses, isLoading: true);
      }
    } catch (_) {
      // A first-use account may not have an address snapshot yet.
    }

    try {
      final addresses = await _service.getAddresses();
      if (!_isCurrent(owner, generation)) return;
      state = state.copyWith(addresses: addresses, isLoading: false);
    } catch (e) {
      if (!_isCurrent(owner, generation)) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Create address
  Future<bool> createAddress(AddressModel address) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final newAddress = await _service.createAddress(address);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList = [
        ...state.addresses.map(
          (existing) => newAddress.isDefault
              ? existing.copyWith(isDefault: false)
              : existing,
        ),
        newAddress,
      ];
      state = state.copyWith(addresses: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Update address
  Future<bool> updateAddress(String addressId, AddressModel address) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final updatedAddress = await _service.updateAddress(addressId, address);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList = state.addresses.map((existing) {
        if (existing.id == addressId) return updatedAddress;
        if (updatedAddress.isDefault && existing.isDefault) {
          return existing.copyWith(isDefault: false);
        }
        return existing;
      }).toList();
      state = state.copyWith(addresses: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Delete address
  Future<bool> deleteAddress(String addressId) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _service.deleteAddress(addressId);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList =
          state.addresses.where((a) => a.id != addressId).toList();
      final clearSelected = state.selectedAddress?.id == addressId;
      state = state.copyWith(
        addresses: updatedList,
        isLoading: false,
        clearSelectedAddress: clearSelected,
      );
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Set default address
  Future<bool> setDefaultAddress(String addressId) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final updatedAddress = await _service.setDefaultAddress(addressId);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList =
          state.addresses.map((a) {
            if (a.id == addressId) {
              return updatedAddress;
            } else if (a.isDefault) {
              return a.copyWith(isDefault: false);
            }
            return a;
          }).toList();
      state = state.copyWith(addresses: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Select address
  void selectAddress(AddressModel address) {
    state = state.copyWith(selectedAddress: address);
  }

  // Clear selection
  void clearSelection() {
    state = state.copyWith(clearSelectedAddress: true);
  }

  @override
  void dispose() {
    _addressSubscription?.cancel();
    super.dispose();
  }

  // Get default address
  AddressModel? get defaultAddress {
    try {
      return state.addresses.firstWhere((a) => a.isDefault);
    } catch (e) {
      return state.addresses.isNotEmpty ? state.addresses.first : null;
    }
  }
}
