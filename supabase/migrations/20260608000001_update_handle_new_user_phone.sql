-- Update handle_new_user to include phone_number
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_role TEXT;
    raw_spec JSONB;
    raw_imgs JSONB;
    spec_arr TEXT[] := ARRAY[]::TEXT[];
    img_arr TEXT[] := ARRAY[]::TEXT[];
BEGIN
    user_role := COALESCE(NEW.raw_user_meta_data->>'role', 'buyer');

    -- Insert core profile
    INSERT INTO public.profiles (id, email, name, display_name, role, phone_number)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        user_role,
        COALESCE(NEW.raw_user_meta_data->>'phoneNumber', NEW.raw_user_meta_data->>'phone_number')
    );

    -- Initialize buyer_profile
    INSERT INTO public.buyer_profiles (id, registration_fee_paid)
    VALUES (NEW.id, false);

    -- Initialize seller_profile if the role is 'seller'
    IF user_role = 'seller' THEN
        raw_spec := NEW.raw_user_meta_data->'seller_profile'->'specialties';
        raw_imgs := NEW.raw_user_meta_data->'seller_profile'->'businessImages';
        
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
            website,
            social_media
        )
        VALUES (
            NEW.id,
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'shopName', NEW.raw_user_meta_data->'seller_profile'->>'businessName', NEW.raw_user_meta_data->>'display_name', NEW.raw_user_meta_data->>'name', 'Unknown Shop'),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'businessName', NEW.raw_user_meta_data->'seller_profile'->>'shopName', 'Unknown Business'),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'businessCategory', ''),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'businessType', 'Retail'),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'businessDescription', ''),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->'businessAddress', '{}'::jsonb),
            COALESCE((NEW.raw_user_meta_data->'seller_profile'->>'establishedYear')::integer, 2024),
            spec_arr,
            img_arr,
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->>'website', ''),
            COALESCE(NEW.raw_user_meta_data->'seller_profile'->'socialMedia', '{}'::jsonb)
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;
