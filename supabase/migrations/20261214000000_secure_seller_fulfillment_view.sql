-- Keep seller fulfillment access scoped to each seller's own package rows,
-- while allowing buyers to track packages belonging to their own orders.
-- The view owner may read the joined order row, but the predicate below
-- reproduces the intended seller/buyer/admin boundary without exposing the
-- complete parent order or other sellers' line items.
CREATE OR REPLACE VIEW public.seller_order_fulfillments_view
WITH (security_barrier = true, security_invoker = false) AS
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
    p.display_name AS buyer_display_name,
    o.payment_method
FROM public.order_fulfillments f
JOIN public.orders o ON o.id = f.order_id
LEFT JOIN public.profiles p ON p.id = o.user_id
WHERE
    f.seller_id = auth.uid()
    OR o.user_id = auth.uid()
    OR public.is_admin(auth.uid())
    OR auth.role() = 'service_role';

REVOKE ALL ON public.seller_order_fulfillments_view FROM PUBLIC, anon;
GRANT SELECT ON public.seller_order_fulfillments_view TO authenticated;

COMMENT ON VIEW public.seller_order_fulfillments_view IS
'Returns only the authenticated seller own fulfillment packages, buyer-owned order packages, or admin-visible packages. Does not grant sellers direct access to parent order rows.';
