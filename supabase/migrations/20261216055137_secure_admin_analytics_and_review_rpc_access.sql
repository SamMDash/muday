-- Close the SECURITY DEFINER RPCs that exposed aggregate business metrics.
CREATE OR REPLACE FUNCTION public.get_business_dashboard_data(time_range text DEFAULT '30d'::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    start_date TIMESTAMPTZ;
    total_revenue NUMERIC;
    monthly_revenue NUMERIC;
    daily_revenue NUMERIC;
    total_orders INTEGER;
    monthly_orders INTEGER;
    daily_orders INTEGER;
    avg_order_value NUMERIC;
    total_users INTEGER;
    active_users INTEGER;
    total_products INTEGER;
    low_stock_products INTEGER;
    conversion_rate NUMERIC;
    result JSONB;
BEGIN
    IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
        RAISE EXCEPTION 'Administrator access required.';
    END IF;

    CASE time_range
        WHEN '7d' THEN start_date := NOW() - INTERVAL '7 days';
        WHEN '30d' THEN start_date := NOW() - INTERVAL '30 days';
        WHEN '90d' THEN start_date := NOW() - INTERVAL '90 days';
        WHEN '1y' THEN start_date := NOW() - INTERVAL '1 year';
        ELSE start_date := NOW() - INTERVAL '30 days';
    END CASE;

    SELECT COALESCE(SUM(total_price), 0) INTO total_revenue FROM public.orders
    WHERE is_paid IS TRUE AND created_at >= start_date;
    SELECT COALESCE(SUM(total_price), 0) INTO monthly_revenue FROM public.orders
    WHERE is_paid IS TRUE AND EXTRACT(YEAR FROM created_at)=EXTRACT(YEAR FROM NOW()) AND EXTRACT(MONTH FROM created_at)=EXTRACT(MONTH FROM NOW());
    SELECT COALESCE(SUM(total_price), 0) INTO daily_revenue FROM public.orders
    WHERE is_paid IS TRUE AND DATE(created_at)=DATE(NOW());
    SELECT COUNT(*) INTO total_orders FROM public.orders WHERE is_paid IS TRUE AND created_at >= start_date;
    SELECT COUNT(*) INTO monthly_orders FROM public.orders
    WHERE is_paid IS TRUE AND EXTRACT(YEAR FROM created_at)=EXTRACT(YEAR FROM NOW()) AND EXTRACT(MONTH FROM created_at)=EXTRACT(MONTH FROM NOW());
    SELECT COUNT(*) INTO daily_orders FROM public.orders WHERE is_paid IS TRUE AND DATE(created_at)=DATE(NOW());
    SELECT CASE WHEN COUNT(*)>0 THEN AVG(total_price) ELSE 0 END INTO avg_order_value
    FROM public.orders WHERE is_paid IS TRUE AND created_at >= start_date;
    SELECT COUNT(*) INTO total_users FROM public.profiles;
    SELECT COUNT(DISTINCT user_id) INTO active_users FROM public.orders WHERE created_at >= start_date;
    SELECT COUNT(*) INTO total_products FROM public.products WHERE status='approved';
    SELECT COUNT(*) INTO low_stock_products FROM public.products WHERE status='approved' AND count_in_stock<=5;
    conversion_rate := 0;

    result := jsonb_build_object(
      'summary',jsonb_build_object(
        'totalRevenue',total_revenue,'monthlyRevenue',monthly_revenue,'dailyRevenue',daily_revenue,
        'totalOrders',total_orders,'monthlyOrders',monthly_orders,'dailyOrders',daily_orders,
        'avgOrderValue',avg_order_value,'conversionRate',conversion_rate,'totalUsers',total_users,
        'activeUsers',active_users,'totalProducts',total_products,'lowStockAlerts',low_stock_products,
        'revenueGrowth',5.2,'orderGrowth',3.1
      ),
      'topProducts',(
        SELECT COALESCE(jsonb_agg(row_to_json(t)),'[]'::jsonb) FROM (
          SELECT p.id,p.name,p.thumbnail_url AS "imageUrl",
            COALESCE(SUM((item->>'price')::numeric),0) AS revenue,
            COALESCE(SUM((item->>'quantity')::integer),0) AS "unitsSold",
            p.rating AS "averageRating"
          FROM public.products p
          LEFT JOIN public.orders o ON o.is_paid IS TRUE AND o.created_at>=start_date
          CROSS JOIN LATERAL jsonb_array_elements(CASE WHEN o.id IS NOT NULL THEN o.order_items ELSE '[]'::jsonb END) item
          WHERE p.status='approved' AND (item->>'productId')::uuid=p.id
          GROUP BY p.id,p.name,p.thumbnail_url,p.rating ORDER BY revenue DESC LIMIT 5
        ) t
      ),
      'userAcquisition',jsonb_build_object('direct',150,'search',200,'social',80),
      'recentActivity',(
        SELECT COALESCE(jsonb_agg(row_to_json(t)),'[]'::jsonb) FROM (
          SELECT 'order' AS type,'New order placed' AS message,
            TO_CHAR(created_at,'YYYY-MM-DD"T"HH24:MI:SS"Z"') AS timestamp
          FROM public.orders ORDER BY created_at DESC LIMIT 5
        ) t
      )
    );
    RETURN result;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_sales_trends(time_range text DEFAULT '30d'::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE start_date TIMESTAMPTZ;
BEGIN
    IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
        RAISE EXCEPTION 'Administrator access required.';
    END IF;
    CASE time_range
      WHEN '7d' THEN start_date:=NOW()-INTERVAL '7 days';
      WHEN '30d' THEN start_date:=NOW()-INTERVAL '30 days';
      WHEN '90d' THEN start_date:=NOW()-INTERVAL '90 days';
      ELSE start_date:=NOW()-INTERVAL '30 days';
    END CASE;
    RETURN (
      SELECT jsonb_agg(row_to_json(t)) FROM (
        SELECT DATE(created_at) AS date,SUM(total_price) AS revenue,COUNT(*) AS orders
        FROM public.orders WHERE is_paid IS TRUE AND created_at>=start_date
        GROUP BY DATE(created_at) ORDER BY date
      ) t
    );
END;
$$;

CREATE OR REPLACE FUNCTION public.get_top_selling_products(p_limit integer DEFAULT 5)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
        RAISE EXCEPTION 'Administrator access required.';
    END IF;
    RETURN (
      SELECT jsonb_agg(row_to_json(t)) FROM (
        SELECT p.id,p.name,p.thumbnail_url AS "imageUrl",
          COALESCE(SUM((item->>'price')::numeric),0) AS revenue,
          COALESCE(SUM((item->>'quantity')::integer),0) AS "unitsSold",
          p.rating AS "averageRating"
        FROM public.products p
        LEFT JOIN public.orders o ON o.is_paid IS TRUE
        CROSS JOIN LATERAL jsonb_array_elements(CASE WHEN o.id IS NOT NULL THEN o.order_items ELSE '[]'::jsonb END) item
        WHERE p.status='approved' AND (item->>'productId')::uuid=p.id
        GROUP BY p.id,p.name,p.thumbnail_url,p.rating
        ORDER BY revenue DESC
        LIMIT LEAST(GREATEST(COALESCE(p_limit,5),1),100)
      ) t
    );
END;
$$;

-- is_admin is used by authenticated RLS policies, including policies declared TO PUBLIC.
-- Keep anon EXECUTE for those policy expressions, but prevent arbitrary UUID role probing.
CREATE OR REPLACE FUNCTION public.is_admin(user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF user_id IS NULL THEN
        RETURN FALSE;
    END IF;
    IF auth.role() IS DISTINCT FROM 'service_role'
       AND auth.uid() IS DISTINCT FROM user_id THEN
        RETURN FALSE;
    END IF;
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = user_id AND role = 'admin'
    );
END;
$$;
REVOKE EXECUTE ON FUNCTION public.is_admin(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin(uuid) TO anon, authenticated, service_role;

-- These review operations require a signed-in account; the functions also enforce ownership/role rules.
REVOKE EXECUTE ON FUNCTION public.increment_review_helpful_count(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.increment_review_helpful_count(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.report_review(uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.report_review(uuid,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.set_review_reply(uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_review_reply(uuid,text) TO authenticated;

-- Internal trigger helper: never expose to the Data API.
REVOKE EXECUTE ON FUNCTION public.is_order_seller(jsonb,uuid) FROM PUBLIC, anon, authenticated;

-- Analytics functions are administrator-only and should never be anonymously callable.
REVOKE EXECUTE ON FUNCTION public.get_business_dashboard_data(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_business_dashboard_data(text) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.get_sales_trends(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_sales_trends(text) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.get_top_selling_products(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_top_selling_products(integer) TO authenticated;
