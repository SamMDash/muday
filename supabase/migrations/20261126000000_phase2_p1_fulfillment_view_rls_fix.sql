-- ============================================================================
-- Migration: 20261126000000_phase2_p1_fulfillment_view_rls_fix.sql
-- Description: P0 security fix for seller_order_fulfillments_view.
--
--   The view was created with security_barrier = true but WITHOUT
--   security_invoker. Postgres views execute with the privileges of the view
--   OWNER (normally postgres / service role), so RLS on order_fulfillments,
--   orders and profiles was never applied when reading through the view.
--   Combined with "GRANT SELECT ... TO anon", any unauthenticated client could
--   read every seller fulfillment including buyer names, payment status,
--   order totals and item contents for the entire marketplace.
--
--   Fix:
--     1. Recreate the view WITH (security_invoker = true, security_barrier = true)
--        so the caller's own RLS policies apply.
--     2. Revoke SELECT from anon; only authenticated sellers and admins may
--        read it (the underlying RLS still filters rows per seller).
-- ============================================================================

DROP VIEW IF EXISTS public.seller_order_fulfillments_view;

CREATE OR REPLACE VIEW public.seller_order_fulfillments_view
WITH (security_barrier = true, security_invoker = true) AS
SELECT
    f.id AS fulfillment_id,
    f.order_id,
    f.seller_id,
    f.status AS fulfillment_status,
    f.items,
    f.subtotal,
    f.tracking_number,
    f.shipping_carrier,
    f.fulfillment_notes,
    f.shipped_at,
    f.delivered_at,
    f.cancelled_at,
    f.created_at,
    f.updated_at,
    o.created_at AS order_created_at,
    o.status AS order_status,
    o.is_paid,
    o.currency,
    p.name AS buyer_name,
    p.display_name AS buyer_display_name
FROM public.order_fulfillments f
JOIN public.orders o ON o.id = f.order_id
LEFT JOIN public.profiles p ON p.id = o.user_id;

-- Only authenticated users may query the view; row visibility is decided by
-- the order_fulfillments / orders RLS policies now that the view is
-- security_invoker.
REVOKE ALL ON public.seller_order_fulfillments_view FROM PUBLIC;
REVOKE ALL ON public.seller_order_fulfillments_view FROM anon;
GRANT SELECT ON public.seller_order_fulfillments_view TO authenticated;

-- Seller fulfillment RPCs must never be callable anonymously.
REVOKE EXECUTE ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.get_seller_fulfillment_summary() FROM PUBLIC, anon;
