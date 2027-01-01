import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

const root = join(dirname(fileURLToPath(import.meta.url)), '../..');
const read = (path) => readFileSync(join(root, path), 'utf8');

const migration = read('supabase/migrations/20270101170000_disable_product_order_workflow.sql');
const stripe = read('supabase/functions/stripe-payment/index.ts');
const cart = read('apps/web/components/cart-view.tsx');
const checkoutRoute = read('apps/web/app/checkout/page.tsx');
const buyerOrdersRoute = read('apps/web/app/orders/page.tsx');
const sellerOrdersRoute = read('apps/web/app/seller/dashboard/orders/page.tsx');
const sellerAnalyticsRoute = read('apps/web/app/seller/dashboard/analytics/page.tsx');
const sellerDashboard = read('apps/web/app/seller/dashboard/page.tsx');
const flutterDashboard = read('lib/features/sellers/presentation/screens/seller_dashboard_screen.dart');
const flutterRoutes = read('lib/main.dart');
const wishlist = read('apps/web/components/wishlist-view.tsx');
const footer = read('apps/web/components/site-footer.tsx');
const mobileMenu = read('apps/web/components/mobile-menu.tsx');
const help = read('apps/web/app/help/page.tsx');
const terms = read('apps/web/content/terms_of_service.md');
const privacy = read('apps/web/content/privacy_policy.md');
const flutterHelp = read('lib/features/help/presentation/screens/help_center_screen.dart');
const flutterCart = read('lib/features/cart/presentation/screens/cart_screen.dart');
const flutterWishlist = read('lib/features/wishlist/presentation/screens/wishlist_screen.dart');

test('product checkout is hard-disabled while signed legacy webhooks remain supported', () => {
  assert.match(stripe, /if \(!isWebhookRequest\)/);
  assert.match(stripe, /PRODUCT_PAYMENTS_DISABLED/);
  assert.doesNotMatch(stripe, /PRODUCT_PAYMENTS_ENABLED/);
  assert.match(stripe, /stripe-signature/);
});

test('database migration disables order creation, settlement and fulfilment write paths', () => {
  for (const fn of [
    'create_order_with_inventory',
    'update_seller_fulfillment_status',
    'confirm_direct_settlement',
    'request_order_return',
    'review_order_return',
    'restock_received_order_return',
  ]) assert.match(migration, new RegExp(`REVOKE ALL ON FUNCTION public\\.${fn}\\(`));
  assert.match(migration, /DROP POLICY IF EXISTS "Users can insert their own orders"/);
  assert.match(migration, /DROP POLICY IF EXISTS "Users and admins can update orders"/);
  assert.match(migration, /DROP POLICY IF EXISTS "Sellers can update own fulfillments"/);
  assert.match(migration, /REVOKE INSERT, UPDATE, DELETE ON TABLE public\.orders/);
  assert.match(migration, /REVOKE INSERT, UPDATE, DELETE ON TABLE public\.order_fulfillments/);
  assert.match(migration, /record_and_fulfill_stripe_event[\s\S]*FROM PUBLIC, anon, authenticated;/);
});

test('web buyer and seller transaction routes no longer render order workflows', () => {
  assert.ok(checkoutRoute.includes("redirect('/cart')"));
  assert.ok(buyerOrdersRoute.includes("redirect('/cart')"));
  assert.ok(sellerOrdersRoute.includes("redirect('/seller/dashboard')"));
  assert.ok(sellerAnalyticsRoute.includes("redirect('/seller/dashboard')"));
  assert.doesNotMatch(sellerDashboard, /total_orders|revenue_by_currency|fulfillment/);
  assert.doesNotMatch(flutterDashboard, /sellerFulfillmentSummaryProvider|View Orders|Sales & Analytics/);
  assert.ok(flutterRoutes.includes("GoRoute(path: '/orders', redirect: (context, state) => '/cart')"));
});

test('cart remains a shortlist and wishlist remains available without checkout or delivery totals', () => {
  assert.match(cart, /Your shortlist/);
  assert.match(cart, /contact its seller/);
  assert.doesNotMatch(cart, /href="\/checkout"|Continue to checkout|Delivery charges|Items subtotal/);
  assert.match(wishlist, /wishlist/);
  assert.match(flutterCart, /Your shortlist/);
  assert.doesNotMatch(flutterWishlist, /moving them to bag requires payment/i);
});


test('help, navigation and legal disclosures describe the independent-exchange model', () => {
  assert.doesNotMatch(footer, /Track an order|Delivery &amp; returns|order history/);
  assert.doesNotMatch(mobileMenu, /My orders|Free delivery/);
  assert.match(help, /contact the seller/i);
  assert.match(help, /does not process product payments/i);
  assert.doesNotMatch(help, /shown during checkout|order history/);
  assert.match(terms, /No Managed Product Transactions/);
  assert.doesNotMatch(terms, /order-management tools|order-specific instructions/);
  assert.doesNotMatch(privacy, /Shipping and delivery addresses|calculate shipping\/delivery estimates/);
  assert.match(privacy, /Legacy Records/);
  assert.doesNotMatch(flutterHelp, /options shown during checkout|order details in your account/);
});
