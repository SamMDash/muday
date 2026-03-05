import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

class PaymentService {
  final ApiService _apiService;
  
  PaymentService(this._apiService);
  
  /// Fetches available payment methods from the server
  Future<List<Map<String, dynamic>>> getPaymentMethods() async {
    try {
      final response = await _apiService.get('/api/payment/methods');
      
      if (response.statusCode == 200) {
        final data = response.data;
        return List<Map<String, dynamic>>.from(data['methods']);
      } else {
        throw Exception('Failed to load payment methods');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error fetching payment methods', e, stackTrace);
      // Return default methods if server is unavailable
      return [
        {'id': 'card', 'name': 'Credit Card', 'icon': 'credit_card'},
        {'id': 'paypal', 'name': 'PayPal', 'icon': 'paypal'},
        {'id': 'apple_pay', 'name': 'Apple Pay', 'icon': 'apple'},
        {'id': 'google_pay', 'name': 'Google Pay', 'icon': 'g_mobiledata'},
      ];
    }
  }

  /// Creates a payment intent on the server and returns the client secret
  Future<Map<String, String>> createPaymentIntent(double amount, String currency) async {
    try {
      final response = await _apiService.post(
        '/api/payment/create-payment-intent',
        data: {
          'amount': amount,
          'currency': currency.toLowerCase(),
          'description': 'Purchase from Zemen app'
        },
      );
      
      if (response.statusCode == 200) {
        return {
          'clientSecret': response.data['clientSecret'],
          'paymentIntentId': response.data['paymentIntentId'],
        };
      } else {
        throw Exception('Failed to create payment intent');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error creating payment intent', e, stackTrace);
      throw Exception('Payment service unavailable. Please try again later.');
    }
  }
  
  /// Process a card payment with Stripe
  Future<Map<String, dynamic>> processCardPayment(double amount, {String currency = 'usd'}) async {
    try {
      // 1. Create payment intent on the server
      final paymentIntentData = await createPaymentIntent(amount, currency);
      final clientSecret = paymentIntentData['clientSecret']!;
      
      // 2. Initialize the payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          // Main params
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Zemen Store',
          // Appearance
          style: ThemeMode.system,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xFF0553B1),
            ),
          ),
          // Additional options
          billingDetails: const BillingDetails(
            name: 'Auto-filled from Stripe Dashboard',
          ),
        ),
      );
      
      // 3. Present the payment sheet to the user
      await Stripe.instance.presentPaymentSheet();
      
      // 4. If we get here, payment was successful - confirm with Stripe
      await Stripe.instance.confirmPaymentSheetPayment();
      
      // Return success result
      return {
        'success': true,
        'paymentId': paymentIntentData['paymentIntentId'],
        'status': 'succeeded'
      };
    } catch (e, stackTrace) {
      if (e is StripeException) {
        AppLogger.error('Stripe error', e.error.localizedMessage, stackTrace);
        throw Exception(e.error.localizedMessage);
      } else {
        AppLogger.error('Payment error', e, stackTrace);
        throw Exception('An unexpected error occurred. Please try again later.');
      }
    }
  }
  
  /// Confirm payment success with the server
  Future<Map<String, dynamic>> confirmPayment(String paymentIntentId) async {
    try {
      final response = await _apiService.post(
        '/api/payment/confirm-payment',
        data: {'paymentIntentId': paymentIntentId},
      );
      
      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Failed to confirm payment');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error confirming payment', e, stackTrace);
      throw Exception('Failed to confirm payment status');
    }
  }

  /// Process PayPal payment
  /// This is a placeholder that would be implemented with PayPal's SDK
  Future<bool> processPayPalPayment(double amount) async {
    // In a real implementation, you would:
    // 1. Use the PayPal SDK to process the payment
    // 2. Verify the payment with your server
    
    // This is a simulated success for demonstration
    await Future.delayed(const Duration(seconds: 2));
    return true;
  }
  
  /// Process Apple Pay payment
  /// This is a placeholder that would be implemented with Apple Pay
  Future<bool> processApplePayment(double amount) async {
    // In a real implementation, you would:
    // 1. Configure Apple Pay through Stripe or directly
    // 2. Process the payment
    
    // This is a simulated success for demonstration
    await Future.delayed(const Duration(seconds: 2));
    return true;
  }
  
  /// Process Google Pay payment
  /// This is a placeholder that would be implemented with Google Pay
  Future<bool> processGooglePayment(double amount) async {
    // In a real implementation, you would:
    // 1. Configure Google Pay through Stripe or directly
    // 2. Process the payment
    
    // This is a simulated success for demonstration
    await Future.delayed(const Duration(seconds: 2));
    return true;
  }
}