-- B7: allow administrators to inspect crash reports through RLS.
-- Client roles remain insert-only; no update or delete access is granted.
GRANT SELECT ON TABLE public.app_crash_logs TO authenticated;

DROP POLICY IF EXISTS "Admins can view crash reports" ON public.app_crash_logs;
CREATE POLICY "Admins can view crash reports"
  ON public.app_crash_logs
  FOR SELECT
  TO authenticated
  USING (public.is_admin((SELECT auth.uid())));

CREATE INDEX IF NOT EXISTS idx_app_crash_logs_timestamp_desc
  ON public.app_crash_logs ("timestamp" DESC);

CREATE INDEX IF NOT EXISTS idx_app_crash_logs_fatal_timestamp_desc
  ON public.app_crash_logs (fatal, "timestamp" DESC);

CREATE INDEX IF NOT EXISTS idx_app_crash_logs_platform_timestamp_desc
  ON public.app_crash_logs (platform, "timestamp" DESC);
