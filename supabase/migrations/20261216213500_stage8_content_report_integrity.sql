-- Stage 8: constrain content report input and prevent repeat reports.
-- Existing table is empty; constraints align with the Flutter report enums.
ALTER TABLE public.content_reports
  ADD CONSTRAINT content_reports_content_type_check
    CHECK (content_type IN ('product', 'chatMessage', 'user', 'seller', 'review')),
  ADD CONSTRAINT content_reports_reason_check
    CHECK (reason IN (
      'inappropriateContent',
      'harassmentOrAbuse',
      'spamOrScam',
      'counterfeitOrMisleading',
      'hateSpeech',
      'intellectualProperty',
      'other'
    )),
  ADD CONSTRAINT content_reports_target_id_nonempty_check
    CHECK (length(btrim(target_id)) > 0),
  ADD CONSTRAINT content_reports_details_length_check
    CHECK (details IS NULL OR char_length(details) <= 5000);

CREATE UNIQUE INDEX content_reports_reporter_target_type_uidx
  ON public.content_reports (reporter_id, target_id, content_type)
  WHERE reporter_id IS NOT NULL;
