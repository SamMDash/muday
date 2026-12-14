-- Persist the seller logo URL collected during web/mobile self-service signup.
-- Gallery photos continue to be stored in seller_profiles.business_images.
-- Preserve the live hardened signup semantics: only buyer/seller roles are accepted,
-- and self-registered sellers are always pending and unverified.
ALTER TABLE public.seller_profiles
    ADD COLUMN IF NOT EXISTS logo_url TEXT;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $function$
DECLARE
    user_role TEXT;
    seller_metadata JSONB;
    raw_spec JSONB;
    raw_imgs JSONB;
    spec_arr TEXT[] := ARRAY[]::TEXT[];
    img_arr TEXT[] := ARRAY[]::TEXT[];
BEGIN
    -- Preserve role allowlisting from the live security-hardened function.
    user_role := COALESCE(NEW.raw_user_meta_data->>'role', 'buyer');
    IF user_role NOT IN ('buyer', 'seller') THEN
        user_role := 'buyer';
    END IF;

    seller_metadata := COALESCE(NEW.raw_user_meta_data->'seller_profile', '{}'::jsonb);

    INSERT INTO public.profiles (id, email, name, display_name, role, phone_number)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        user_role,
        COALESCE(NEW.raw_user_meta_data->>'phoneNumber', NEW.raw_user_meta_data->>'phone_number')
    );

    -- Buyers start with unpaid fee.
    INSERT INTO public.buyer_profiles (id, registration_fee_paid)
    VALUES (NEW.id, false);

    IF user_role = 'seller' THEN
        raw_spec := seller_metadata->'specialties';
        raw_imgs := seller_metadata->'businessImages';

        IF raw_spec IS NOT NULL AND jsonb_typeof(raw_spec) = 'array' THEN
            SELECT ARRAY(SELECT jsonb_array_elements_text(raw_spec)) INTO spec_arr;
        END IF;

        IF raw_imgs IS NOT NULL AND jsonb_typeof(raw_imgs) = 'array' THEN
            SELECT ARRAY(SELECT jsonb_array_elements_text(raw_imgs)) INTO img_arr;
        END IF;

        INSERT INTO public.seller_profiles (
            id,
            shop_name,
            business_name,
            business_category,
            business_type,
            business_description,
            business_address,
            established_year,
            specialties,
            business_images,
            logo_url,
            website,
            social_media,
            registration_type,
            approval_status,
            is_verified
        )
        VALUES (
            NEW.id,
            COALESCE(seller_metadata->>'shopName', seller_metadata->>'businessName', NEW.raw_user_meta_data->>'name', 'Unknown Shop'),
            COALESCE(seller_metadata->>'businessName', seller_metadata->>'shopName', 'Unknown Business'),
            COALESCE(seller_metadata->>'businessCategory', ''),
            COALESCE(seller_metadata->>'businessType', 'Retail'),
            COALESCE(seller_metadata->>'businessDescription', ''),
            COALESCE(seller_metadata->'businessAddress', '{}'::jsonb),
            COALESCE((seller_metadata->>'establishedYear')::integer, 2024),
            spec_arr,
            img_arr,
            NULLIF(seller_metadata->>'logoUrl', ''),
            COALESCE(seller_metadata->>'website', ''),
            COALESCE(seller_metadata->'socialMedia', '{}'::jsonb),
            'self-registered',
            'pending',
            false
        );
    END IF;

    RETURN NEW;
END;
$function$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- The trigger invokes this function; clients must not be able to call it as RPC.
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
