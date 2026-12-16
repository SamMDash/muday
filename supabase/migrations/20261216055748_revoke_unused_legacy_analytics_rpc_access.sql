-- These legacy analytics RPCs are not referenced by either application.
-- Keep them available only to trusted server-side tooling until replaced by
-- authoritative, currency-aware analytics endpoints.
REVOKE ALL ON FUNCTION public.get_business_dashboard_data(TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_business_dashboard_data(TEXT) TO service_role;
REVOKE ALL ON FUNCTION public.get_sales_trends(TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_sales_trends(TEXT) TO service_role;
REVOKE ALL ON FUNCTION public.get_top_selling_products(INTEGER) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_top_selling_products(INTEGER) TO service_role;
