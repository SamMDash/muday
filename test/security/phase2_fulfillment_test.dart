import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';

void main() {
  group('Phase 2 P1: Seller Order Fulfillment Migration Verification', () {
    late String fulfillmentMigrationSql;
    late String googlePlaySharedTs;

    setUpAll(() {
      final migrationFile = File('supabase/migrations/20261117000000_phase2_p1_seller_fulfillment.sql');
      expect(migrationFile.existsSync(), isTrue, reason: 'Phase 2 fulfillment migration file must exist');
      fulfillmentMigrationSql = migrationFile.readAsStringSync();

      final gpFile = File('supabase/functions/_shared/google_play.ts');
      expect(gpFile.existsSync(), isTrue, reason: 'google_play.ts must exist');
      googlePlaySharedTs = gpFile.readAsStringSync();
    });

    test('google_play.ts strictly requires payload.email_verified === true', () {
      expect(googlePlaySharedTs.contains('payload.email_verified !== true'), isTrue);
      expect(googlePlaySharedTs.contains('OIDC email is not verified by Google (expected email_verified: true)'), isTrue);
    });

    test('Migration creates public.order_fulfillments table with status check constraint', () {
      expect(fulfillmentMigrationSql.contains('CREATE TABLE IF NOT EXISTS public.order_fulfillments'), isTrue);
      expect(fulfillmentMigrationSql.contains("status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')"), isTrue);
      expect(fulfillmentMigrationSql.contains('UNIQUE (order_id, seller_id)'), isTrue);
    });

    test('Migration configures RLS on order_fulfillments for sellers and buyers', () {
      expect(fulfillmentMigrationSql.contains('ALTER TABLE public.order_fulfillments ENABLE ROW LEVEL SECURITY;'), isTrue);
      expect(fulfillmentMigrationSql.contains('"Sellers can view own fulfillments"'), isTrue);
      expect(fulfillmentMigrationSql.contains('"Buyers can view fulfillments for their orders"'), isTrue);
    });

    test('Migration creates seller_order_fulfillments_view with security barrier and privacy protection', () {
      expect(fulfillmentMigrationSql.contains('CREATE OR REPLACE VIEW public.seller_order_fulfillments_view'), isTrue);
      expect(fulfillmentMigrationSql.contains('WITH (security_barrier = true)'), isTrue);
      expect(fulfillmentMigrationSql.contains('buyer_display_name'), isTrue);
    });

    test('Migration creates fulfillment protection trigger against tampering and invalid transitions', () {
      expect(fulfillmentMigrationSql.contains('FUNCTION public.protect_order_fulfillment_update()'), isTrue);
      expect(fulfillmentMigrationSql.contains('Fulfillment ID is immutable.'), isTrue);
      expect(fulfillmentMigrationSql.contains('Invalid status transition from'), isTrue);
    });

    test('Migration creates dynamic parent order progress derivation trigger', () {
      expect(fulfillmentMigrationSql.contains('FUNCTION public.sync_order_fulfillment_progress()'), isTrue);
      expect(fulfillmentMigrationSql.contains('AFTER INSERT OR UPDATE OF status ON public.order_fulfillments'), isTrue);
    });

    test('Migration provides atomic RPC functions for status updates and fulfillment summary', () {
      expect(fulfillmentMigrationSql.contains('FUNCTION public.update_seller_fulfillment_status'), isTrue);
      expect(fulfillmentMigrationSql.contains('FUNCTION public.get_seller_fulfillment_summary'), isTrue);
    });

    test('Migration restricts public.orders SELECT to buyers, admins, and service_role', () {
      expect(fulfillmentMigrationSql.contains('DROP POLICY IF EXISTS "Buyers, sellers, and admins can view orders" ON public.orders;'), isTrue);
      expect(fulfillmentMigrationSql.contains('"Buyers and admins can view orders" ON public.orders'), isTrue);
    });
  });

  group('Phase 2 P1: OrderFulfillmentModel Unit Tests', () {
    test('Correctly deserializes JSON with items, amounts, and dates', () {
      final json = {
        'id': 'f-101',
        'order_id': 'ord-999',
        'seller_id': 'seller-1',
        'status': 'processing',
        'items': [
          {
            'product': 'prod-1',
            'name': 'Ethiopian Traditional Dress',
            'qty': 2,
            'price': 1500.0,
            'image': 'https://example.com/dress.jpg',
          },
          {
            'product': 'prod-2',
            'name': 'Scarf',
            'qty': 1,
            'price': 300.0,
            'image': '',
          }
        ],
        'subtotal': 3300.0,
        'tracking_number': 'TRK-123456',
        'shipping_carrier': 'DHL Express',
        'fulfillment_notes': 'Handle with care',
        'shipped_at': '2026-11-17T10:00:00Z',
        'delivered_at': null,
        'cancelled_at': null,
        'created_at': '2026-11-17T09:00:00Z',
        'buyer_display_name': 'Abebe B.',
        'is_paid': true,
      };

      final model = OrderFulfillmentModel.fromJson(json);

      expect(model.id, equals('f-101'));
      expect(model.orderId, equals('ord-999'));
      expect(model.sellerId, equals('seller-1'));
      expect(model.status, equals('processing'));
      expect(model.items.length, equals(2));
      expect(model.items[0].title, equals('Ethiopian Traditional Dress'));
      expect(model.items[0].quantity, equals(2));
      expect(model.items[0].price, equals(1500.0));
      expect(model.items[0].total, equals(3000.0));
      expect(model.items[0].imageUrl, equals('https://example.com/dress.jpg'));
      expect(model.subtotal, equals(3300.0));
      expect(model.trackingNumber, equals('TRK-123456'));
      expect(model.shippingCarrier, equals('DHL Express'));
      expect(model.fulfillmentNotes, equals('Handle with care'));
      expect(model.buyerDisplayName, equals('Abebe B.'));
      expect(model.isPaid, isTrue);

      // Status helpers
      expect(model.statusDisplay, equals('Processing'));
      expect(model.canShip, isFalse);
      expect(model.canDeliver, isFalse);
      expect(model.isTerminal, isFalse);
    });

    test('Status transition helpers work accurately across lifecycle stages', () {
      final pending = OrderFulfillmentModel(
        id: '1',
        orderId: 'o1',
        sellerId: 's1',
        status: 'pending',
        items: const [],
        subtotal: 0,
        createdAt: DateTime.now(),
      );
      expect(pending.statusDisplay, equals('Awaiting Payment'));
      expect(pending.canShip, isFalse);
      expect(pending.canDeliver, isFalse);
      expect(pending.isTerminal, isFalse);

      final processing = OrderFulfillmentModel(
        id: '2',
        orderId: 'o2',
        sellerId: 's1',
        status: 'processing',
        items: const [],
        subtotal: 0,
        createdAt: DateTime.now(),
      );
      expect(processing.statusDisplay, equals('Processing'));
      expect(processing.canShip, isFalse);
      expect(processing.canDeliver, isFalse);
      expect(processing.isTerminal, isFalse);

      final shipped = OrderFulfillmentModel(
        id: '3',
        orderId: 'o3',
        sellerId: 's1',
        status: 'shipped',
        items: const [],
        subtotal: 0,
        createdAt: DateTime.now(),
      );
      expect(shipped.statusDisplay, equals('Legacy order'));
      expect(shipped.canShip, isFalse);
      expect(shipped.canDeliver, isFalse);
      expect(shipped.isTerminal, isFalse);

      final delivered = OrderFulfillmentModel(
        id: '4',
        orderId: 'o4',
        sellerId: 's1',
        status: 'delivered',
        items: const [],
        subtotal: 0,
        createdAt: DateTime.now(),
      );
      expect(delivered.statusDisplay, equals('Completed'));
      expect(delivered.canShip, isFalse);
      expect(delivered.canDeliver, isFalse);
      expect(delivered.isTerminal, isTrue);

      final cancelled = OrderFulfillmentModel(
        id: '5',
        orderId: 'o5',
        sellerId: 's1',
        status: 'cancelled',
        items: const [],
        subtotal: 0,
        createdAt: DateTime.now(),
      );
      expect(cancelled.statusDisplay, equals('Cancelled'));
      expect(cancelled.canShip, isFalse);
      expect(cancelled.canDeliver, isFalse);
      expect(cancelled.isTerminal, isTrue);
    });
  });
}
