import 'package:flutter/foundation.dart' show kIsWeb;

/// Central payment feature flags.
///
/// Product payments remain implemented but disabled until MUDAY completes
/// merchant onboarding, configures provider credentials, and explicitly enables
/// the feature in the deployment environment.
///
/// Never enable product payments by changing a client-only flag: the Supabase
/// Edge Function independently enforces PRODUCT_PAYMENTS_ENABLED.
class PaymentConfig {
  PaymentConfig._();

  static const bool productPaymentsEnabled = bool.fromEnvironment(
    'PRODUCT_PAYMENTS_ENABLED',
    defaultValue: false,
  );

  static const bool stripeEnabled = bool.fromEnvironment(
    'STRIPE_ENABLED',
    defaultValue: false,
  );

  static const String stripePublishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool get canOfferCardPayments =>
      !kIsWeb &&
      productPaymentsEnabled &&
      stripeEnabled &&
      stripePublishableKey.trim().isNotEmpty;
}
