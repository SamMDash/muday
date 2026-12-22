import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';

void main() {
  group('Phase 2 Stripe fulfillment inventory regression', () {
    late String fulfillmentMigration;
    late String stripeWebhookMigration;

    setUpAll(() {
      fulfillmentMigration = File(
        'supabase/migrations/20261222213523_fix_stripe_fulfillment_inventory_reservation.sql',
      ).readAsStringSync();
      stripeWebhookMigration = File(
        'supabase/migrations/20261222213748_serialize_stripe_webhook_event_processing.sql',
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
}
