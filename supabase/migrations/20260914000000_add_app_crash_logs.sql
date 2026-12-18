-- Stores client-side diagnostic reports. Reports are intentionally write-only
-- for public API roles; administrators should inspect them through the database.
CREATE TABLE IF NOT EXISTS public.app_crash_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
    error TEXT NOT NULL,
    reason TEXT NOT NULL,
    fatal BOOLEAN NOT NULL DEFAULT FALSE,
    stack_trace TEXT,
    app_version TEXT,
    platform TEXT,
    breadcrumbs JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT app_crash_logs_breadcrumbs_is_array
        CHECK (jsonb_typeof(breadcrumbs) = 'array')
);

ALTER TABLE public.app_crash_logs ENABLE ROW LEVEL SECURITY;

GRANT INSERT ON TABLE public.app_crash_logs TO anon, authenticated;

DROP POLICY IF EXISTS "Clients can submit crash reports" ON public.app_crash_logs;

CREATE POLICY "Clients can submit crash reports"
    ON public.app_crash_logs
    FOR INSERT
    TO anon, authenticated
    WITH CHECK (true);
