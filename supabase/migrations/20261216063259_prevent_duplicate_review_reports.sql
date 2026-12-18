CREATE TABLE public.review_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    review_id UUID NOT NULL REFERENCES public.reviews(id) ON DELETE CASCADE,
    reporter_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    reason TEXT NOT NULL CHECK (char_length(reason) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT review_reports_one_per_user UNIQUE (review_id, reporter_id)
);

ALTER TABLE public.review_reports ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.review_reports FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.review_reports TO service_role;

CREATE OR REPLACE FUNCTION public.report_review(r_id UUID, reason TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
    v_reporter UUID := auth.uid();
    v_review_owner UUID;
    v_inserted INTEGER;
    v_reason TEXT := left(trim(COALESCE(reason, '')), 2000);
BEGIN
    IF v_reporter IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF char_length(v_reason) = 0 THEN
        RAISE EXCEPTION 'A report reason is required';
    END IF;

    SELECT user_id
    INTO v_review_owner
    FROM public.reviews
    WHERE id = r_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found';
    END IF;

    IF v_review_owner = v_reporter THEN
        RAISE EXCEPTION 'You cannot report your own review';
    END IF;

    INSERT INTO public.review_reports(review_id, reporter_id, reason)
    VALUES (r_id, v_reporter, v_reason)
    ON CONFLICT (review_id, reporter_id) DO NOTHING;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    IF v_inserted = 0 THEN
        RETURN;
    END IF;

    UPDATE public.reviews
    SET reports_count = reports_count + 1,
        report_reasons = CASE
            WHEN cardinality(COALESCE(report_reasons, ARRAY[]::TEXT[])) < 50
                THEN array_append(COALESCE(report_reasons, ARRAY[]::TEXT[]), v_reason)
            ELSE report_reasons
        END,
        updated_at = NOW()
    WHERE id = r_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.report_review(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.report_review(UUID, TEXT) TO authenticated;