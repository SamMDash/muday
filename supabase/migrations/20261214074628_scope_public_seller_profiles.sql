-- Keep the public seller directory invoker-secured. The only data read from
-- profiles is a deliberately narrow projection for approved seller accounts.
CREATE OR REPLACE FUNCTION private.get_public_seller_profile_info(p_seller_id UUID)
RETURNS TABLE (
    id UUID,
    name TEXT,
    display_name TEXT,
    photo_url TEXT,
    role TEXT,
    created_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public, private
AS $function$
    SELECT
        p.id,
        p.name,
        p.display_name,
        p.photo_url,
        p.role,
        p.created_at
    FROM public.profiles p
    JOIN public.seller_profiles sp ON sp.id = p.id
    WHERE p.id = p_seller_id
      AND p.role = 'seller'
      AND sp.approval_status = 'approved';
$function$;

REVOKE ALL ON FUNCTION private.get_public_seller_profile_info(UUID) FROM PUBLIC;
GRANT USAGE ON SCHEMA private TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.get_public_seller_profile_info(UUID) TO anon, authenticated;

CREATE OR REPLACE VIEW public.public_profiles
WITH (security_barrier = true, security_invoker = true) AS
SELECT
    seller_info.id,
    seller_info.name,
    seller_info.display_name,
    seller_info.photo_url,
    seller_info.role,
    seller_info.created_at,
    sp.shop_name,
    sp.business_name,
    sp.business_category,
    sp.business_type,
    sp.business_description,
    sp.business_address,
    sp.established_year,
    sp.specialties,
    sp.business_images,
    sp.logo_url,
    sp.rating,
    sp.total_sales,
    sp.is_verified,
    sp.registration_type,
    sp.approval_status
FROM public.seller_profiles sp
JOIN LATERAL private.get_public_seller_profile_info(sp.id) seller_info ON true
WHERE sp.approval_status = 'approved';

REVOKE ALL ON public.public_profiles FROM PUBLIC;
GRANT SELECT ON public.public_profiles TO anon, authenticated;

COMMENT ON VIEW public.public_profiles IS
'Invoker-secured public projection of approved seller profiles. Private profile data is never selected; approved seller identity fields are supplied by a private, narrow SECURITY DEFINER helper.';
