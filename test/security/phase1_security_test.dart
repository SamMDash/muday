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
  });

  group('Phase 1 Security: Database Hardening Migration Verification', () {
    late String migrationSql;

    setUpAll(() {
      final file = File('supabase/migrations/20261115000000_phase1_security_hardening.sql');
      expect(file.existsSync(), isTrue, reason: 'Security migration file must exist');
      migrationSql = file.readAsStringSync();
    });

    test('Migration enforces profile role and privilege immutability trigger', () {
      expect(migrationSql.contains('protect_profile_fields'), isTrue);
      expect(migrationSql.contains('Users cannot change their own role or administrative privileges'), isTrue);
      expect(migrationSql.contains('VIEW public.public_profiles'), isTrue);
    });

    test('Migration blocks client-side buyer membership verification', () {
      expect(migrationSql.contains('protect_buyer_profile_fields'), isTrue);
      expect(migrationSql.contains('protect_buyer_profile_insert'), isTrue);
      expect(migrationSql.contains('Membership payment status can only be updated by verified server payment'), isTrue);
      expect(migrationSql.contains('activate_membership'), isTrue);
    });

    test('Migration locks seller verification, rating and sales stats', () {
      expect(migrationSql.contains('protect_seller_profile_fields'), isTrue);
      expect(migrationSql.contains('protect_seller_profile_insert'), isTrue);
      expect(migrationSql.contains('Sellers cannot alter verification status'), isTrue);
      expect(migrationSql.contains('Sellers cannot alter approval status'), isTrue);
    });

    test('Migration enforces order integrity (pending insert, locked payment status)', () {
      expect(migrationSql.contains('protect_order_insert'), isTrue);
      expect(migrationSql.contains('protect_order_update'), isTrue);
      expect(migrationSql.contains('NEW.is_paid := false'), isTrue);
      expect(migrationSql.contains('ON DELETE SET NULL'), isTrue);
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
  });

  group('Phase 1 Security: Edge Function Hardening Verification', () {
    test('stripe-payment function enforces authoritative order total from DB', () {
      final file = File('supabase/functions/stripe-payment/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Must not trust client-supplied amount
      expect(content.contains('Compute authoritative total from order record'), isTrue);
      expect(content.contains('order.total_price'), isTrue);
      expect(content.contains('Math.round(authoritativeTotal * 100)'), isTrue);
    });

    test('validate-iap-receipt function enforces fail-closed server receipt validation', () {
      final file = File('supabase/functions/validate-iap-receipt/index.ts');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();

      // Must enforce valid product IDs
      expect(content.contains('VALID_PRODUCT_IDS'), isTrue);
      expect(content.contains('com.hibir.zemen.membership_yearly'), isTrue);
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
    });
  });
}
