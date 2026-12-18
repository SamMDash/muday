CREATE OR REPLACE FUNCTION public.admin_update_user_role(
  p_user_id uuid,
  p_role text,
  p_mark_verified boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_role text := lower(btrim(coalesce(p_role, '')));
  v_name text;
  v_display_name text;
  v_shop_name text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Administrator access required.' USING ERRCODE = '42501';
  END IF;
  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'A target user is required.' USING ERRCODE = '22023';
  END IF;
  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'You cannot change your own administrator role.' USING ERRCODE = '42501';
  END IF;
  IF v_role NOT IN ('buyer', 'seller', 'admin') THEN
    RAISE EXCEPTION 'Unsupported account role.' USING ERRCODE = '22023';
  END IF;
  SELECT name, display_name INTO v_name, v_display_name
  FROM public.profiles WHERE id = p_user_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'The target account does not exist.' USING ERRCODE = 'P0002';
  END IF;
  UPDATE public.profiles SET role = v_role WHERE id = p_user_id;
  IF v_role = 'seller' THEN
    v_shop_name := COALESCE(NULLIF(btrim(v_display_name), ''), NULLIF(btrim(v_name), ''), 'Unknown Shop');
    INSERT INTO public.seller_profiles (
      id, shop_name, business_name, is_verified, approval_status, registration_type
    )
    VALUES (
      p_user_id, v_shop_name, v_shop_name,
      COALESCE(p_mark_verified, true),
      CASE WHEN COALESCE(p_mark_verified, true) THEN 'approved' ELSE 'pending' END,
      'admin-promoted'
    )
    ON CONFLICT (id) DO UPDATE
    SET is_verified = COALESCE(p_mark_verified, true),
        approval_status = CASE WHEN COALESCE(p_mark_verified, true) THEN 'approved' ELSE 'pending' END,
        registration_type = 'admin-promoted',
        updated_at = now();
  END IF;
  RETURN jsonb_build_object(
    'success', true,
    'user_id', p_user_id,
    'role', v_role,
    'seller_profile_updated', v_role = 'seller'
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.admin_update_user_role(uuid, text, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_user_role(uuid, text, boolean) TO authenticated;
