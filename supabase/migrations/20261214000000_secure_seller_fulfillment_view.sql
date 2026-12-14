-- Preserve invoker RLS on the public fulfillment view while retrieving only
-- the minimum parent-order metadata sellers need. Sellers must not gain SELECT
-- access to the full orders row (which contains other sellers' items/address).
CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION private.get_seller_fulfillment_order_metadata(p_order_id UUID)
RETURNS TABLE (
    order_created_at TIMESTAMPTZ,
    order_status TEXT,
    is_paid BOOLEAN,
    currency TEXT,
    buyer_name TEXT,
    buyer_display_name TEXT,
    payment_method TEXT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public, private
AS $$
    SELECT
        o.created_at,
        o.status,
        o.is_paid,
        o.currency,
        p.name,
        p.display_name,
        o.payment_method
    FROM public.orders o
    LEFT JOIN public.profiles p ON p.id = o.user_id
    WHERE
        o.id = p_order_id
        AND auth.uid() IS NOT NULL
        AND (
            o.user_id = auth.uid()
            OR EXISTS (
                SELECT 1
                FROM public.order_fulfillments own_fulfillment
                WHERE own_fulfillment.order_id = o.id
                  AND own_fulfillment.seller_id = auth.uid()
            )
            OR public.is_admin(auth.uid())
        );
$$;

-- This helper is intentionally outside the exposed API schemas. Only the
-- invoker-secured public view calls it; it cannot be called by anonymous users.
REVOKE ALL ON FUNCTION private.get_seller_fulfillment_order_metadata(UUID) FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA private TO authenticated;
GRANT EXECUTE ON FUNCTION private.get_seller_fulfillment_order_metadata(UUID) TO authenticated;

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
    order_meta.order_created_at,
    order_meta.order_status,
    order_meta.is_paid,
    order_meta.currency,
    order_meta.buyer_name,
    order_meta.buyer_display_name,
    order_meta.payment_method
FROM public.order_fulfillments f
JOIN LATERAL private.get_seller_fulfillment_order_metadata(f.order_id) order_meta ON true;

REVOKE ALL ON public.seller_order_fulfillments_view FROM PUBLIC, anon;
GRANT SELECT ON public.seller_order_fulfillments_view TO authenticated;

COMMENT ON VIEW public.seller_order_fulfillments_view IS
'Invoker-secured seller/buyer fulfillment view. Parent-order metadata is returned by a private helper that checks the caller against the order buyer, fulfillment seller, or admin role; sellers never receive full parent order rows.';
