CREATE EXTENSION IF NOT EXISTS pg_cron;

ALTER TABLE public.device_push_deliveries
  ADD COLUMN IF NOT EXISTS retry_requested_at timestamptz;

CREATE INDEX IF NOT EXISTS idx_device_push_deliveries_retry
  ON public.device_push_deliveries(status, last_attempt_at, retry_requested_at, notification_id)
  WHERE status IN ('failed', 'sending') AND attempt_count < 5;

CREATE OR REPLACE FUNCTION public.dispatch_retryable_push_notifications()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_secret text;
  v_notification record;
  v_payload jsonb;
  v_updated integer;
  v_dispatched integer := 0;
BEGIN
  SELECT decrypted_secret
    INTO v_secret
  FROM vault.decrypted_secrets
  WHERE name = 'muday_push_dispatch_secret';

  IF v_secret IS NULL OR length(v_secret) < 32 THEN
    RAISE EXCEPTION 'Push dispatch Vault secret is unavailable';
  END IF;

  FOR v_notification IN
    SELECT n.id, n.user_id, n.title, n.body, n.type
    FROM public.device_push_deliveries AS d
    JOIN public.notifications AS n ON n.id = d.notification_id
    JOIN public.device_push_tokens AS t ON t.id = d.device_token_id
    WHERE n.created_at >= now() - interval '7 days'
      AND t.platform IN ('android', 'ios')
      AND t.app_identifier IN (
        'com.mudayshop.app',
        'com.mudayshop.app.debug',
        'com.hibir.zemen',
        'com.hibir.zemen.debug'
      )
      AND d.attempt_count < 5
      AND (
        d.retry_requested_at IS NULL
        OR d.retry_requested_at <= now() - interval '5 minutes'
      )
      AND (
        (
          d.status = 'failed'
          AND d.last_attempt_at <=
            now() - (
              interval '1 minute' * power(2, LEAST(d.attempt_count - 1, 4))
            )
        )
        OR (
          d.status = 'sending'
          AND d.last_attempt_at <= now() - interval '10 minutes'
        )
      )
    GROUP BY n.id, n.user_id, n.title, n.body, n.type
    ORDER BY min(n.created_at) ASC
    LIMIT 100
  LOOP
    UPDATE public.device_push_deliveries AS d
    SET retry_requested_at = now()
    WHERE d.notification_id = v_notification.id
      AND d.device_token_id IN (
        SELECT t.id
        FROM public.device_push_tokens AS t
        WHERE t.user_id = v_notification.user_id
          AND t.platform IN ('android', 'ios')
          AND t.app_identifier IN (
            'com.mudayshop.app',
            'com.mudayshop.app.debug',
            'com.hibir.zemen',
            'com.hibir.zemen.debug'
          )
      )
      AND d.attempt_count < 5
      AND (
        d.retry_requested_at IS NULL
        OR d.retry_requested_at <= now() - interval '5 minutes'
      )
      AND (
        (
          d.status = 'failed'
          AND d.last_attempt_at <=
            now() - (
              interval '1 minute' * power(2, LEAST(d.attempt_count - 1, 4))
            )
        )
        OR (
          d.status = 'sending'
          AND d.last_attempt_at <= now() - interval '10 minutes'
        )
      );

    GET DIAGNOSTICS v_updated = ROW_COUNT;
    IF v_updated = 0 THEN
      CONTINUE;
    END IF;

    v_payload := jsonb_build_object(
      'old_record', NULL,
      'record', jsonb_build_object(
        'id', v_notification.id,
        'user_id', v_notification.user_id,
        'title', v_notification.title,
        'body', v_notification.body,
        'type', v_notification.type
      ),
      'type', 'INSERT',
      'table', 'notifications',
      'schema', 'public'
    );

    PERFORM net.http_post(
      'https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification',
      v_payload,
      '{}'::jsonb,
      jsonb_build_object(
        'Content-Type', 'application/json',
        'x-push-dispatch-secret', v_secret
      ),
      5000
    );

    v_dispatched := v_dispatched + 1;
  END LOOP;

  RETURN v_dispatched;
END;
$function$;

REVOKE ALL ON FUNCTION public.dispatch_retryable_push_notifications() FROM PUBLIC, anon, authenticated, service_role;

DO $schedule$
DECLARE
  v_job_id bigint;
BEGIN
  SELECT jobid
    INTO v_job_id
  FROM cron.job
  WHERE jobname = 'muday-push-delivery-retry'
    AND database = current_database();

  IF v_job_id IS NOT NULL THEN
    PERFORM cron.unschedule(v_job_id);
  END IF;

  PERFORM cron.schedule(
    'muday-push-delivery-retry',
    '* * * * *',
    'SELECT public.dispatch_retryable_push_notifications();'
  );
END;
$schedule$;
