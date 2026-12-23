-- A user's cart is a single JSONB snapshot. The client reads it with maybeSingle()
-- and offline snapshot sync uses user_id as its idempotent conflict target.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.carts
    GROUP BY user_id
    HAVING count(*) > 1
  ) THEN
    RAISE EXCEPTION
      'Cannot enforce one cart per user: duplicate public.carts.user_id rows exist';
  END IF;
END;
$$;

CREATE UNIQUE INDEX IF NOT EXISTS carts_user_id_key
  ON public.carts (user_id);
