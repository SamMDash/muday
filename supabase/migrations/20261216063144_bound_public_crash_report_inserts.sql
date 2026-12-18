ALTER TABLE public.app_crash_logs
  ADD CONSTRAINT app_crash_logs_error_length CHECK (char_length(error) BETWEEN 1 AND 5000),
  ADD CONSTRAINT app_crash_logs_reason_length CHECK (char_length(reason) BETWEEN 1 AND 2000),
  ADD CONSTRAINT app_crash_logs_stack_trace_length CHECK (stack_trace IS NULL OR char_length(stack_trace) <= 50000),
  ADD CONSTRAINT app_crash_logs_app_version_length CHECK (app_version IS NULL OR char_length(app_version) <= 100),
  ADD CONSTRAINT app_crash_logs_platform_length CHECK (platform IS NULL OR char_length(platform) <= 50),
  ADD CONSTRAINT app_crash_logs_breadcrumb_count CHECK (jsonb_array_length(breadcrumbs) <= 50),
  ADD CONSTRAINT app_crash_logs_breadcrumb_bytes CHECK (octet_length(breadcrumbs::text) <= 16000);

DROP POLICY IF EXISTS "Clients can submit crash reports" ON public.app_crash_logs;
CREATE POLICY "Clients can submit crash reports"
  ON public.app_crash_logs
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (
    char_length(error) BETWEEN 1 AND 5000
    AND char_length(reason) BETWEEN 1 AND 2000
    AND (stack_trace IS NULL OR char_length(stack_trace) <= 50000)
    AND (app_version IS NULL OR char_length(app_version) <= 100)
    AND (platform IS NULL OR char_length(platform) <= 50)
    AND jsonb_typeof(breadcrumbs) = 'array'
    AND jsonb_array_length(breadcrumbs) <= 50
    AND octet_length(breadcrumbs::text) <= 16000
    AND "timestamp" >= now() - INTERVAL '365 days'
    AND "timestamp" <= now() + INTERVAL '1 day'
  );