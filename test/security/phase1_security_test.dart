import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/auth/services/auth_api_service.dart';
import 'package:zemen/features/checkout/services/payment_service.dart';
import '../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeTestSupabase();
  });

  group('Phase 1 Security: Membership & Payment Integrity (Client)', () {
    test('AuthApiService.markRegistrationFeePaid throws UnsupportedError to block client bypass', () async {
      final apiService = AuthApiService();
      expect(
        () => apiService.markRegistrationFeePaid('user-123'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('PaymentService blocks unverified PayPal payments (Fail-Closed)', () async {
      final paymentService = PaymentService();
      expect(
        () => paymentService.processPayPalPayment(99.99, orderId: 'order-123'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('PaymentService blocks unverified Apple Pay payments (Fail-Closed)', () async {
      final paymentService = PaymentService();
      expect(
        () => paymentService.processApplePayment(99.99, orderId: 'order-123'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('PaymentService blocks unverified Google Pay payments (Fail-Closed)', () async {
      final paymentService = PaymentService();
      expect(
        () => paymentService.processGooglePayment(99.99, orderId: 'order-123'),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('IAPService passes applicationUserName to bind purchases to authenticated Supabase user', () {
      final file = File('lib/features/subscription/services/iap_service.dart');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content.contains('applicationUserName: userId'), isTrue);
    });
  });

  group('Phase 1 Security: Database Hardening Migration Verification', () {
    late String migrationSql;
    late String correctionsSql;
    late String paymentSeparationSql;
    late String reconciliationSql;

    setUpAll(() {
      final file = File('supabase/migrations/20261115000000_phase1_security_hardening.sql');
      expect(file.existsSync(), isTrue, reason: 'Security migration file must exist');
      migrationSql = file.readAsStringSync();

      final corrFile = File('supabase/migrations/20261115000001_phase1_final_security_corrections.sql');
      expect(corrFile.existsSync(), isTrue, reason: 'Final corrections migration file must exist');
      correctionsSql = corrFile.readAsStringSync();

      final sepFile = File('supabase/migrations/20261115000002_phase1_payment_separation_and_identity_hardening.sql');
      expect(sepFile.existsSync(), isTrue, reason: 'Payment separation migration file must exist');
      paymentSeparationSql = sepFile.readAsStringSync();

      final recFile = File('supabase/migrations/20261115000003_phase1_durable_stripe_reconciliation.sql');
      expect(recFile.existsSync(), isTrue, reason: 'Durable reconciliation migration file must exist');
      reconciliationSql = recFile.readAsStringSync();
    });

    test('Migration enforces is_privileged_caller instead of flawed auth.uid() IS NULL', () {
      expect(migrationSql.contains('is_privileged_caller()'), isTrue);
      expect(migrationSql.contains("auth.role() = 'service_role'"), isTrue);
    });

    test('Migration eliminates public SELECT on profiles and exposes public_profiles view without PII', () {
      expect(migrationSql.contains('DROP POLICY IF EXISTS "Anyone can view seller profiles" ON public.profiles'), isTrue);
      expect(migrationSql.contains('VIEW public.public_profiles'), isTrue);
      expect(migrationSql.contains('REVOKE ALL ON public.profiles FROM anon'), isTrue);
      expect(migrationSql.contains('WITH (security_barrier = true)'), isTrue);
    });

    test('Final corrections migration restricts public_profiles strictly to approved sellers via INNER JOIN', () {
      expect(correctionsSql.contains('INNER JOIN public.seller_profiles sp ON p.id = sp.id'), isTrue);
      expect(correctionsSql.contains("sp.approval_status = 'approved'"), isTrue);
      expect(correctionsSql.contains("p.role = 'seller'"), isTrue);
    });

    test('Final corrections migration creates processed_stripe_events table for webhook idempotency', () {
      expect(correctionsSql.contains('CREATE TABLE IF NOT EXISTS public.processed_stripe_events'), isTrue);
      expect(correctionsSql.contains('event_id TEXT PRIMARY KEY'), isTrue);
      expect(correctionsSql.contains('GRANT ALL ON public.processed_stripe_events TO service_role'), isTrue);
    });

    test('Final corrections migration strengthens fulfill_order and record_and_fulfill_stripe_event', () {
      expect(correctionsSql.contains('FUNCTION public.fulfill_order'), isTrue);
      expect(correctionsSql.contains('PaymentIntent mismatch for order'), isTrue);
      expect(correctionsSql.contains('Cannot fulfill cancelled order'), isTrue);
      expect(correctionsSql.contains('FUNCTION public.record_and_fulfill_stripe_event'), isTrue);
      expect(correctionsSql.contains('Webhook event already processed'), isTrue);
    });

    test('Migration enforces profile role and privilege immutability trigger', () {
      expect(migrationSql.contains('protect_profile_fields'), isTrue);
      expect(migrationSql.contains('Users cannot change their own role or administrative privileges'), isTrue);
    });

    test('Migration blocks client-side buyer membership verification & defines secure activate_membership', () {
      expect(migrationSql.contains('protect_buyer_profile_fields'), isTrue);
      expect(migrationSql.contains('protect_buyer_profile_insert'), isTrue);
      expect(migrationSql.contains('Membership payment status can only be updated by verified server payment'), isTrue);
      expect(correctionsSql.contains('FUNCTION public.activate_membership'), isTrue);
      expect(correctionsSql.contains('A non-empty transaction identifier is required'), isTrue);
    });

    test('Migration locks seller verification, rating and sales stats', () {
      expect(migrationSql.contains('protect_seller_profile_fields'), isTrue);
      expect(migrationSql.contains('protect_seller_profile_insert'), isTrue);
      expect(migrationSql.contains('Sellers cannot alter verification status'), isTrue);
      expect(migrationSql.contains('Sellers cannot alter approval status'), isTrue);
    });

    test('Migration enforces order integrity (pending insert, locked payment status, fulfill_order RPC)', () {
      expect(migrationSql.contains('protect_order_insert'), isTrue);
      expect(migrationSql.contains('protect_order_update'), isTrue);
      expect(migrationSql.contains('NEW.is_paid := false'), isTrue);
      expect(migrationSql.contains('FUNCTION public.fulfill_order'), isTrue);
      expect(migrationSql.contains('count_in_stock'), isTrue);
    });

    test('Migration splits chat policies to prevent message tampering', () {
      expect(migrationSql.contains('Users can view their messages'), isTrue);
      expect(migrationSql.contains('Users can send messages'), isTrue);
      expect(migrationSql.contains('Senders can edit their own messages'), isTrue);
      expect(migrationSql.contains('Senders can delete their own messages'), isTrue);
    });

    test('Migration adds missing tables for content moderation and user safety', () {
      expect(migrationSql.contains('CREATE TABLE IF NOT EXISTS public.notifications'), isTrue);
      expect(migrationSql.contains('CREATE TABLE IF NOT EXISTS public.content_reports'), isTrue);
      expect(migrationSql.contains('CREATE TABLE IF NOT EXISTS public.user_blocks'), isTrue);
    });

    test('Payment separation migration enforces fail-closed purchaser identity verification', () {
      expect(paymentSeparationSql.contains('p_user_id IS NULL'), isTrue);
      expect(paymentSeparationSql.contains('v_order.user_id IS NULL'), isTrue);
      expect(paymentSeparationSql.contains('v_order.user_id <> p_user_id'), isTrue);
      expect(paymentSeparationSql.contains('cannot fulfill order with no owner account') ||
             paymentSeparationSql.contains('purchasing account has been deleted or is unlinked'), isTrue);
    });

    test('Payment separation migration enforces database check constraints', () {
      expect(paymentSeparationSql.contains('chk_buyer_profiles_payment_method'), isTrue);
      expect(paymentSeparationSql.contains("registration_payment_method IN ('apple_iap', 'google_play')"), isTrue);
      expect(paymentSeparationSql.contains('chk_orders_payment_method'), isTrue);
      expect(paymentSeparationSql.contains("payment_method NOT IN ('apple_iap', 'google_play')"), isTrue);
    });

    test('Durable Stripe reconciliation migration creates records table and atomic RPC functions', () {
      expect(reconciliationSql.contains('CREATE TABLE IF NOT EXISTS public.stripe_reconciliation_records'), isTrue);
      expect(reconciliationSql.contains('FUNCTION public.record_stripe_reconciliation_event'), isTrue);
      expect(reconciliationSql.contains('FUNCTION public.reconcile_stripe_payment'), isTrue);
      expect(reconciliationSql.contains('GRANT ALL ON public.stripe_reconciliation_records TO service_role'), isTrue);
      expect(reconciliationSql.contains('GRANT EXECUTE ON FUNCTION public.reconcile_stripe_payment'), isTrue);
    });
  });

  group('Phase 1 Security: Edge Function Hardening Verification', () {
    test('stripe-payment function enforces authoritative total, currency check, and record_and_fulfill_stripe_event', () {
      final file = File('supabase/functions/stripe-payment/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Must not trust client-supplied amount
      expect(content.contains('authoritativeTotal'), isTrue);
      expect(content.contains('order.total_price'), isTrue);
      expect(content.contains('Math.round(authoritativeTotal * 100)'), isTrue);
      // Must enforce currency check rejecting domestic ETB
      expect(content.contains('UNSUPPORTED_CURRENCY'), isTrue);
      expect(content.contains('STRIPE_SUPPORTED_CURRENCIES'), isTrue);
      // Must use idempotency key and record_and_fulfill_stripe_event RPC
      expect(content.contains('idempotencyKey'), isTrue);
      expect(content.contains('record_and_fulfill_stripe_event'), isTrue);
    });

    test('stripe-payment webhook durably records reconciliation records on missing metadata (Task 3)', () {
      final file = File('supabase/functions/stripe-payment/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Finding B & Task 3: missing orderId durably recorded
      expect(content.contains('metadata?.orderId'), isTrue);
      expect(content.contains('record_stripe_reconciliation_event'), isTrue);
      expect(content.contains('reconciliationId: recData?.reconciliation_id'), isTrue);
      expect(content.contains('requiresReconciliation: true'), isTrue);
      // Finding A & Task 3: missing userId durably recorded
      expect(content.contains('metadata?.userId'), isTrue);
      expect(content.contains('p_user_id: userId'), isTrue);
    });

    test('validate-iap-receipt function enforces mandatory account binding and Google Play verification (Tasks 1 & 2)', () {
      final file = File('supabase/functions/validate-iap-receipt/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Must enforce valid product IDs
      expect(content.contains('VALID_PRODUCT_IDS'), isTrue);
      expect(content.contains('com.hibir.zemen.membership_yearly'), isTrue);
      // Must enforce non-empty transaction ID
      expect(content.contains('A non-empty transactionId is required'), isTrue);
      // Mandatory Apple account token binding (Task 2)
      expect(content.contains('Transaction lacks mandatory account-binding token'), isTrue);
      expect(content.contains('verifyAppleReceiptPayload'), isTrue);
      expect(content.contains('cancellation_date_ms'), isTrue);
      expect(content.contains('expires_date_ms'), isTrue);
      // Google Play Developer API verification (Task 1)
      expect(content.contains('verifyGooglePlayPurchasePayload'), isTrue);
      expect(content.contains('fetchGoogleAccessToken'), isTrue);
      expect(content.contains('defaultGooglePlayApiClient'), isTrue);
      expect(content.contains('obfuscatedExternalAccountId'), isTrue);
      // Must check server secrets and fail-closed
      expect(content.contains('APPLE_IAP_SHARED_SECRET'), isTrue);
      expect(content.contains('GOOGLE_SERVICE_ACCOUNT_KEY'), isTrue);
      expect(content.contains('activate_membership'), isTrue);
    });

    test('delete-account function preserves orders and cleans up user references safely', () {
      final file = File('supabase/functions/delete-account/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Must anonymize orders rather than deleting or failing foreign keys
      expect(content.contains('Anonymize historical orders'), isTrue);
      expect(content.contains('.from("orders")'), isTrue);
      expect(content.contains('.update({ user_id: null })'), isTrue);
      // Must fail safely if anonymization or cleanup errors occur
      expect(content.contains('throw new Error'), isTrue);
    });
  });
}
