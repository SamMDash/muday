CREATE OR REPLACE FUNCTION public.get_admin_marketplace_analytics(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_days integer := CASE
    WHEN p_days IS NULL THEN 30
    WHEN p_days = 0 THEN 0
    ELSE LEAST(GREATEST(p_days, 1), 3650)
  END;
  v_cutoff timestamptz := CASE
    WHEN p_days = 0 THEN '-infinity'::timestamptz
    ELSE now() - make_interval(days => LEAST(GREATEST(COALESCE(p_days, 30), 1), 3650))
  END;
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Administrator access required.' USING ERRCODE = '42501';
  END IF;
  SELECT jsonb_build_object(
    'generated_at', now(),
    'period_days', v_days,
    'orders_in_period', (SELECT count(*) FROM public.orders WHERE created_at >= v_cutoff),
    'new_users', (SELECT count(*) FROM public.profiles WHERE created_at >= v_cutoff),
    'verified_sellers', (
      SELECT count(*) FROM public.seller_profiles
      WHERE lower(coalesce(approval_status, '')) = 'approved' OR is_verified IS TRUE
    ),
    'products', jsonb_build_object(
      'total', (SELECT count(*) FROM public.products),
      'in_stock', (SELECT count(*) FROM public.products WHERE coalesce(count_in_stock, 0) > 5),
      'low_stock', (SELECT count(*) FROM public.products WHERE coalesce(count_in_stock, 0) BETWEEN 1 AND 5),
      'out_of_stock', (SELECT count(*) FROM public.products WHERE coalesce(count_in_stock, 0) <= 0)
    ),
    'users', (
      SELECT jsonb_build_object(
        'total', count(*),
        'buyers', count(*) FILTER (WHERE lower(coalesce(role, 'buyer')) = 'buyer'),
        'sellers', count(*) FILTER (WHERE lower(coalesce(role, '')) = 'seller'),
        'admins', count(*) FILTER (WHERE lower(coalesce(role, '')) IN ('admin', 'superadmin'))
      ) FROM public.profiles
    ),
    'order_value_by_currency', coalesce((
      SELECT jsonb_object_agg(currency, amount)
      FROM (
        SELECT upper(coalesce(currency, 'ETB')) AS currency,
               sum(coalesce(total_price, 0)) AS amount
        FROM public.orders WHERE created_at >= v_cutoff
        GROUP BY upper(coalesce(currency, 'ETB'))
      ) totals
    ), '{}'::jsonb),
    'payment_methods', coalesce((
      SELECT jsonb_agg(jsonb_build_object('method', method, 'count', method_count) ORDER BY method_count DESC)
      FROM (
        SELECT coalesce(nullif(btrim(payment_method), ''), 'Other') AS method,
               count(*) AS method_count
        FROM public.orders WHERE created_at >= v_cutoff
        GROUP BY coalesce(nullif(btrim(payment_method), ''), 'Other')
      ) methods
    ), '[]'::jsonb),
    'daily_orders', coalesce((
      WITH days AS (
        SELECT generate_series(current_date - 13, current_date, interval '1 day')::date AS day
      ),
      counts AS (
        SELECT created_at::date AS day, count(*) AS order_count
        FROM public.orders
        WHERE created_at >= current_date - 13 AND created_at < current_date + 1
        GROUP BY created_at::date
      )
      SELECT jsonb_agg(
        jsonb_build_object('date', days.day, 'count', coalesce(counts.order_count, 0))
        ORDER BY days.day
      )
      FROM days LEFT JOIN counts USING (day)
    ), '[]'::jsonb),
    'recent_orders', coalesce((
      SELECT jsonb_agg(row_data ORDER BY created_at DESC)
      FROM (
        SELECT jsonb_build_object(
          'id', id, 'created_at', created_at, 'total_price', total_price,
          'currency', upper(coalesce(currency, 'ETB')), 'status', status,
          'payment_method', payment_method
        ) AS row_data, created_at
        FROM public.orders
        WHERE created_at >= v_cutoff
        ORDER BY created_at DESC
        LIMIT 8
      ) recent
    ), '[]'::jsonb),
    'low_stock_products', coalesce((
      SELECT jsonb_agg(row_data ORDER BY stock ASC, name ASC)
      FROM (
        SELECT jsonb_build_object(
          'id', id, 'name', name, 'category', coalesce(category, 'Other'),
          'stock', count_in_stock
        ) AS row_data, count_in_stock AS stock, name
        FROM public.products
        WHERE count_in_stock BETWEEN 1 AND 5
        ORDER BY count_in_stock ASC, name ASC
        LIMIT 6
      ) low_stock
    ), '[]'::jsonb),
    'inventory_value_by_currency', coalesce((
      SELECT jsonb_object_agg(currency, inventory_value)
      FROM (
        SELECT upper(coalesce(currency, 'ETB')) AS currency,
               sum(coalesce(count_in_stock, 0) * coalesce(price, 0)) AS inventory_value
        FROM public.products
        GROUP BY upper(coalesce(currency, 'ETB'))
      ) inventory
    ), '{}'::jsonb)
  ) INTO v_result;
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.get_admin_marketplace_analytics(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_marketplace_analytics(integer) TO authenticated;
