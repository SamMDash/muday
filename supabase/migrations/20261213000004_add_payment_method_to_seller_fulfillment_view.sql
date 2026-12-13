-- Expose the parent order's payment method to the authenticated seller
-- fulfillment view so pending direct orders are not mislabeled as awaiting
-- gateway payment.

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
    p.display_name AS buyer_display_name,
    o.payment_method
FROM public.order_fulfillments f
JOIN public.orders o ON o.id = f.order_id
LEFT JOIN public.profiles p ON p.id = o.user_id;

REVOKE ALL ON public.seller_order_fulfillments_view FROM PUBLIC, anon;
GRANT SELECT ON public.seller_order_fulfillments_view TO authenticated;
