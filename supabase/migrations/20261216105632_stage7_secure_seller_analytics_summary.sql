CREATE OR REPLACE FUNCTION public.get_seller_fulfillment_summary()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  v_seller_id UUID := auth.uid();
  v_total_orders INTEGER := 0;
  v_total_packages INTEGER := 0;
  v_processing INTEGER := 0;
  v_shipped INTEGER := 0;
  v_delivered INTEGER := 0;
  v_cancelled INTEGER := 0;
  v_active_orders INTEGER := 0;
  v_pending_settlement INTEGER := 0;
  v_revenue_by_currency JSONB := '{}'::JSONB;
  v_etb_revenue NUMERIC := 0;
BEGIN
  IF v_seller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_seller_id AND role = 'seller'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.seller_profiles WHERE id = v_seller_id
  ) THEN
    RAISE EXCEPTION 'Seller account required.';
  END IF;

  SELECT
    COUNT(DISTINCT order_id),
    COUNT(*),
    COUNT(*) FILTER (WHERE status = 'processing'),
    COUNT(*) FILTER (WHERE status = 'shipped'),
    COUNT(*) FILTER (WHERE status = 'delivered'),
    COUNT(*) FILTER (WHERE status = 'cancelled'),
    COUNT(DISTINCT order_id) FILTER (WHERE status IN ('processing', 'shipped')),
    COUNT(*) FILTER (
      WHERE status IN ('processing', 'shipped', 'delivered')
        AND EXISTS (
          SELECT 1 FROM public.orders o
          WHERE o.id = order_fulfillments.order_id AND o.payment_method = 'direct'
        )
        AND NOT EXISTS (
          SELECT 1 FROM public.direct_settlement_confirmations d
          WHERE d.fulfillment_id = order_fulfillments.id
        )
    )
  INTO
    v_total_orders, v_total_packages, v_processing, v_shipped, v_delivered,
    v_cancelled, v_active_orders, v_pending_settlement
  FROM public.order_fulfillments
  WHERE seller_id = v_seller_id;

  SELECT COALESCE(jsonb_object_agg(currency, revenue), '{}'::JSONB)
  INTO v_revenue_by_currency
  FROM (
    SELECT
      UPPER(COALESCE(o.currency, 'ETB')) AS currency,
      SUM(CASE WHEN o.payment_method = 'direct' THEN d.amount ELSE f.subtotal END) AS revenue
    FROM public.order_fulfillments f
    JOIN public.orders o ON o.id = f.order_id
    LEFT JOIN public.direct_settlement_confirmations d ON d.fulfillment_id = f.id
    WHERE f.seller_id = v_seller_id
      AND f.status IN ('processing', 'shipped', 'delivered')
      AND (
        (o.payment_method = 'direct' AND d.id IS NOT NULL)
        OR (COALESCE(o.payment_method, '') <> 'direct' AND o.is_paid IS TRUE)
      )
    GROUP BY UPPER(COALESCE(o.currency, 'ETB'))
  ) revenue_rows;

  v_etb_revenue := COALESCE((v_revenue_by_currency ->> 'ETB')::NUMERIC, 0);

  RETURN jsonb_build_object(
    'total_orders', v_total_orders,
    'total_packages', v_total_packages,
    'active_orders', v_active_orders,
    'processing', v_processing,
    'shipped', v_shipped,
    'delivered', v_delivered,
    'cancelled', v_cancelled,
    'pending_settlement_count', v_pending_settlement,
    'total_revenue', v_etb_revenue,
    'revenue_by_currency', v_revenue_by_currency
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.get_seller_fulfillment_summary() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_seller_fulfillment_summary() TO authenticated;
