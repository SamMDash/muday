CREATE OR REPLACE FUNCTION public.get_admin_operational_metrics()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, extensions
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Administrator access required.' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'generated_at', now(),
    'platform', jsonb_build_object(
      'total_users', (SELECT count(*) FROM public.profiles),
      'new_users_24h', (SELECT count(*) FROM public.profiles WHERE created_at >= now() - interval '24 hours'),
      'total_sellers', (SELECT count(*) FROM public.seller_profiles),
      'pending_sellers', (SELECT count(*) FROM public.seller_profiles WHERE lower(coalesce(approval_status,'')) IN ('pending','submitted','under_review')),
      'approved_sellers', (SELECT count(*) FROM public.seller_profiles WHERE lower(coalesce(approval_status,'')) = 'approved'),
      'total_products', (SELECT count(*) FROM public.products),
      'pending_products', (SELECT count(*) FROM public.products WHERE lower(coalesce(status,'')) IN ('pending','submitted','under_review')),
      'approved_products', (SELECT count(*) FROM public.products WHERE lower(coalesce(status,'')) = 'approved'),
      'total_orders', (SELECT count(*) FROM public.orders),
      'orders_24h', (SELECT count(*) FROM public.orders WHERE created_at >= now() - interval '24 hours'),
      'paid_etb_orders', (SELECT count(*) FROM public.orders WHERE is_paid IS TRUE AND upper(currency) = 'ETB' AND lower(coalesce(status,'')) NOT IN ('cancelled','refunded')),
      'paid_etb_revenue', (SELECT coalesce(sum(total_price),0) FROM public.orders WHERE is_paid IS TRUE AND upper(currency) = 'ETB' AND lower(coalesce(status,'')) NOT IN ('cancelled','refunded')),
      'open_content_reports', (SELECT count(*) FROM public.content_reports WHERE lower(coalesce(status,'pending')) NOT IN ('resolved','rejected','closed')),
      'crash_reports_24h', (SELECT count(*) FROM public.app_crash_logs WHERE "timestamp" >= now() - interval '24 hours'),
      'fatal_crash_reports_24h', (SELECT count(*) FROM public.app_crash_logs WHERE fatal IS TRUE AND "timestamp" >= now() - interval '24 hours'),
      'audit_events_24h', (SELECT count(*) FROM public.platform_audit_logs WHERE created_at >= now() - interval '24 hours')
    ),
    'database', jsonb_build_object(
      'database_size_bytes', pg_database_size(current_database()),
      'public_table_count', (SELECT count(*) FROM pg_stat_user_tables WHERE schemaname = 'public'),
      'public_live_rows_estimate', (SELECT coalesce(sum(n_live_tup),0)::bigint FROM pg_stat_user_tables WHERE schemaname = 'public'),
      'public_dead_rows_estimate', (SELECT coalesce(sum(n_dead_tup),0)::bigint FROM pg_stat_user_tables WHERE schemaname = 'public'),
      'public_seq_scans', (SELECT coalesce(sum(seq_scan),0)::bigint FROM pg_stat_user_tables WHERE schemaname = 'public'),
      'public_index_scans', (SELECT coalesce(sum(idx_scan),0)::bigint FROM pg_stat_user_tables WHERE schemaname = 'public')
    ),
    'query_performance', jsonb_build_object(
      'tracked_statements', (SELECT count(*) FROM extensions.pg_stat_statements),
      'total_calls', (SELECT coalesce(sum(calls),0)::bigint FROM extensions.pg_stat_statements),
      'total_execution_ms', (SELECT coalesce(round(sum(total_exec_time)::numeric,2),0) FROM extensions.pg_stat_statements),
      'statements_over_100ms_mean', (SELECT count(*) FROM extensions.pg_stat_statements WHERE mean_exec_time >= 100),
      'statements_over_1s_max', (SELECT count(*) FROM extensions.pg_stat_statements WHERE max_exec_time >= 1000)
    )
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_admin_operational_metrics() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_operational_metrics() TO authenticated;
