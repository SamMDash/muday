-- Harden the public schema against object shadowing by API roles and
-- align device-token registration with the current Muday application IDs.

REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.register_device_push_token(
  p_token text,
  p_platform text,
  p_app_identifier text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_token_id uuid;
  v_token text := btrim(COALESCE(p_token, ''));
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF length(v_token) < 20 OR length(v_token) > 4096 THEN
    RAISE EXCEPTION 'Invalid push token' USING ERRCODE = '22023';
  END IF;

  IF p_platform IS NULL OR p_platform NOT IN ('android', 'ios') THEN
    RAISE EXCEPTION 'Unsupported push platform' USING ERRCODE = '22023';
  END IF;

  IF p_app_identifier IS NULL OR p_app_identifier NOT IN (
    'com.mudayshop.app',
    'com.mudayshop.app.debug',
    'com.hibir.zemen',
    'com.hibir.zemen.debug'
  ) THEN
    RAISE EXCEPTION 'Unsupported application identifier' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.device_push_tokens (
    user_id, token, platform, app_identifier, updated_at, last_seen_at
  ) VALUES (
    v_user_id, v_token, p_platform, p_app_identifier, now(), now()
  )
  ON CONFLICT (token) DO UPDATE SET
    user_id = EXCLUDED.user_id,
    platform = EXCLUDED.platform,
    app_identifier = EXCLUDED.app_identifier,
    updated_at = now(),
    last_seen_at = now()
  RETURNING id INTO v_token_id;

  RETURN v_token_id;
END;
$function$;

-- Preserve the established least-privilege RPC grants.
REVOKE ALL ON FUNCTION public.register_device_push_token(text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_device_push_token(text, text, text) TO authenticated;
