import 'package:flutter_riverpod/flutter_riverpod.dart';

class CheckoutState {
  final String? paymentMethod;
  final double taxPrice;
  final bool isLoading;
  final String? error;

  CheckoutState({
    this.paymentMethod,
    this.taxPrice = 0.0,
    this.isLoading = false,
    this.error,
  });

  CheckoutState copyWith({
    String? paymentMethod,
    double? taxPrice,
    bool? isLoading,
    String? error,
  }) {
    return CheckoutState(
      paymentMethod: paymentMethod ?? this.paymentMethod,
      taxPrice: taxPrice ?? this.taxPrice,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final checkoutProviderNotifier =
    StateNotifierProvider<CheckoutNotifier, CheckoutState>((ref) {
      return CheckoutNotifier();
    });

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  CheckoutNotifier() : super(CheckoutState());

  // Save payment method
  void savePaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  // Calculate tax (simplified: 5% of subtotal)
  void calculateTax(double subtotal) {
    final tax = subtotal * 0.05; // 5% tax
    state = state.copyWith(taxPrice: tax);
  }

  // Reset checkout data
  void resetCheckout() {
    state = CheckoutState();
  }
}
