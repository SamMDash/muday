CREATE OR REPLACE FUNCTION private.get_seller_fulfillment_shipping_address(p_order_id UUID)
RETURNS JSONB
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
    SELECT o.shipping_address
    FROM public.orders o
    WHERE o.id = p_order_id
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
$function$;

REVOKE ALL ON FUNCTION private.get_seller_fulfillment_shipping_address(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.get_seller_fulfillment_shipping_address(UUID) TO authenticated, service_role;

CREATE OR REPLACE VIEW public.seller_order_fulfillments_view
WITH (security_barrier = TRUE, security_invoker = TRUE)
AS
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
    order_meta.payment_method,
    private.get_seller_fulfillment_shipping_address(f.order_id) AS shipping_address
FROM public.order_fulfillments f
JOIN LATERAL private.get_seller_fulfillment_order_metadata(f.order_id) AS order_meta(
    order_created_at,
    order_status,
    is_paid,
    currency,
    buyer_name,
    buyer_display_name,
    payment_method
) ON TRUE;