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
    late String subscriptionLifecycleSql;
    late String webhookHardeningSql;
    late String finalizePaymentSecuritySql;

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

      final subFile = File('supabase/migrations/20261115000004_phase1_annual_subscription_lifecycle.sql');
      expect(subFile.existsSync(), isTrue, reason: 'Annual subscription lifecycle migration file must exist');
      subscriptionLifecycleSql = subFile.readAsStringSync();

      final hardFile = File('supabase/migrations/20261115000005_phase1_subscription_webhook_hardening.sql');
      expect(hardFile.existsSync(), isTrue, reason: 'Webhook hardening migration file must exist');
      webhookHardeningSql = hardFile.readAsStringSync();

      final finFile = File('supabase/migrations/20261115000006_phase1_finalize_payment_security.sql');
      expect(finFile.existsSync(), isTrue, reason: 'Finalize payment security migration file must exist');
      finalizePaymentSecuritySql = finFile.readAsStringSync();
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

    test('Annual subscription lifecycle migration creates buyer_subscriptions table and authoritative lifecycle RPCs', () {
      expect(subscriptionLifecycleSql.contains('CREATE TABLE IF NOT EXISTS public.buyer_subscriptions'), isTrue);
      expect(subscriptionLifecycleSql.contains('chk_sub_status'), isTrue);
      expect(subscriptionLifecycleSql.contains('chk_sub_provider'), isTrue);
      expect(subscriptionLifecycleSql.contains('chk_sub_environment'), isTrue);
      expect(subscriptionLifecycleSql.contains('CREATE TABLE IF NOT EXISTS public.apple_subscription_events'), isTrue);
      expect(subscriptionLifecycleSql.contains('CREATE TABLE IF NOT EXISTS public.google_subscription_events'), isTrue);
      expect(subscriptionLifecycleSql.contains('FUNCTION public.sync_buyer_subscription'), isTrue);
      expect(subscriptionLifecycleSql.contains('FUNCTION public.has_active_membership'), isTrue);
      expect(subscriptionLifecycleSql.contains('FUNCTION public.process_apple_subscription_notification'), isTrue);
      expect(subscriptionLifecycleSql.contains('FUNCTION public.process_google_subscription_notification'), isTrue);
      expect(subscriptionLifecycleSql.contains('Security violation: Subscription'), isTrue);
    });

    test('Migration 20261115000005 hardens webhook processing with Pub/Sub message deduplication and stale event protection', () {
      expect(webhookHardeningSql.contains('ADD COLUMN IF NOT EXISTS message_id TEXT'), isTrue);
      expect(webhookHardeningSql.contains('idx_google_sub_events_message_id'), isTrue);
      expect(webhookHardeningSql.contains('p_message_id TEXT DEFAULT NULL'), isTrue);
      expect(webhookHardeningSql.contains('stale_ignored'), isTrue);
      expect(webhookHardeningSql.contains('p_current_period_ends_at < v_existing.current_period_ends_at'), isTrue);
    });

    test('Migration 20261115000006 enforces revocation consistency check constraint and terminal state protection', () {
      expect(finalizePaymentSecuritySql.contains('chk_sub_revocation_consistency'), isTrue);
      expect(finalizePaymentSecuritySql.contains("((status = 'revoked' AND revoked_at IS NOT NULL) OR (status <> 'revoked' AND revoked_at IS NULL))"), isTrue);
      expect(finalizePaymentSecuritySql.contains("v_existing.status = 'revoked'"), isTrue);
      expect(finalizePaymentSecuritySql.contains('COALESCE(EXCLUDED.revoked_at, NOW())'), isTrue);
      expect(finalizePaymentSecuritySql.contains('ELSE NULL'), isTrue);
      expect(finalizePaymentSecuritySql.contains('stale_ignored'), isTrue);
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

    test('Production shared module apple_iap.ts enforces StoreKit 2 and legacy account binding', () {
      final file = File('supabase/functions/_shared/apple_iap.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      expect(content.contains('verifyAppleStoreKit2Transaction'), isTrue);
      expect(content.contains('verifyAppleLegacyReceipt'), isTrue);
      expect(content.contains('parseAppStoreNotificationV2'), isTrue);
      expect(content.contains('appAccountToken'), isTrue);
      expect(content.contains('ALLOWED_APPLE_BUNDLE_IDS'), isTrue);
      expect(content.contains('VALID_APPLE_PRODUCT_IDS'), isTrue);
    });

    test('Production shared module google_play.ts implements full Google Play Developer API & RTDN parsing', () {
      final file = File('supabase/functions/_shared/google_play.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      expect(content.contains('verifyGooglePlaySubscription'), isTrue);
      expect(content.contains('DefaultGooglePlayApiClient'), isTrue);
      expect(content.contains('createGoogleServiceAccountJwt'), isTrue);
      expect(content.contains('fetchGoogleAccessToken'), isTrue);
      expect(content.contains('parseGoogleRtdnMessage'), isTrue);
      expect(content.contains('obfuscatedExternalAccountId'), isTrue);
      expect(content.contains('ALLOWED_GOOGLE_PACKAGE_NAMES'), isTrue);
    });

    test('validate-iap-receipt function uses production shared modules and authoritative sync_buyer_subscription', () {
      final file = File('supabase/functions/validate-iap-receipt/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Uses production modules
      expect(content.contains("from \"../_shared/apple_iap.ts\""), isTrue);
      expect(content.contains("from \"../_shared/google_play.ts\""), isTrue);
      expect(content.contains('VALID_PRODUCT_IDS'), isTrue);
      expect(content.contains('verifyAppleStoreKit2Transaction'), isTrue);
      expect(content.contains('verifyAppleLegacyReceipt'), isTrue);
      expect(content.contains('verifyGooglePlaySubscription'), isTrue);
      // Persists authoritative subscription
      expect(content.contains('sync_buyer_subscription'), isTrue);
      expect(content.contains('originalTransactionId'), isTrue);
      expect(content.contains('currentPeriodEndsAt'), isTrue);
    });

    test('apple_iap.ts includes official Apple Root CA certificates and cryptographic JWS verification', () {
      final file = File('supabase/functions/_shared/apple_iap.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      expect(content.contains('APPLE_ROOT_CA_G3_PEM'), isTrue);
      expect(content.contains('APPLE_ROOT_CA_G2_PEM'), isTrue);
      expect(content.contains('APPLE_INC_ROOT_PEM'), isTrue);
      expect(content.contains('verifyAppleJwsSignature'), isTrue);
      expect(content.contains('checkIssued'), isTrue);
    });

    test('google_play.ts includes Google Pub/Sub OIDC Bearer token verification and authoritative fetching', () {
      final file = File('supabase/functions/_shared/google_play.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      expect(content.contains('verifyGooglePubSubOidcToken'), isTrue);
      expect(content.contains('DefaultGoogleJwksClient'), isTrue);
      expect(content.contains('fetchAuthoritativeGoogleSubscription'), isTrue);
      expect(content.contains('https://accounts.google.com'), isTrue);
      expect(content.contains('https://www.googleapis.com/oauth2/v3/certs'), isTrue);
    });

    test('apple-iap-webhook and google-play-webhook enforce cryptographic and authoritative verification', () {
      final appleWebhook = File('supabase/functions/apple-iap-webhook/index.ts');
      expect(appleWebhook.existsSync(), isTrue);
      final appleContent = appleWebhook.readAsStringSync();
      expect(appleContent.contains('parseAppStoreNotificationV2'), isTrue);
      expect(appleContent.contains('ALLOWED_APPLE_BUNDLE_IDS'), isTrue);
      expect(appleContent.contains('process_apple_subscription_notification'), isTrue);
      // Finding 2: Apple webhook fail-closed, no default active, mandatory expiresDate
      expect(appleContent.contains('Unsupported Apple notification type'), isTrue);
      expect(appleContent.contains('Missing mandatory expiresDate'), isTrue);
      expect(appleContent.contains('notificationType === "TEST"'), isTrue);
      expect(appleContent.contains('CONSUMPTION_REQUEST'), isTrue);

      final googleWebhook = File('supabase/functions/google-play-webhook/index.ts');
      expect(googleWebhook.existsSync(), isTrue);
      final googleContent = googleWebhook.readAsStringSync();
      expect(googleContent.contains('verifyGooglePubSubOidcToken'), isTrue);
      expect(googleContent.contains('fetchAuthoritativeGoogleSubscription'), isTrue);
      expect(googleContent.contains('parseGoogleRtdnMessage'), isTrue);
      expect(googleContent.contains('process_google_subscription_notification'), isTrue);
      // Finding 1: Google Pub/Sub authentication fail-closed configuration checks
      expect(googleContent.contains('GOOGLE_PUBSUB_AUDIENCE'), isTrue);
      expect(googleContent.contains('GOOGLE_PUBSUB_SERVICE_ACCOUNT_EMAIL'), isTrue);
      expect(googleContent.contains('requireAudience: true'), isTrue);
      expect(googleContent.contains('requireEmail: true'), isTrue);
    });

    test('delete-account function preserves orders and cleans up user references safely', () {
      final file = File('supabase/functions/delete-account/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Preserve historical orders by removing their direct user association.
      expect(content.contains('db.from("orders").update({user_id:null})'), isTrue);
      // Abort safely on order, personal-data cleanup, or Auth deletion errors.
      expect(content.contains('if(ordersErr)'), isTrue);
      expect(content.contains('if(error){console.error("Deletion cleanup failed"'), isTrue);
      expect(content.contains('db.auth.admin.deleteUser(userId)'), isTrue);
      expect(content.contains('if(error){console.error("Auth deletion failed"'), isTrue);
    });
  });
}
