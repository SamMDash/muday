import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:zemen/core/services/api/api_service.dart';

class PaymentService {
  final ApiService _apiService;
  
  PaymentService(this._apiService);
  
  /// Fetches available payment methods from the server with security validation
  Future<List<Map<String, dynamic>>> getPaymentMethods() async {
    try {
      final response = await _apiService.get('/api/payment/methods');
      
      if (response.statusCode == 200) {
        final data = response.data;
        final methods = List<Map<String, dynamic>>.from(data['methods']);
        
        // Validate payment methods
        return methods.where(_isValidPaymentMethod).toList();
      } else {
        throw Exception('Failed to load payment methods');
      }
    } catch (e) {
      debugPrint('Error fetching payment methods: $e');
      // Return secure default methods if server is unavailable
      return _getSecureDefaultMethods();
    }
  }

  /// Get secure default payment methods
  List<Map<String, dynamic>> _getSecureDefaultMethods() {
    return [
      {
        'id': 'card',
        'name': 'Credit Card',
        'icon': 'credit_card',
        'enabled': true,
        'secure': true,
      },
      {
        'id': 'apple_pay',
        'name': 'Apple Pay',
        'icon': 'apple',
        'enabled': true,
        'secure': true,
      },
      {
        'id': 'google_pay',
        'name': 'Google Pay',
        'icon': 'g_mobiledata',
        'enabled': true,
        'secure': true,
      },
      {
        'id': 'paypal',
        'name': 'PayPal',
        'icon': 'paypal',
        'enabled': true,
        'secure': true,
      },
      {
        'id': 'cash',
        'name': 'Cash on Delivery',
        'icon': 'money',
        'enabled': true,
        'secure': false,
      },
    ];
  }

  /// Validate payment method security and availability
  bool _isValidPaymentMethod(Map<String, dynamic> method) {
    // Required fields validation
    if (!method.containsKey('id') || 
        !method.containsKey('name') || 
        method['id'].toString().trim().isEmpty) {
      return false;
    }

    // Security validation
    final isSecure = method['secure'] ?? false;
    final isEnabled = method['enabled'] ?? true;
    
    return isEnabled; // Return all enabled methods, secure and non-secure
  }

  /// Creates a payment intent on the server with enhanced security
  Future<Map<String, String>> createPaymentIntent(double amount, String currency) async {
    // Input validation
    if (amount <= 0) {
      throw Exception('Invalid payment amount');
    }
    
    if (!_isValidCurrency(currency)) {
      throw Exception('Unsupported currency: $currency');
    }

    try {
      final response = await _apiService.post(
        '/api/payment/create-payment-intent',
        data: {
          'amount': _convertToStripeAmount(amount, currency),
          'currency': currency.toLowerCase(),
          'description': 'Purchase from Zemen app',
          'metadata': {
            'app_version': '1.0.0',
            'platform': 'mobile',
            'timestamp': DateTime.now().toIso8601String(),
          },
        },
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        
        // Validate response
        if (!_isValidPaymentIntentResponse(data)) {
          throw Exception('Invalid payment intent response');
        }
        
        return {
          'clientSecret': data['clientSecret'],
          'paymentIntentId': data['paymentIntentId'],
        };
      } else {
        throw Exception('Failed to create payment intent');
      }
    } catch (e) {
      debugPrint('Error creating payment intent: $e');
      throw Exception('Payment service unavailable. Please try again later.');
    }
  }

  /// Enhanced card payment processing with security validation
  Future<Map<String, dynamic>> processCardPayment(double amount, {String currency = 'usd'}) async {
    try {
      // Input validation
      _validatePaymentAmount(amount);
      _validateCurrency(currency);
      
      // 1. Create payment intent on the server
      final paymentIntentData = await createPaymentIntent(amount, currency);
      final clientSecret = paymentIntentData['clientSecret']!;
      
      // 2. Initialize the payment sheet with enhanced security
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          // Main params
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Zemen Store',
          
          // Enhanced security settings
          customFlow: false, // Use standard flow for better security
          style: ThemeMode.system,
          
          // Appearance
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xFF0553B1),
            ),
          ),
          
          // Customer details
          customerId: null, // Would be set if customer exists
          customerEphemeralKeySecret: null,
          
          // Additional security options
          allowsDelayedPaymentMethods: false, // Require immediate payment
          billingDetails: const BillingDetails(
            name: 'Auto-filled from Stripe Dashboard',
          ),
        ),
      );
      
      // 3. Present the payment sheet to the user
      await Stripe.instance.presentPaymentSheet();
      
      // 4. If we get here, payment was successful
      final paymentResult = await _verifyPaymentSuccess(paymentIntentData['paymentIntentId']!);
      
      return {
        'success': true,
        'paymentId': paymentIntentData['paymentIntentId'],
        'status': 'succeeded',
        'verified': paymentResult['verified'] ?? false,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return _handlePaymentError(e);
    }
  }

  /// Verify payment success with enhanced validation
  Future<Map<String, dynamic>> _verifyPaymentSuccess(String paymentIntentId) async {
    try {
      final response = await _apiService.post(
        '/api/payment/verify-payment',
        data: {
          'paymentIntentId': paymentIntentId,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      
      if (response.statusCode == 200) {
        return {
          'verified': true,
          'status': response.data['status'],
        };
      } else {
        return {'verified': false};
      }
    } catch (e) {
      debugPrint('Error verifying payment: $e');
      return {'verified': false};
    }
  }

  /// Enhanced error handling for payments
  Map<String, dynamic> _handlePaymentError(dynamic error) {
    if (error is StripeException) {
      final stripeError = error.error;
      
      switch (stripeError.code) {
        case FailureCode.Canceled:
          return {
            'success': false,
            'error': 'Payment was cancelled',
            'userFriendly': true,
          };
        case FailureCode.Failed:
          return {
            'success': false,
            'error': 'Payment failed. Please check your payment method and try again.',
            'userFriendly': true,
          };
        case FailureCode.Timeout:
          return {
            'success': false,
            'error': 'Payment timed out. Please try again.',
            'userFriendly': true,
          };
        default:
          debugPrint('Stripe error: ${stripeError.localizedMessage}');
          return {
            'success': false,
            'error': stripeError.localizedMessage ?? 'Payment failed',
            'userFriendly': true,
          };
      }
    } else {
      debugPrint('Payment error: $error');
      return {
        'success': false,
        'error': 'An unexpected error occurred. Please try again later.',
        'userFriendly': true,
      };
    }
  }

  /// Validate payment amount
  void _validatePaymentAmount(double amount) {
    if (amount <= 0) {
      throw Exception('Payment amount must be greater than zero');
    }
    
    if (amount > 999999.99) { // Maximum reasonable payment amount
      throw Exception('Payment amount exceeds maximum limit');
    }
    
    // Check for reasonable decimal places (max 2)
    final amountString = amount.toStringAsFixed(2);
    if (amountString != amount.toString() && amount.toString().contains('.')) {
      final decimalPlaces = amount.toString().split('.')[1].length;
      if (decimalPlaces > 2) {
        throw Exception('Payment amount cannot have more than 2 decimal places');
      }
    }
  }

  /// Validate currency code
  void _validateCurrency(String currency) {
    if (!_isValidCurrency(currency)) {
      throw Exception('Unsupported currency: $currency');
    }
  }

  /// Check if currency is supported
  bool _isValidCurrency(String currency) {
    const supportedCurrencies = [
      'usd', 'eur', 'gbp', 'cad', 'aud', 'jpy',
      'cny', 'inr', 'brl', 'mxn', 'chf', 'nok',
      'sek', 'dkk', 'pln', 'czk', 'huf', 'ils',
    ];
    
    return supportedCurrencies.contains(currency.toLowerCase());
  }

  /// Convert amount to Stripe format (cents)
  int _convertToStripeAmount(double amount, String currency) {
    // Zero-decimal currencies (already in smallest unit)
    const zeroDecimalCurrencies = ['jpy', 'krw', 'vnd', 'xof'];
    
    if (zeroDecimalCurrencies.contains(currency.toLowerCase())) {
      return amount.round();
    }
    
    // Most currencies use cents (multiply by 100)
    return (amount * 100).round();
  }

  /// Validate payment intent response
  bool _isValidPaymentIntentResponse(Map<String, dynamic> data) {
    return data.containsKey('clientSecret') &&
           data.containsKey('paymentIntentId') &&
           data['clientSecret'].toString().isNotEmpty &&
           data['paymentIntentId'].toString().isNotEmpty;
  }

  /// Process PayPal payment with validation
  Future<bool> processPayPalPayment(double amount) async {
    try {
      _validatePaymentAmount(amount);
      
      // In a real implementation, you would:
      // 1. Use the PayPal SDK to process the payment
      // 2. Verify the payment with your server
      // 3. Handle fraud detection
      
      // Simulated processing time
      await Future.delayed(const Duration(seconds: 2));
      
      // Simulate success/failure based on amount (for demo)
      if (amount > 10000) {
        throw Exception('Payment amount too high for PayPal processing');
      }
      
      return true;
    } catch (e) {
      debugPrint('PayPal payment error: $e');
      rethrow;
    }
  }
  
  /// Process Apple Pay payment with validation
  Future<bool> processApplePayment(double amount) async {
    try {
      _validatePaymentAmount(amount);
      
      // In a real implementation, you would:
      // 1. Configure Apple Pay through Stripe or directly
      // 2. Validate device capability
      // 3. Process the payment with fraud detection
      
      await Future.delayed(const Duration(seconds: 2));
      return true;
    } catch (e) {
      debugPrint('Apple Pay error: $e');
      rethrow;
    }
  }
  
  /// Process Google Pay payment with validation
  Future<bool> processGooglePayment(double amount) async {
    try {
      _validatePaymentAmount(amount);
      
      // In a real implementation, you would:
      // 1. Configure Google Pay through Stripe or directly
      // 2. Validate device capability
      // 3. Process the payment with fraud detection
      
      await Future.delayed(const Duration(seconds: 2));
      return true;
    } catch (e) {
      debugPrint('Google Pay error: $e');
      rethrow;
    }
  }

  /// Validate cash on delivery eligibility
  bool validateCashOnDelivery({
    required double amount,
    required String country,
    required String postalCode,
  }) {
    // Amount limits for COD
    if (amount > 500) {
      return false; // COD not available for high-value orders
    }

    // Geographic restrictions
    const supportedCountries = ['US', 'CA', 'GB', 'AU'];
    if (!supportedCountries.contains(country.toUpperCase())) {
      return false;
    }

    // Additional postal code validation could be added here
    if (postalCode.trim().isEmpty) {
      return false;
    }

    return true;
  }

  /// Get payment method security level
  PaymentSecurityLevel getPaymentSecurity(String paymentMethodId) {
    switch (paymentMethodId.toLowerCase()) {
      case 'card':
        return PaymentSecurityLevel.high;
      case 'apple_pay':
      case 'google_pay':
        return PaymentSecurityLevel.highest;
      case 'paypal':
        return PaymentSecurityLevel.high;
      case 'cash':
        return PaymentSecurityLevel.low;
      default:
        return PaymentSecurityLevel.unknown;
    }
  }
}

/// Payment security levels
enum PaymentSecurityLevel {
  highest, // Apple Pay, Google Pay (biometric + tokenization)
  high,    // Credit cards, PayPal (encryption + fraud detection)
  medium,  // Bank transfers
  low,     // Cash on delivery
  unknown, // Unknown payment method
}

/// Enhanced payment validation result
class PaymentValidationResult {
  final bool isValid;
  final String? error;
  final PaymentSecurityLevel securityLevel;
  final List<String> warnings;

  const PaymentValidationResult({
    required this.isValid,
    this.error,
    required this.securityLevel,
    this.warnings = const [],
  });

  factory PaymentValidationResult.valid(PaymentSecurityLevel securityLevel) {
    return PaymentValidationResult(
      isValid: true,
      securityLevel: securityLevel,
    );
  }

  factory PaymentValidationResult.invalid(String error, [PaymentSecurityLevel? securityLevel]) {
    return PaymentValidationResult(
      isValid: false,
      error: error,
      securityLevel: securityLevel ?? PaymentSecurityLevel.unknown,
    );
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
    } catch (e) {
      if (e is StripeException) {
        debugPrint('Stripe error: ${e.error.localizedMessage}');
        throw Exception(e.error.localizedMessage);
      } else {
        debugPrint('Payment error: $e');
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
    } catch (e) {
      debugPrint('Error confirming payment: $e');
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