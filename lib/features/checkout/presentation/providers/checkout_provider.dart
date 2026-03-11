import 'package:flutter_riverpod/flutter_riverpod.dart';

class CheckoutState {
  final Map<String, dynamic>? shippingAddress;
  final String? paymentMethod;
  final double taxPrice;
  final double shippingPrice;
  final bool isLoading;
  final String? error;

  CheckoutState({
    this.shippingAddress,
    this.paymentMethod,
    this.taxPrice = 0.0,
    this.shippingPrice = 0.0,
    this.isLoading = false,
    this.error,
  });

  CheckoutState copyWith({
    Map<String, dynamic>? shippingAddress,
    String? paymentMethod,
    double? taxPrice,
    double? shippingPrice,
    bool? isLoading,
    String? error,
  }) {
    return CheckoutState(
      shippingAddress: shippingAddress ?? this.shippingAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      taxPrice: taxPrice ?? this.taxPrice,
      shippingPrice: shippingPrice ?? this.shippingPrice,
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

  // Save shipping address
  void saveShippingAddress(Map<String, dynamic> address) {
    state = state.copyWith(shippingAddress: address);
  }

  // Save payment method
  void savePaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  // Calculate tax (simplified: 5% of subtotal)
  void calculateTax(double subtotal) {
    final tax = subtotal * 0.05; // 5% tax
    state = state.copyWith(taxPrice: tax);
  }

  // Calculate shipping (simplified: free over $50, otherwise $5)
  void calculateShipping(double subtotal) {
    final shipping = subtotal >= 50 ? 0.0 : 5.0;
    state = state.copyWith(shippingPrice: shipping);
  }

  // Reset checkout data
  void resetCheckout() {
    state = CheckoutState();
  }
}
