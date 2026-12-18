-- Phase 10: preserve the delivery destination as it was at order placement.
-- Addresses in the address book are mutable; historical orders must not follow
-- later edits to a customer's default address.
ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS shipping_address JSONB;

COMMENT ON COLUMN public.orders.shipping_address IS
  'Immutable checkout-time delivery destination snapshot for customer order history.';
