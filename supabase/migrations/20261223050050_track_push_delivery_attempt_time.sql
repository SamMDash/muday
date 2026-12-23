ALTER TABLE public.device_push_deliveries
  ADD COLUMN IF NOT EXISTS last_attempt_at timestamptz;

UPDATE public.device_push_deliveries
SET last_attempt_at = created_at
WHERE last_attempt_at IS NULL;

ALTER TABLE public.device_push_deliveries
  ALTER COLUMN last_attempt_at SET DEFAULT now(),
  ALTER COLUMN last_attempt_at SET NOT NULL;

CREATE OR REPLACE FUNCTION public.claim_push_delivery(
  p_notification_id uuid,
  p_device_token_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  claimed_id uuid;
BEGIN
  INSERT INTO public.device_push_deliveries (
    notification_id, device_token_id, status, attempt_count, last_attempt_at
  ) VALUES (
    p_notification_id, p_device_token_id, 'sending', 1, now()
  )
  ON CONFLICT (notification_id, device_token_id) DO UPDATE
    SET status = 'sending',
        attempt_count = public.device_push_deliveries.attempt_count + 1,
        last_error = NULL,
        last_attempt_at = now()
    WHERE public.device_push_deliveries.attempt_count < 5
      AND (
        (
          public.device_push_deliveries.status = 'failed'
          AND public.device_push_deliveries.last_attempt_at <=
            now() - (
              interval '1 minute' *
              power(2, LEAST(public.device_push_deliveries.attempt_count - 1, 4))
            )
        )
        OR (
          public.device_push_deliveries.status = 'sending'
          AND public.device_push_deliveries.last_attempt_at <= now() - interval '10 minutes'
        )
      )
  RETURNING id INTO claimed_id;

  RETURN claimed_id IS NOT NULL;
END;
$function$;
