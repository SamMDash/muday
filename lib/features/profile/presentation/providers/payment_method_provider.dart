import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/profile/data/models/payment_method_model.dart';
import 'package:zemen/features/profile/services/payment_method_service.dart';

// Service provider
final paymentMethodServiceProvider = Provider<PaymentMethodService>((ref) {
  return PaymentMethodService();
});

// State provider
final paymentMethodProvider =
    StateNotifierProvider<PaymentMethodNotifier, PaymentMethodState>((ref) {
      final service = ref.watch(paymentMethodServiceProvider);
      final notifier = PaymentMethodNotifier(service);
      ref.listen<AuthState>(authServiceProvider, (previous, next) {
        final previousId = previous?.user?.id;
        final nextId = next.user?.id;
        if (!next.isAuthenticated || previousId != nextId) {
          notifier.clearForAccountChange();
        }
      });
      return notifier;
    });

class PaymentMethodState {
  final List<PaymentMethodModel> paymentMethods;
  final PaymentMethodModel? selectedMethod;
  final bool isLoading;
  final String? error;

  PaymentMethodState({
    this.paymentMethods = const [],
    this.selectedMethod,
    this.isLoading = false,
    this.error,
  });

  PaymentMethodState copyWith({
    List<PaymentMethodModel>? paymentMethods,
    PaymentMethodModel? selectedMethod,
    bool? isLoading,
    String? error,
    bool clearSelectedMethod = false,
  }) {
    return PaymentMethodState(
      paymentMethods: paymentMethods ?? this.paymentMethods,
      selectedMethod:
          clearSelectedMethod ? null : (selectedMethod ?? this.selectedMethod),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PaymentMethodNotifier extends StateNotifier<PaymentMethodState> {
  final PaymentMethodService _service;

  PaymentMethodNotifier(this._service) : super(PaymentMethodState());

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
    state = PaymentMethodState();
  }

  // Fetch all payment methods
  Future<void> fetchPaymentMethods() async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) {
      clearForAccountChange();
      return;
    }
    state = state.copyWith(isLoading: true, error: null);

    try {
      final methods = await _service.getPaymentMethods();
      if (!_isCurrent(owner, generation)) return;
      state = state.copyWith(paymentMethods: methods, isLoading: false);
    } catch (e) {
      if (!_isCurrent(owner, generation)) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Create payment method
  Future<bool> createPaymentMethod(PaymentMethodModel method) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final newMethod = await _service.createPaymentMethod(method);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList = [...state.paymentMethods, newMethod];
      state = state.copyWith(paymentMethods: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Update payment method
  Future<bool> updatePaymentMethod(
    String methodId,
    PaymentMethodModel method,
  ) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final updatedMethod = await _service.updatePaymentMethod(
        methodId,
        method,
      );
      if (!_isCurrent(owner, generation)) return false;
      final updatedList =
          state.paymentMethods
              .map((m) => m.id == methodId ? updatedMethod : m)
              .toList();
      state = state.copyWith(paymentMethods: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Delete payment method
  Future<bool> deletePaymentMethod(String methodId) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _service.deletePaymentMethod(methodId);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList =
          state.paymentMethods.where((m) => m.id != methodId).toList();
      state = state.copyWith(paymentMethods: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Set default payment method
  Future<bool> setDefaultPaymentMethod(String methodId) async {
    final owner = _activeOwner;
    final generation = _generation;
    if (owner == null) return false;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final updatedMethod = await _service.setDefaultPaymentMethod(methodId);
      if (!_isCurrent(owner, generation)) return false;
      final updatedList =
          state.paymentMethods.map((m) {
            if (m.id == methodId) {
              return updatedMethod;
            } else if (m.isDefault) {
              return m.copyWith(isDefault: false);
            }
            return m;
          }).toList();
      state = state.copyWith(paymentMethods: updatedList, isLoading: false);
      return true;
    } catch (e) {
      if (!_isCurrent(owner, generation)) return false;
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // Select payment method
  void selectPaymentMethod(PaymentMethodModel method) {
    state = state.copyWith(selectedMethod: method);
  }

  // Clear selection
  void clearSelection() {
    state = state.copyWith(clearSelectedMethod: true);
  }

  // Get default payment method
  PaymentMethodModel? get defaultPaymentMethod {
    try {
      return state.paymentMethods.firstWhere((m) => m.isDefault);
    } catch (e) {
      return state.paymentMethods.isNotEmpty
          ? state.paymentMethods.first
          : null;
    }
  }
}
