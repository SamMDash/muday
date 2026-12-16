ALTER TABLE public.content_reports
  ALTER COLUMN status SET DEFAULT 'pending_review',
  ALTER COLUMN status SET NOT NULL;

ALTER TABLE public.content_reports
  ADD CONSTRAINT content_reports_status_check
    CHECK (status IN ('pending_review','resolved','dismissed')),
  ADD CONSTRAINT content_reports_admin_notes_length_check
    CHECK (admin_notes IS NULL OR char_length(admin_notes) <= 5000);

CREATE INDEX IF NOT EXISTS idx_content_reports_status_created_at
  ON public.content_reports (status, created_at DESC);
