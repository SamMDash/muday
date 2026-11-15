import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';

class PaymentService {
  final SupabaseClient _client;

  PaymentService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  /// Fetches available payment methods from Supabase (can be moved to a table or kept hardcoded)
  Future<List<Map<String, dynamic>>> getPaymentMethods() async {
    return [
      {'id': 'card', 'name': 'Credit Card', 'icon': 'credit_card'},
      {'id': 'paypal', 'name': 'PayPal', 'icon': 'paypal'},
      {'id': 'apple_pay', 'name': 'Apple Pay', 'icon': 'apple'},
      {'id': 'google_pay', 'name': 'Google Pay', 'icon': 'g_mobiledata'},
    ];
  }

  /// Creates a payment intent via Supabase Edge Function
  Future<Map<String, String>> createPaymentIntent(
    double amount,
    String currency,
    String orderId,
  ) async {
    try {
      final response = await _client.functions.invoke(
        'stripe-payment',
        body: {
          'action': 'create-payment-intent',
          'amount': amount,
          'currency': currency.toLowerCase(),
          'orderId': orderId,
        },
      );

      if (response.status == 200) {
        final data = response.data;
        return {
          'clientSecret': data['clientSecret'],
          'paymentIntentId': data['paymentIntentId'],
        };
      } else {
        throw Exception('Failed to create payment intent: ${response.status}');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error creating payment intent', e, stackTrace);
      throw Exception('Payment service unavailable. Please try again later.');
    }
  }

  /// Process a card payment with Stripe
  Future<Map<String, dynamic>> processCardPayment(
    double amount, {
    String currency = 'usd',
    required String orderId,
  }) async {
    try {
      // 1. Create payment intent on the server
      final paymentIntentData = await createPaymentIntent(amount, currency, orderId);
      final clientSecret = paymentIntentData['clientSecret']!;

      // 2. Initialize the payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'MUDAY Store',
          style: ThemeMode.system,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(primary: Color(0xFF0553B1)),
          ),
        ),
      );

      // 3. Present the payment sheet to the user
      await Stripe.instance.presentPaymentSheet();

      // 4. Confirm with the backend
      final confirmation = await confirmPayment(paymentIntentData['paymentIntentId']!, orderId);

      // Return success result
      return {
        'success': true,
        'paymentId': paymentIntentData['paymentIntentId'],
        'status': 'succeeded',
        'order': confirmation['order'],
      };
    } catch (e, stackTrace) {
      if (e is StripeException) {
        AppLogger.error('Stripe error', e.error.localizedMessage, stackTrace);
        throw Exception(e.error.localizedMessage);
      } else {
        AppLogger.error('Payment error', e, stackTrace);
        throw Exception(
          'An unexpected error occurred. Please try again later.',
        );
      }
    }
  }

  /// Confirm payment success with the Supabase Edge Function
  Future<Map<String, dynamic>> confirmPayment(String paymentIntentId, String orderId) async {
    try {
      final response = await _client.functions.invoke(
        'stripe-payment',
        body: {
          'action': 'confirm-payment',
          'paymentIntentId': paymentIntentId,
          'orderId': orderId,
        },
      );

      if (response.status == 200) {
        return response.data;
      } else {
        throw Exception('Failed to confirm payment: ${response.status}');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error confirming payment', e, stackTrace);
      throw Exception('Failed to confirm payment status');
    }
  }

  // Placeholder methods for other payment providers - Fail-closed until server-side gateway integration is live
  Future<Map<String, dynamic>> processPayPalPayment(double amount, {required String orderId}) async {
    AppLogger.warning('PayPal payment requested but gateway integration is not configured.');
    throw UnsupportedError(
      'PayPal payment is not yet configured. Please select credit or debit card via Stripe.',
    );
  }

  Future<Map<String, dynamic>> processApplePayment(double amount, {required String orderId}) async {
    AppLogger.warning('Apple Pay requested but gateway integration is not configured.');
    throw UnsupportedError(
      'Apple Pay is not yet configured. Please select credit or debit card via Stripe.',
    );
  }

  Future<Map<String, dynamic>> processGooglePayment(double amount, {required String orderId}) async {
    AppLogger.warning('Google Pay requested but gateway integration is not configured.');
    throw UnsupportedError(
      'Google Pay is not yet configured. Please select credit or debit card via Stripe.',
    );
  }
}
