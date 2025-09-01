import 'package:flutter/foundation.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/checkout/services/payment_service.dart';

/// Comprehensive order validation service
class OrderValidationService {
  /// Validate complete order before processing
  static OrderValidationResult validateOrder({
    required List<CartItem> cartItems,
    required Map<String, dynamic>? shippingAddress,
    required String? paymentMethod,
    required double subtotal,
    required double taxAmount,
    required double shippingAmount,
    required double totalAmount,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    // Validate cart items
    final cartValidation = _validateCartItems(cartItems);
    if (!cartValidation.isValid) {
      errors.addAll(cartValidation.errors);
    }
    warnings.addAll(cartValidation.warnings);

    // Validate shipping address
    final addressValidation = _validateShippingAddress(shippingAddress);
    if (!addressValidation.isValid) {
      errors.addAll(addressValidation.errors);
    }
    warnings.addAll(addressValidation.warnings);

    // Validate payment method
    final paymentValidation = _validatePaymentMethod(paymentMethod, totalAmount);
    if (!paymentValidation.isValid) {
      errors.addAll(paymentValidation.errors);
    }
    warnings.addAll(paymentValidation.warnings);

    // Validate amounts
    final amountValidation = _validateAmounts(
      subtotal: subtotal,
      taxAmount: taxAmount,
      shippingAmount: shippingAmount,
      totalAmount: totalAmount,
      cartItems: cartItems,
    );
    if (!amountValidation.isValid) {
      errors.addAll(amountValidation.errors);
    }
    warnings.addAll(amountValidation.warnings);

    // Validate inventory availability
    final inventoryValidation = _validateInventory(cartItems);
    if (!inventoryValidation.isValid) {
      errors.addAll(inventoryValidation.errors);
    }
    warnings.addAll(inventoryValidation.warnings);

    return OrderValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
      securityScore: _calculateSecurityScore(
        paymentMethod: paymentMethod,
        totalAmount: totalAmount,
        hasWarnings: warnings.isNotEmpty,
      ),
    );
  }

  /// Validate cart items
  static ValidationResult _validateCartItems(List<CartItem> cartItems) {
    final errors = <String>[];
    final warnings = <String>[];

    if (cartItems.isEmpty) {
      errors.add('Cart is empty');
      return ValidationResult(false, errors, warnings);
    }

    for (int i = 0; i < cartItems.length; i++) {
      final item = cartItems[i];
      final itemPrefix = 'Item ${i + 1} (${item.name}):';

      // Validate required fields
      if (item.productId.isEmpty) {
        errors.add('$itemPrefix Missing product ID');
      }

      if (item.name.isEmpty) {
        errors.add('$itemPrefix Missing product name');
      }

      if (item.price <= 0) {
        errors.add('$itemPrefix Invalid price: \$${item.price}');
      }

      if (item.quantity <= 0) {
        errors.add('$itemPrefix Invalid quantity: ${item.quantity}');
      }

      // Validate reasonable limits
      if (item.quantity > 100) {
        warnings.add('$itemPrefix Large quantity: ${item.quantity}');
      }

      if (item.price > 10000) {
        warnings.add('$itemPrefix High-value item: \$${item.price}');
      }

      // Validate stock availability
      if (item.countInStock < item.quantity) {
        if (item.countInStock == 0) {
          errors.add('$itemPrefix Out of stock');
        } else {
          errors.add('$itemPrefix Insufficient stock (${item.countInStock} available, ${item.quantity} requested)');
        }
      } else if (item.countInStock < item.quantity + 5) {
        warnings.add('$itemPrefix Low stock warning (${item.countInStock} remaining)');
      }
    }

    return ValidationResult(errors.isEmpty, errors, warnings);
  }

  /// Validate shipping address
  static ValidationResult _validateShippingAddress(Map<String, dynamic>? address) {
    final errors = <String>[];
    final warnings = <String>[];

    if (address == null) {
      errors.add('Shipping address is required');
      return ValidationResult(false, errors, warnings);
    }

    // Required fields
    final requiredFields = ['address', 'city', 'postalCode', 'country'];
    for (final field in requiredFields) {
      if (!address.containsKey(field) || address[field].toString().trim().isEmpty) {
        errors.add('${_formatFieldName(field)} is required');
      }
    }

    // Validate specific fields
    if (address.containsKey('address')) {
      final addressLine = address['address'].toString().trim();
      if (addressLine.length < 5) {
        errors.add('Address must be at least 5 characters long');
      }
      if (addressLine.length > 100) {
        warnings.add('Address is unusually long (${addressLine.length} characters)');
      }
    }

    if (address.containsKey('postalCode')) {
      final postalCode = address['postalCode'].toString().trim();
      if (!_isValidPostalCode(postalCode, address['country']?.toString())) {
        errors.add('Invalid postal code format');
      }
    }

    if (address.containsKey('country')) {
      final country = address['country'].toString().trim().toUpperCase();
      if (!_isValidCountryCode(country)) {
        errors.add('Invalid country code: $country');
      }
    }

    // Optional but recommended fields
    if (!address.containsKey('state') || address['state'].toString().trim().isEmpty) {
      warnings.add('State/province not provided');
    }

    if (!address.containsKey('phone') || address['phone'].toString().trim().isEmpty) {
      warnings.add('Phone number not provided for delivery');
    }

    return ValidationResult(errors.isEmpty, errors, warnings);
  }

  /// Validate payment method
  static ValidationResult _validatePaymentMethod(String? paymentMethod, double totalAmount) {
    final errors = <String>[];
    final warnings = <String>[];

    if (paymentMethod == null || paymentMethod.trim().isEmpty) {
      errors.add('Payment method is required');
      return ValidationResult(false, errors, warnings);
    }

    final method = paymentMethod.toLowerCase();
    const validMethods = ['card', 'paypal', 'apple_pay', 'google_pay', 'cash'];
    
    if (!validMethods.contains(method)) {
      errors.add('Invalid payment method: $paymentMethod');
    }

    // Payment method specific validations
    if (method == 'cash' && totalAmount > 500) {
      errors.add('Cash on delivery not available for orders over \$500');
    }

    if ((method == 'apple_pay' || method == 'google_pay') && totalAmount > 5000) {
      warnings.add('High-value transaction - additional verification may be required');
    }

    return ValidationResult(errors.isEmpty, errors, warnings);
  }

  /// Validate order amounts
  static ValidationResult _validateAmounts({
    required double subtotal,
    required double taxAmount,
    required double shippingAmount,
    required double totalAmount,
    required List<CartItem> cartItems,
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    // Validate individual amounts
    if (subtotal <= 0) {
      errors.add('Invalid subtotal: \$${subtotal.toStringAsFixed(2)}');
    }

    if (taxAmount < 0) {
      errors.add('Invalid tax amount: \$${taxAmount.toStringAsFixed(2)}');
    }

    if (shippingAmount < 0) {
      errors.add('Invalid shipping amount: \$${shippingAmount.toStringAsFixed(2)}');
    }

    if (totalAmount <= 0) {
      errors.add('Invalid total amount: \$${totalAmount.toStringAsFixed(2)}');
    }

    // Validate calculated subtotal matches cart items
    final calculatedSubtotal = cartItems.fold<double>(
      0.0,
      (sum, item) => sum + (item.price * item.quantity),
    );

    const tolerance = 0.01; // 1 cent tolerance for floating point precision
    if ((subtotal - calculatedSubtotal).abs() > tolerance) {
      errors.add(
        'Subtotal mismatch: Expected \$${calculatedSubtotal.toStringAsFixed(2)}, '
        'got \$${subtotal.toStringAsFixed(2)}'
      );
    }

    // Validate total amount calculation
    final calculatedTotal = subtotal + taxAmount + shippingAmount;
    if ((totalAmount - calculatedTotal).abs() > tolerance) {
      errors.add(
        'Total amount mismatch: Expected \$${calculatedTotal.toStringAsFixed(2)}, '
        'got \$${totalAmount.toStringAsFixed(2)}'
      );
    }

    // Validate reasonable amounts
    if (totalAmount > 50000) {
      warnings.add('High-value order requires additional verification');
    }

    if (taxAmount > subtotal * 0.3) { // More than 30% tax seems unusual
      warnings.add('Unusually high tax rate');
    }

    if (shippingAmount > subtotal * 0.5) { // Shipping more than 50% of subtotal
      warnings.add('High shipping cost relative to order value');
    }

    return ValidationResult(errors.isEmpty, errors, warnings);
  }

  /// Validate inventory availability
  static ValidationResult _validateInventory(List<CartItem> cartItems) {
    final errors = <String>[];
    final warnings = <String>[];

    for (final item in cartItems) {
      // Check if item is discontinued or unavailable
      if (item.countInStock == 0) {
        errors.add('${item.name} is out of stock');
      } else if (item.countInStock < item.quantity) {
        errors.add(
          '${item.name}: Only ${item.countInStock} available, '
          'but ${item.quantity} requested'
        );
      }

      // Check for low stock warnings
      if (item.countInStock > 0 && item.countInStock <= 5) {
        warnings.add('${item.name}: Low stock (${item.countInStock} remaining)');
      }

      // Validate product is still active
      // Note: In a real app, you'd check against a product service
      if (item.price <= 0) {
        errors.add('${item.name}: Product may be discontinued (invalid price)');
      }
    }

    return ValidationResult(errors.isEmpty, errors, warnings);
  }

  /// Calculate security score for the order
  static double _calculateSecurityScore({
    String? paymentMethod,
    required double totalAmount,
    required bool hasWarnings,
  }) {
    double score = 100.0; // Start with perfect score

    // Payment method security
    if (paymentMethod != null) {
      final paymentService = PaymentService;
      switch (paymentMethod.toLowerCase()) {
        case 'apple_pay':
        case 'google_pay':
          // Highest security (biometric + tokenization)
          break;
        case 'card':
        case 'paypal':
          score -= 10; // Slightly lower security
          break;
        case 'cash':
          score -= 30; // Lower security
          break;
        default:
          score -= 50; // Unknown payment method
      }
    }

    // Amount-based risk assessment
    if (totalAmount > 1000) score -= 10;
    if (totalAmount > 5000) score -= 15;
    if (totalAmount > 10000) score -= 25;

    // Warnings impact
    if (hasWarnings) score -= 5;

    return (score / 100).clamp(0.0, 1.0);
  }

  /// Helper methods
  static String _formatFieldName(String field) {
    return field.replaceAll(RegExp(r'([A-Z])'), ' \$1').toLowerCase()
        .split(' ')
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  static bool _isValidPostalCode(String postalCode, String? country) {
    if (postalCode.isEmpty) return false;

    switch (country?.toUpperCase()) {
      case 'US':
        return RegExp(r'^\d{5}(-\d{4})?$').hasMatch(postalCode);
      case 'CA':
        return RegExp(r'^[A-Za-z]\d[A-Za-z] \d[A-Za-z]\d$').hasMatch(postalCode);
      case 'GB':
        return RegExp(r'^[A-Za-z]{1,2}\d[A-Za-z\d]?\s*\d[A-Za-z]{2}$').hasMatch(postalCode);
      default:
        return postalCode.trim().length >= 3; // Basic validation for other countries
    }
  }

  static bool _isValidCountryCode(String country) {
    const validCountries = {
      'US', 'CA', 'GB', 'AU', 'DE', 'FR', 'IT', 'ES', 'NL', 'SE',
      'NO', 'DK', 'FI', 'JP', 'KR', 'CN', 'IN', 'BR', 'MX', 'AR',
    };
    return validCountries.contains(country.toUpperCase());
  }

  /// Quick validation for checkout button availability
  static bool isReadyForCheckout({
    required List<CartItem> cartItems,
    required Map<String, dynamic>? shippingAddress,
    required String? paymentMethod,
  }) {
    return cartItems.isNotEmpty &&
           shippingAddress != null &&
           paymentMethod != null &&
           paymentMethod.trim().isNotEmpty;
  }

  /// Debug validation - logs all issues
  static void debugValidation(OrderValidationResult result) {
    if (kDebugMode) {
      debugPrint('=== Order Validation Results ===');
      debugPrint('Valid: ${result.isValid}');
      debugPrint('Security Score: ${(result.securityScore * 100).toStringAsFixed(1)}%');
      
      if (result.errors.isNotEmpty) {
        debugPrint('Errors:');
        for (final error in result.errors) {
          debugPrint('  - $error');
        }
      }
      
      if (result.warnings.isNotEmpty) {
        debugPrint('Warnings:');
        for (final warning in result.warnings) {
          debugPrint('  - $warning');
        }
      }
      
      debugPrint('===============================');
    }
  }
}

/// Validation result container
class ValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;

  const ValidationResult(this.isValid, this.errors, this.warnings);
}

/// Complete order validation result
class OrderValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;
  final double securityScore; // 0.0 to 1.0

  const OrderValidationResult({
    required this.isValid,
    required this.errors,
    required this.warnings,
    required this.securityScore,
  });

  /// Get the first error message for display
  String? get primaryError => errors.isNotEmpty ? errors.first : null;

  /// Get the first warning message for display  
  String? get primaryWarning => warnings.isNotEmpty ? warnings.first : null;

  /// Check if order has high security score
  bool get hasHighSecurity => securityScore >= 0.8;

  /// Get security level description
  String get securityLevel {
    if (securityScore >= 0.9) return 'Excellent';
    if (securityScore >= 0.8) return 'Good';
    if (securityScore >= 0.7) return 'Fair';
    if (securityScore >= 0.6) return 'Poor';
    return 'Critical';
  }

  /// Get formatted security score
  String get securityScorePercentage => '${(securityScore * 100).toStringAsFixed(0)}%';
}