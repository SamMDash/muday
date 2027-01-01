-- MUDAY is a listing and discovery marketplace, not an order, payment,
-- fulfilment, delivery, or return-processing platform.
-- Preserve historical commerce tables for data retention, but disable the
-- authenticated client RPCs that create or manage product orders.
-- Seller registration/membership billing is intentionally unaffected.

REVOKE ALL ON FUNCTION public.create_order_with_inventory(JSONB, JSONB, TEXT, TEXT, UUID)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.confirm_direct_settlement(UUID, TEXT, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.request_order_return(UUID, JSONB, TEXT)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.review_order_return(UUID, TEXT, TEXT)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.restock_received_order_return(UUID)
  FROM PUBLIC, anon, authenticated;

COMMENT ON TABLE public.orders IS
  'Legacy historical order records retained for compatibility. New product orders are disabled; buyers and sellers arrange exchange independently.';
COMMENT ON TABLE public.order_fulfillments IS
  'Legacy historical fulfillment records retained for compatibility. MUDAY does not manage product fulfilment, delivery, settlement, or returns.';
