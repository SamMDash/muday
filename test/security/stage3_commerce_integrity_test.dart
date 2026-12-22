import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';

void main() {
  group('Phase 2 Stripe fulfillment inventory regression', () {
    late String fulfillmentMigration;
    late String stripeWebhookMigration;
    late String stripePaymentFunction;

    setUpAll(() {
      fulfillmentMigration = File(
        'supabase/migrations/20261222213523_fix_stripe_fulfillment_inventory_reservation.sql',
      ).readAsStringSync();
      stripeWebhookMigration = File(
        'supabase/migrations/20261222213748_serialize_stripe_webhook_event_processing.sql',
      ).readAsStringSync();
      stripePaymentFunction = File(
        'supabase/functions/stripe-payment/index.ts',
      ).readAsStringSync();
    });

    test('does not deduct inventory again when checkout already reserved it', () {
      expect(
        fulfillmentMigration.contains('IF NOT COALESCE(v_order.inventory_reserved, FALSE) THEN'),
        isTrue,
      );
      expect(
        fulfillmentMigration.contains('Stock was already decremented during checkout'),
        isTrue,
      );
    });

    test('prefers canonical product UUID fields over the product route', () {
      final productIdPosition = fulfillmentMigration.indexOf("NULLIF(v_item->>'product_id', '')");
      final idPosition = fulfillmentMigration.indexOf("NULLIF(v_item->>'id', '')");
      final productRoutePosition = fulfillmentMigration.indexOf("NULLIF(v_item->>'product', '')");
      expect(productIdPosition, greaterThanOrEqualTo(0));
      expect(idPosition, greaterThan(productIdPosition));
      expect(productRoutePosition, greaterThan(idPosition));
      expect(
        fulfillmentMigration.contains("v_prod_id := (v_item->>'product')::uuid"),
        isFalse,
      );
    });

    test('legacy reservations are written to the fulfillment inventory ledger', () {
      expect(
        fulfillmentMigration.contains('INSERT INTO public.order_inventory_reservations'),
        isTrue,
      );
      expect(fulfillmentMigration.contains("SET inventory_reserved = TRUE"), isTrue);
      expect(fulfillmentMigration.contains("'reserved'"), isTrue);
    });

    test('does not create a second PaymentIntent until the prior one is confirmed canceled', () {
      expect(stripePaymentFunction.contains('EXISTING_PAYMENT_INTENT_UNVERIFIABLE'), isTrue);
      expect(stripePaymentFunction.contains('EXISTING_PAYMENT_INTENT_MISMATCH'), isTrue);
      expect(stripePaymentFunction.contains('existingPi.status !== "canceled"'), isTrue);
      expect(stripePaymentFunction.contains('PAYMENT_CONFIRMATION_PENDING'), isTrue);
      final statusGuard = stripePaymentFunction.indexOf('existingPi.status !== "canceled"');
      final createIntent = stripePaymentFunction.indexOf('stripe.paymentIntents.create(');
      expect(statusGuard, greaterThanOrEqualTo(0));
      expect(createIntent, greaterThan(statusGuard));
    });

    test('binds mobile confirmation to the exact PaymentIntent saved on the order', () {
      final savedIntentGuard = stripePaymentFunction.indexOf('savedPaymentResult?.id !== paymentIntentId');
      final retrieveIntent = stripePaymentFunction.indexOf('stripe.paymentIntents.retrieve(paymentIntentId)');
      expect(savedIntentGuard, greaterThanOrEqualTo(0));
      expect(retrieveIntent, greaterThan(savedIntentGuard));
    });

    test('serializes concurrent duplicate Stripe webhook events before fulfillment', () {
      final lockPosition = stripeWebhookMigration.indexOf('pg_advisory_xact_lock(hashtextextended(p_event_id, 0))');
      final lookupPosition = stripeWebhookMigration.indexOf('FROM public.processed_stripe_events');
      final fulfillmentPosition = stripeWebhookMigration.indexOf('public.fulfill_order(');
      expect(lockPosition, greaterThanOrEqualTo(0));
      expect(lookupPosition, greaterThan(lockPosition));
      expect(fulfillmentPosition, greaterThan(lookupPosition));
      expect(stripeWebhookMigration.contains('ON CONFLICT (event_id) DO NOTHING'), isTrue);
      expect(stripeWebhookMigration.contains('Webhook event was processed concurrently.'), isTrue);
    });
  });

  group('Phase 2 reconciliation and return-restock hardening', () {
    late String hardeningMigration;
    late String cancellationMigration;
    late String legacyCompatibilityMigration;

    setUpAll(() {
      hardeningMigration = File(
        'supabase/migrations/20261222214237_harden_stripe_reconciliation_and_return_restock.sql',
      ).readAsStringSync();
      cancellationMigration = File(
        'supabase/migrations/20261222214521_preserve_unlimited_stock_on_legacy_cancellation.sql',
      ).readAsStringSync();
      legacyCompatibilityMigration = File(
        'supabase/migrations/20261222214642_support_legacy_product_ids_in_returns_and_cancellation.sql',
      ).readAsStringSync();
    });

    test('requires immutable Stripe event, order, user, amount and currency evidence', () {
      expect(hardeningMigration.contains("v_rec.event_type <> 'payment_intent.succeeded'"), isTrue);
      expect(hardeningMigration.contains("v_rec.stripe_object_id !~ '^pi_[A-Za-z0-9]+
    late String commerceMigration;
    late String restockMigration;
    late String fulfillmentModel;

    setUpAll(() {
      commerceMigration = File(
        'supabase/migrations/20261216072642_stage3_order_inventory_fulfillment_integrity.sql',
      ).readAsStringSync();
      restockMigration = File(
        'supabase/migrations/20261216072727_stage3_return_restock_ledger_accounting.sql',
      ).readAsStringSync();
      fulfillmentModel = File(
        'lib/features/orders/data/models/order_fulfillment_model.dart',
      ).readAsStringSync();
    });

    test('records one stock reservation per seller fulfillment and product', () {
      expect(commerceMigration.contains('order_inventory_reservations'), isTrue);
      expect(commerceMigration.contains('UNIQUE (fulfillment_id, product_id)'), isTrue);
      expect(commerceMigration.contains('pg_advisory_xact_lock'), isFalse,
          reason: 'Idempotency locking is implemented in the pre-existing order RPC.');
      expect(commerceMigration.contains('ON CONFLICT (fulfillment_id, product_id) DO NOTHING'), isTrue);
    });

    test('releases reservations exactly once on cancellation and consumes on delivery', () {
      expect(commerceMigration.contains("status = 'released'"), isTrue);
      expect(commerceMigration.contains("status = 'consumed'"), isTrue);
      expect(commerceMigration.contains('release_inventory_on_fulfillment_cancel'), isTrue);
      expect(commerceMigration.contains('consume_inventory_on_fulfillment_delivery'), isTrue);
    });

    test('keeps direct settlement separate from platform payment state', () {
      expect(commerceMigration.contains('direct_settlement_confirmations'), isTrue);
      expect(commerceMigration.contains('confirm_direct_settlement'), isTrue);
      expect(commerceMigration.contains('SET is_paid ='), isFalse);
      expect(commerceMigration.contains('Only the package seller can confirm receipt'), isTrue);
    });

    test('records fulfillment audit events and restricts client writes', () {
      expect(commerceMigration.contains('order_fulfillment_events'), isTrue);
      expect(commerceMigration.contains('record_order_fulfillment_event'), isTrue);
      expect(commerceMigration.contains('REVOKE ALL ON TABLE public.order_fulfillment_events FROM PUBLIC, anon'), isTrue);
    });

    test('supports delivered-item returns with quantity validation and controlled restocking', () {
      expect(commerceMigration.contains('request_order_return'), isTrue);
      expect(commerceMigration.contains('RETURN_QUANTITY_EXCEEDED'), isTrue);
      expect(commerceMigration.contains('review_order_return'), isTrue);
      expect(restockMigration.contains('restocked_quantity'), isTrue);
      expect(restockMigration.contains('RETURN_INVENTORY_LEDGER_MISMATCH'), isTrue);
    });

    test('only delivered packages are eligible for returns', () {
      expect(commerceMigration.contains("v_f.status <> 'delivered'"), isTrue);
      expect(commerceMigration.contains('RETURN_NOT_ELIGIBLE'), isTrue);
    });

    test('requires carrier and tracking information before dispatch', () {
      expect(commerceMigration.contains('SHIPPING_DETAILS_REQUIRED'), isTrue);
    });

    test('parses seller-confirmed direct settlement into the fulfillment model', () {
      expect(fulfillmentModel.contains('directSettlementConfirmedAt'), isTrue);
      final model = OrderFulfillmentModel.fromJson({
        'id': 'fulfillment-1',
        'order_id': 'order-1',
        'seller_id': 'seller-1',
        'status': 'delivered',
        'items': const [],
        'subtotal': 250,
        'currency': 'ETB',
        'payment_method': 'direct',
        'created_at': '2026-12-16T07:00:00Z',
        'direct_settlement_method': 'telebirr',
        'direct_settlement_amount': 250,
        'direct_settlement_confirmed_at': '2026-12-16T07:10:00Z',
      });
      expect(model.directSettlementMethod, 'telebirr');
      expect(model.directSettlementAmount, 250);
      expect(model.directSettlementConfirmedAt, isNotNull);
    });

    test('leaves settlement amount absent when no confirmation exists', () {
      final model = OrderFulfillmentModel.fromJson({
        'id': 'fulfillment-2',
        'order_id': 'order-2',
        'seller_id': 'seller-1',
        'status': 'pending',
        'items': const [],
        'subtotal': 100,
        'created_at': '2026-12-16T07:00:00Z',
      });
      expect(model.directSettlementAmount, isNull);
      expect(model.directSettlementConfirmedAt, isNull);
    });
  });
}
"), isTrue);
      expect(hardeningMigration.contains('v_rec.amount IS NULL'), isTrue);
      expect(hardeningMigration.contains('v_rec.currency IS NULL'), isTrue);
      expect(hardeningMigration.contains('v_rec.order_id IS DISTINCT FROM p_order_id::TEXT'), isTrue);
      expect(hardeningMigration.contains('v_rec.user_id IS DISTINCT FROM p_user_id::TEXT'), isTrue);
      expect(hardeningMigration.contains('p_amount := v_rec.amount'), isTrue);
      expect(hardeningMigration.contains('p_currency := v_rec.currency'), isTrue);
      expect(hardeningMigration.contains('COALESCE(v_rec.amount, v_order.total_price)'), isFalse);
      expect(hardeningMigration.contains('COALESCE(v_rec.currency, v_order.currency'), isFalse);
    });

    test('rejects Stripe event-ID collisions during manual reconciliation', () {
      expect(hardeningMigration.contains('Stripe event % is already bound to a different transaction.'), isTrue);
      expect(hardeningMigration.contains('v_existing_event.payment_intent_id IS DISTINCT FROM v_rec.stripe_object_id'), isTrue);
      expect(hardeningMigration.contains('v_existing_event.order_id IS DISTINCT FROM p_order_id'), isTrue);
    });

    test('requires a consumed inventory ledger before any return stock increment', () {
      final ledgerLookup = hardeningMigration.indexOf('FROM public.order_inventory_reservations');
      final missingLedgerGuard = hardeningMigration.indexOf('RETURN_INVENTORY_LEDGER_MISSING');
      final stockIncrement = hardeningMigration.indexOf('ELSE count_in_stock + v_quantity');
      expect(ledgerLookup, greaterThanOrEqualTo(0));
      expect(missingLedgerGuard, greaterThan(ledgerLookup));
      expect(stockIncrement, greaterThan(missingLedgerGuard));
      expect(hardeningMigration.contains("v_reservation.status NOT IN ('consumed', 'restocked')"), isTrue);
      expect(hardeningMigration.contains('restocked_quantity + v_quantity > v_reservation.quantity'), isTrue);
    });

    test('recognizes legacy product UUID snapshots in return eligibility and cancellation fallback', () {
      expect(
        legacyCompatibilityMigration.contains("COALESCE(source.item->>'product_id', source.item->>'id', source.item->>'product')"),
        isTrue,
      );
      expect(
        legacyCompatibilityMigration.contains("NULLIF(v_item->>'product_id','')"),
        isTrue,
      );
      expect(legacyCompatibilityMigration.contains("NULLIF(v_item->>'id','')"), isTrue);
      expect(legacyCompatibilityMigration.contains("NULLIF(v_item->>'product','')"), isTrue);
    });

    test('preserves unlimited-stock NULL values when cancelling ledger and legacy reservations', () {
      expect(
        cancellationMigration.contains('WHEN count_in_stock IS NULL THEN NULL'),
        isTrue,
      );
      expect(cancellationMigration.contains('ELSE count_in_stock + v_reservation.quantity'), isTrue);
      expect(cancellationMigration.contains('ELSE count_in_stock + v_quantity'), isTrue);
    });

    test('preserves unlimited-stock NULL values when processing returns', () {
      expect(
        hardeningMigration.contains('CASE WHEN count_in_stock IS NULL THEN NULL ELSE count_in_stock + v_quantity END'),
        isTrue,
      );
    });
  });

  group('Stage 3 commerce and inventory integrity', () {
    late String commerceMigration;
    late String restockMigration;
    late String fulfillmentModel;

    setUpAll(() {
      commerceMigration = File(
        'supabase/migrations/20261216072642_stage3_order_inventory_fulfillment_integrity.sql',
      ).readAsStringSync();
      restockMigration = File(
        'supabase/migrations/20261216072727_stage3_return_restock_ledger_accounting.sql',
      ).readAsStringSync();
      fulfillmentModel = File(
        'lib/features/orders/data/models/order_fulfillment_model.dart',
      ).readAsStringSync();
    });

    test('records one stock reservation per seller fulfillment and product', () {
      expect(commerceMigration.contains('order_inventory_reservations'), isTrue);
      expect(commerceMigration.contains('UNIQUE (fulfillment_id, product_id)'), isTrue);
      expect(commerceMigration.contains('pg_advisory_xact_lock'), isFalse,
          reason: 'Idempotency locking is implemented in the pre-existing order RPC.');
      expect(commerceMigration.contains('ON CONFLICT (fulfillment_id, product_id) DO NOTHING'), isTrue);
    });

    test('releases reservations exactly once on cancellation and consumes on delivery', () {
      expect(commerceMigration.contains("status = 'released'"), isTrue);
      expect(commerceMigration.contains("status = 'consumed'"), isTrue);
      expect(commerceMigration.contains('release_inventory_on_fulfillment_cancel'), isTrue);
      expect(commerceMigration.contains('consume_inventory_on_fulfillment_delivery'), isTrue);
    });

    test('keeps direct settlement separate from platform payment state', () {
      expect(commerceMigration.contains('direct_settlement_confirmations'), isTrue);
      expect(commerceMigration.contains('confirm_direct_settlement'), isTrue);
      expect(commerceMigration.contains('SET is_paid ='), isFalse);
      expect(commerceMigration.contains('Only the package seller can confirm receipt'), isTrue);
    });

    test('records fulfillment audit events and restricts client writes', () {
      expect(commerceMigration.contains('order_fulfillment_events'), isTrue);
      expect(commerceMigration.contains('record_order_fulfillment_event'), isTrue);
      expect(commerceMigration.contains('REVOKE ALL ON TABLE public.order_fulfillment_events FROM PUBLIC, anon'), isTrue);
    });

    test('supports delivered-item returns with quantity validation and controlled restocking', () {
      expect(commerceMigration.contains('request_order_return'), isTrue);
      expect(commerceMigration.contains('RETURN_QUANTITY_EXCEEDED'), isTrue);
      expect(commerceMigration.contains('review_order_return'), isTrue);
      expect(restockMigration.contains('restocked_quantity'), isTrue);
      expect(restockMigration.contains('RETURN_INVENTORY_LEDGER_MISMATCH'), isTrue);
    });

    test('only delivered packages are eligible for returns', () {
      expect(commerceMigration.contains("v_f.status <> 'delivered'"), isTrue);
      expect(commerceMigration.contains('RETURN_NOT_ELIGIBLE'), isTrue);
    });

    test('requires carrier and tracking information before dispatch', () {
      expect(commerceMigration.contains('SHIPPING_DETAILS_REQUIRED'), isTrue);
    });

    test('parses seller-confirmed direct settlement into the fulfillment model', () {
      expect(fulfillmentModel.contains('directSettlementConfirmedAt'), isTrue);
      final model = OrderFulfillmentModel.fromJson({
        'id': 'fulfillment-1',
        'order_id': 'order-1',
        'seller_id': 'seller-1',
        'status': 'delivered',
        'items': const [],
        'subtotal': 250,
        'currency': 'ETB',
        'payment_method': 'direct',
        'created_at': '2026-12-16T07:00:00Z',
        'direct_settlement_method': 'telebirr',
        'direct_settlement_amount': 250,
        'direct_settlement_confirmed_at': '2026-12-16T07:10:00Z',
      });
      expect(model.directSettlementMethod, 'telebirr');
      expect(model.directSettlementAmount, 250);
      expect(model.directSettlementConfirmedAt, isNotNull);
    });

    test('leaves settlement amount absent when no confirmation exists', () {
      final model = OrderFulfillmentModel.fromJson({
        'id': 'fulfillment-2',
        'order_id': 'order-2',
        'seller_id': 'seller-1',
        'status': 'pending',
        'items': const [],
        'subtotal': 100,
        'created_at': '2026-12-16T07:00:00Z',
      });
      expect(model.directSettlementAmount, isNull);
      expect(model.directSettlementConfirmedAt, isNull);
    });
  });

  group('Phase 2 final payment and stock consistency', () {
    late String unlimitedStockMigration;
    late String stripeEventSerializationMigration;
    late String stripePaymentSource;
    late String telebirrWebhookSource;

    setUpAll(() {
      unlimitedStockMigration = File(
        'supabase/migrations/20261222214800_allow_unlimited_stock_checkout.sql',
      ).readAsStringSync();
      stripeEventSerializationMigration = File(
        'supabase/migrations/20261222214900_serialize_manual_stripe_reconciliation.sql',
      ).readAsStringSync();
      stripePaymentSource = File(
        'supabase/functions/stripe-payment/index.ts',
      ).readAsStringSync();
      telebirrWebhookSource = File(
        'supabase/functions/telebirr-webhook/index.ts',
      ).readAsStringSync();
    });

    test('treats NULL stock as unlimited at checkout without decrementing it', () {
      expect(
        unlimitedStockMigration.contains('IF v_product.count_in_stock IS NOT NULL'),
        isTrue,
      );
      expect(
        unlimitedStockMigration.contains('SET count_in_stock = count_in_stock - v_line.quantity'),
        isTrue,
      );
      expect(
        unlimitedStockMigration.contains('IF COALESCE(v_product.count_in_stock, 0) < v_line.quantity'),
        isFalse,
      );
      expect(
        unlimitedStockMigration.contains('SET count_in_stock = COALESCE(count_in_stock, 0) - v_line.quantity'),
        isFalse,
      );
    });

    test('serializes manual reconciliation with webhook event processing', () {
      expect(
        stripeEventSerializationMigration.contains(
          'pg_advisory_xact_lock(hashtextextended(v_rec.event_id, 0))',
        ),
        isTrue,
      );
      expect(
        stripeEventSerializationMigration.contains(
          'already recorded with a different payment binding.',
        ),
        isTrue,
      );
    });

    test('rejects replacement checkout when the existing Stripe session is unresolved', () {
      expect(
        stripePaymentSource.contains('EXISTING_CHECKOUT_SESSION_UNVERIFIABLE'),
        isTrue,
      );
      expect(
        stripePaymentSource.contains('CHECKOUT_SESSION_STATE_UNRESOLVED'),
        isTrue,
      );
      expect(
        stripePaymentSource.contains('existingSession.status !== "expired"'),
        isTrue,
      );
    });

    test('ignores empty legacy product fields when validating return quantities', () {
      final migration = File(
        'supabase/migrations/20261222215600_ignore_empty_legacy_return_product_ids.sql',
      ).readAsStringSync();
      expect(
        migration.contains("COALESCE(NULLIF(source.item->>'product_id',''), NULLIF(source.item->>'id',''), NULLIF(source.item->>'product',''))"),
        isTrue,
      );
    });

    test('adds indexes for Phase 2 return and reconciliation foreign keys', () {
      final migration = File(
        'supabase/migrations/20261222215500_index_commerce_reconciliation_foreign_keys.sql',
      ).readAsStringSync();
      expect(migration.contains('idx_order_returns_fulfillment_id'), isTrue);
      expect(migration.contains('idx_order_returns_order_id'), isTrue);
      expect(migration.contains('idx_stripe_reconciliation_reconciled_by'), isTrue);
    });

    test('keeps Telebirr webhook disabled in repository source', () {
      expect(telebirrWebhookSource.contains('payment_method_disabled'), isTrue);
      expect(telebirrWebhookSource.contains('status: 410'), isTrue);
      expect(telebirrWebhookSource.contains('constructEvent'), isFalse);
    });
  });

}
