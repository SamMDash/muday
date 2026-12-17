import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/config/payment_config.dart';
import 'package:zemen/core/utils/app_logger.dart';

class PaymentService {
  final SupabaseClient _client;

  PaymentService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  /// Product payments are deliberately disabled for the initial MUDAY release.
  /// Buyers and sellers agree payment terms directly with one another.
  Future<List<Map<String, dynamic>>> getPaymentMethods() async {
    final methods = <Map<String, dynamic>>[
      {
        'id': 'direct',
        'name': 'Arrange with seller',
        'icon': 'handshake',
        'enabled': true,
      },
    ];

    if (PaymentConfig.canOfferCardPayments) {
      methods.insert(0, {
        'id': 'card',
        'name': 'Credit / debit card',
        'icon': 'credit_card',
        'enabled': true,
      });
    }
    return methods;
  }

  void _ensureProductPaymentsEnabled() {
    if (!PaymentConfig.canOfferCardPayments) {
      throw UnsupportedError(
        'Online product payments are not enabled yet. Please arrange payment directly with the seller.',
      );
    }
  }

  /// Creates a payment intent via Supabase Edge Function
  Future<Map<String, String>> createPaymentIntent(
    double amount,
    String currency,
    String orderId,
  ) async {
    _ensureProductPaymentsEnabled();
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
    _ensureProductPaymentsEnabled();
    try {
      if (PaymentConfig.stripePublishableKey.trim().isEmpty) {
        throw StateError('STRIPE_PUBLISHABLE_KEY is not configured.');
      }
      Stripe.publishableKey = PaymentConfig.stripePublishableKey;
      await Stripe.instance.applySettings();

      // 1. Create payment intent on the server
      final paymentIntentData = await createPaymentIntent(amount, currency, orderId);
      final clientSecret = paymentIntentData['clientSecret']!;

      // 2. Initialize the payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'MUDAY Store',
          style: ThemeMode.system,
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: AppDesignSystem.primary,
            ),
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
    _ensureProductPaymentsEnabled();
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
      'PayPal is not available. Please arrange payment directly with the seller.',
    );
  }

  Future<Map<String, dynamic>> processApplePayment(double amount, {required String orderId}) async {
    AppLogger.warning('Apple Pay requested but gateway integration is not configured.');
    throw UnsupportedError(
      'Apple Pay is not available. Please arrange payment directly with the seller.',
    );
  }

  Future<Map<String, dynamic>> processGooglePayment(double amount, {required String orderId}) async {
    AppLogger.warning('Google Pay requested but gateway integration is not configured.');
    throw UnsupportedError(
      'Google Pay is not available. Please arrange payment directly with the seller.',
    );
  }
}
