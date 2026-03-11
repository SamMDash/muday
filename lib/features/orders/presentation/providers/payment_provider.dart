import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/services/payment_service.dart';
import 'package:zemen/core/services/api/api_service.dart';

// Provider for PaymentService
final paymentServiceProvider = Provider<PaymentService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return PaymentService(apiService);
});

// Provider for payment methods
final paymentMethodsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final paymentService = ref.watch(paymentServiceProvider);
  return paymentService.getPaymentMethods();
});

// Payment state
class PaymentState {
  final bool isLoading;
  final String? error;
  final bool isSuccess;
  final String selectedPaymentMethod;
  final Map<String, dynamic>? paymentResult;

  PaymentState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
    this.selectedPaymentMethod = '',
    this.paymentResult,
  });

  PaymentState copyWith({
    bool? isLoading,
    String? error,
    bool? isSuccess,
    String? selectedPaymentMethod,
    Map<String, dynamic>? paymentResult,
  }) {
    return PaymentState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      paymentResult: paymentResult ?? this.paymentResult,
    );
  }
}

// Payment notifier
class PaymentNotifier extends StateNotifier<PaymentState> {
  final PaymentService _paymentService;

  PaymentNotifier(this._paymentService) : super(PaymentState());

  void setSelectedPaymentMethod(String method) {
    state = state.copyWith(selectedPaymentMethod: method);
  }

  Future<void> processPayment(double amount) async {
    if (state.selectedPaymentMethod.isEmpty) {
      state = state.copyWith(
        error: 'Please select a payment method',
        isLoading: false,
      );
      return;
    }

    state = state.copyWith(isLoading: true, error: null, isSuccess: false);

    try {
      bool success = false;
      Map<String, dynamic>? result;

      switch (state.selectedPaymentMethod) {
        case 'Credit Card':
          final paymentResult = await _paymentService.processCardPayment(
            amount,
          );
          success = paymentResult['success'] ?? false;
          result = paymentResult;
          break;
        case 'PayPal':
          success = await _paymentService.processPayPalPayment(amount);
          result = {'status': 'succeeded', 'method': 'PayPal'};
          break;
        case 'Apple Pay':
          success = await _paymentService.processApplePayment(amount);
          result = {'status': 'succeeded', 'method': 'Apple Pay'};
          break;
        case 'Google Pay':
          success = await _paymentService.processGooglePayment(amount);
          result = {'status': 'succeeded', 'method': 'Google Pay'};
          break;
        default:
          throw Exception('Unsupported payment method');
      }

      state = state.copyWith(
        isLoading: false,
        isSuccess: success,
        paymentResult: result,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        isSuccess: false,
      );
    }
  }

  void resetPaymentState() {
    state = PaymentState();
  }
}

// Provider for payment state
final paymentProvider = StateNotifierProvider<PaymentNotifier, PaymentState>((
  ref,
) {
  final paymentService = ref.watch(paymentServiceProvider);
  return PaymentNotifier(paymentService);
});
