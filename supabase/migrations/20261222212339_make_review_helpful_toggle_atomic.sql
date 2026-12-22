-- Make the review helpful toggle atomic so concurrent taps cannot desynchronize
-- helpful_count from helpful_marked_by.
CREATE OR REPLACE FUNCTION public.increment_review_helpful_count(r_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_updated_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  UPDATE public.reviews
  SET helpful_count = CASE
        WHEN COALESCE(helpful_marked_by, ARRAY[]::uuid[]) @> ARRAY[v_user_id]
          THEN GREATEST(COALESCE(helpful_count, 0) - 1, 0)
        ELSE COALESCE(helpful_count, 0) + 1
      END,
      helpful_marked_by = CASE
        WHEN COALESCE(helpful_marked_by, ARRAY[]::uuid[]) @> ARRAY[v_user_id]
          THEN array_remove(COALESCE(helpful_marked_by, ARRAY[]::uuid[]), v_user_id)
        ELSE array_append(COALESCE(helpful_marked_by, ARRAY[]::uuid[]), v_user_id)
      END,
      updated_at = now()
  WHERE id = r_id
  RETURNING id INTO v_updated_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Review not found' USING ERRCODE = 'P0002';
  END IF;
END;
$function$;
