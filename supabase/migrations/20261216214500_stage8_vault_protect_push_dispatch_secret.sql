-- Store push-dispatch authentication in Vault, not trigger arguments.
CREATE OR REPLACE FUNCTION public.dispatch_notification_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_secret text;
  v_request_id bigint;
  v_payload jsonb;
BEGIN
  SELECT decrypted_secret
    INTO v_secret
  FROM vault.decrypted_secrets
  WHERE name = 'muday_push_dispatch_secret';

  IF v_secret IS NULL OR length(v_secret) < 32 THEN
    RAISE EXCEPTION 'Push dispatch Vault secret is unavailable';
  END IF;

  v_payload := jsonb_build_object(
    'old_record', NULL,
    'record', NEW,
    'type', TG_OP,
    'table', TG_TABLE_NAME,
    'schema', TG_TABLE_SCHEMA
  );

  v_request_id := net.http_post(
    'https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification',
    v_payload,
    '{}'::jsonb,
    jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-dispatch-secret', v_secret
    ),
    5000
  );

  INSERT INTO supabase_functions.hooks (hook_table_id, hook_name, request_id)
  VALUES (TG_RELID, TG_NAME, v_request_id);

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.dispatch_notification_push() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.dispatch_notification_push() FROM anon, authenticated;

DROP TRIGGER IF EXISTS "send-push-notification" ON public.notifications;
CREATE TRIGGER "send-push-notification"
AFTER INSERT ON public.notifications
FOR EACH ROW
EXECUTE FUNCTION public.dispatch_notification_push();
