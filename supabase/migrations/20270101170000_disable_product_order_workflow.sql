-- MUDAY is a listing and discovery marketplace, not an order, payment,
-- fulfilment, delivery, or return-processing platform.
-- Preserve historical commerce tables for data retention, but disable the
-- client and service-side entry points for new product orders and seller fulfilment.
-- Seller registration/membership billing is intentionally unaffected.

REVOKE ALL ON FUNCTION public.create_order_with_inventory(JSONB, JSONB, TEXT, TEXT, UUID)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.confirm_direct_settlement(UUID, TEXT, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.request_order_return(UUID, JSONB, TEXT)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.review_order_return(UUID, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.restock_received_order_return(UUID)
  FROM PUBLIC, anon, authenticated, service_role;


-- Disable the legacy Stripe/product-order settlement entry points as well.
-- These are separate from seller registration and membership billing.
-- Keep these two entry points service-role-only so signed Stripe webhooks can
-- reconcile legacy payments already in flight; no client can call them and no
-- new product orders can be created.
REVOKE ALL ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.record_and_fulfill_stripe_event(TEXT, TEXT, UUID, TEXT, TEXT, NUMERIC, TEXT, UUID)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_seller_fulfillment_summary()
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.is_order_seller(JSONB, UUID)
  FROM PUBLIC, anon, authenticated, service_role;

-- The legacy RLS policies also allowed direct client writes that bypassed the
-- RPC boundary. Keep historical SELECT access, but close all direct write paths.
DROP POLICY IF EXISTS "Users can insert their own orders" ON public.orders;
DROP POLICY IF EXISTS "Users and admins can update orders" ON public.orders;
DROP POLICY IF EXISTS "Sellers can update own fulfillments" ON public.order_fulfillments;

REVOKE INSERT, UPDATE, DELETE ON TABLE public.orders
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE INSERT, UPDATE, DELETE ON TABLE public.order_fulfillments
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE INSERT, UPDATE, DELETE ON TABLE public.direct_settlement_confirmations
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE INSERT, UPDATE, DELETE ON TABLE public.order_returns
  FROM PUBLIC, anon, authenticated, service_role;

COMMENT ON TABLE public.orders IS
  'Legacy historical order records retained for compatibility. New product orders are disabled; buyers and sellers arrange exchange independently.';
COMMENT ON TABLE public.order_fulfillments IS
  'Legacy historical fulfillment records retained for compatibility. MUDAY does not manage product fulfilment, delivery, settlement, or returns.';
