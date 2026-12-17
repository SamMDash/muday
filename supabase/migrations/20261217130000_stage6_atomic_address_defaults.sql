-- Stage 6 / M5: make address writes and default selection atomic per user.
-- The partial unique index is the final invariant; the RPCs serialize updates
-- per user and never clear a default outside the same database transaction.

CREATE UNIQUE INDEX IF NOT EXISTS addresses_one_default_per_user_uidx
  ON public.addresses (user_id)
  WHERE is_default IS TRUE;

CREATE OR REPLACE FUNCTION public.save_user_address(
  p_address_id uuid,
  p_address jsonb
)
RETURNS public.addresses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_address public.addresses;
  v_is_default boolean;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated.' USING ERRCODE = '28000';
  END IF;

  IF p_address IS NULL OR jsonb_typeof(p_address) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'Invalid address payload.' USING ERRCODE = '22023';
  END IF;

  v_is_default := COALESCE((p_address ->> 'is_default')::boolean, false);

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_user_id::text, 0)
  );

  IF p_address_id IS NULL THEN
    INSERT INTO public.addresses (
      user_id,
      full_name,
      phone_number,
      address_line1,
      address_line2,
      city,
      state,
      postal_code,
      country,
      is_default
    )
    VALUES (
      v_user_id,
      COALESCE(p_address ->> 'full_name', ''),
      COALESCE(p_address ->> 'phone_number', ''),
      COALESCE(p_address ->> 'address_line1', ''),
      p_address ->> 'address_line2',
      COALESCE(p_address ->> 'city', ''),
      COALESCE(p_address ->> 'state', ''),
      COALESCE(p_address ->> 'postal_code', ''),
      COALESCE(p_address ->> 'country', ''),
      false
    )
    RETURNING * INTO v_address;
  ELSE
    UPDATE public.addresses
    SET
      full_name = COALESCE(p_address ->> 'full_name', ''),
      phone_number = COALESCE(p_address ->> 'phone_number', ''),
      address_line1 = COALESCE(p_address ->> 'address_line1', ''),
      address_line2 = p_address ->> 'address_line2',
      city = COALESCE(p_address ->> 'city', ''),
      state = COALESCE(p_address ->> 'state', ''),
      postal_code = COALESCE(p_address ->> 'postal_code', ''),
      country = COALESCE(p_address ->> 'country', ''),
      is_default = false,
      updated_at = now()
    WHERE id = p_address_id
      AND user_id = v_user_id
    RETURNING * INTO v_address;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Address not found.' USING ERRCODE = 'P0002';
    END IF;
  END IF;

  IF v_is_default THEN
    UPDATE public.addresses
    SET is_default = false,
        updated_at = now()
    WHERE user_id = v_user_id
      AND id <> v_address.id
      AND is_default IS TRUE;

    UPDATE public.addresses
    SET is_default = true,
        updated_at = now()
    WHERE id = v_address.id
      AND user_id = v_user_id
    RETURNING * INTO v_address;
  END IF;

  RETURN v_address;
END;
$function$;

CREATE OR REPLACE FUNCTION public.set_user_default_address(
  p_address_id uuid
)
RETURNS public.addresses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_address public.addresses;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated.' USING ERRCODE = '28000';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_user_id::text, 0)
  );

  UPDATE public.addresses
  SET is_default = false,
      updated_at = now()
  WHERE user_id = v_user_id
    AND is_default IS TRUE;

  UPDATE public.addresses
  SET is_default = true,
      updated_at = now()
  WHERE id = p_address_id
    AND user_id = v_user_id
  RETURNING * INTO v_address;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Address not found.' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_address;
END;
$function$;

REVOKE ALL ON FUNCTION public.save_user_address(uuid, jsonb) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.set_user_default_address(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.save_user_address(uuid, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_user_default_address(uuid) TO authenticated;
