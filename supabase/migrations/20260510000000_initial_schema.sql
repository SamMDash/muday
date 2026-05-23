-- Create profiles table
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    display_name TEXT,
    role TEXT NOT NULL DEFAULT 'buyer',
    photo_url TEXT,
    notification_preferences JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create seller_profiles table
CREATE TABLE IF NOT EXISTS public.seller_profiles (
    id UUID REFERENCES public.profiles(id) ON DELETE CASCADE PRIMARY KEY,
    shop_name TEXT NOT NULL,
    business_name TEXT NOT NULL,
    logo_url TEXT,
    rating DECIMAL(3,2) DEFAULT 0.0,
    total_sales INTEGER DEFAULT 0,
    business_category TEXT,
    is_verified BOOLEAN DEFAULT FALSE,
    business_images TEXT[] DEFAULT '{}',
    registration_type TEXT DEFAULT 'self-registered',
    approval_status TEXT DEFAULT 'approved',
    specialties TEXT[] DEFAULT '{}',
    business_description TEXT,
    business_type TEXT DEFAULT 'Retail',
    business_address JSONB DEFAULT '{}'::jsonb,
    established_year INTEGER DEFAULT 2024,
    followers_count INTEGER DEFAULT 0,
    reports_count INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create buyer_profiles table
CREATE TABLE IF NOT EXISTS public.buyer_profiles (
    id UUID REFERENCES public.profiles(id) ON DELETE CASCADE PRIMARY KEY,
    registration_fee_paid BOOLEAN DEFAULT FALSE,
    registration_payment_method TEXT,
    registration_transaction_id TEXT,
    registration_paid_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS on Profiles and Extensions
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.buyer_profiles ENABLE ROW LEVEL SECURITY;

-- Helper function to check if a user is an admin without triggering recursion
CREATE OR REPLACE FUNCTION public.is_admin(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = user_id AND role = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Profiles Policies
CREATE POLICY "Users can view their own profile" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can view all profiles" ON public.profiles
    FOR SELECT USING (public.is_admin(auth.uid()));

CREATE POLICY "Admins can update any profile" ON public.profiles
    FOR UPDATE USING (public.is_admin(auth.uid()));

CREATE POLICY "Admins can delete any profile" ON public.profiles
    FOR DELETE USING (public.is_admin(auth.uid()));

-- Seller Profiles Policies
CREATE POLICY "Anyone can view seller profiles" ON public.seller_profiles
    FOR SELECT USING (TRUE);

CREATE POLICY "Sellers can update their own seller profiles" ON public.seller_profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can do everything with seller profiles" ON public.seller_profiles
    USING (public.is_admin(auth.uid()));

-- Buyer Profiles Policies
CREATE POLICY "Users can view their own buyer profile" ON public.buyer_profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own buyer profile" ON public.buyer_profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can do everything with buyer profiles" ON public.buyer_profiles
    USING (public.is_admin(auth.uid()));

-- Create products table
CREATE TABLE IF NOT EXISTS public.products (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    price DECIMAL(12,2) NOT NULL,
    currency TEXT DEFAULT 'ETB',
    category TEXT,
    brand TEXT,
    manufacturer TEXT,
    pricing_strategy TEXT DEFAULT 'fixed',
    section TEXT,
    material TEXT,
    style TEXT,
    occasion TEXT[],
    specifications TEXT[],
    care_instructions TEXT[],
    features TEXT[],
    images TEXT[],
    thumbnail_url TEXT,
    count_in_stock INTEGER DEFAULT 0,
    rating DECIMAL(3,2) DEFAULT 0,
    num_reviews INTEGER DEFAULT 0,
    tags TEXT[],
    discount DECIMAL(5,2),
    status TEXT DEFAULT 'pending',
    seller_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    rejection_reason TEXT,
    sku TEXT UNIQUE,
    slug TEXT UNIQUE,
    is_new_arrival BOOLEAN DEFAULT FALSE,
    is_bestseller BOOLEAN DEFAULT FALSE,
    is_on_sale BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Anyone can view approved products" ON public.products
    FOR SELECT USING (status = 'approved');

CREATE POLICY "Sellers can view their own products" ON public.products
    FOR SELECT USING (auth.uid() = seller_id);

CREATE POLICY "Sellers can insert their own products" ON public.products
    FOR INSERT WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Sellers can update their own products" ON public.products
    FOR UPDATE USING (auth.uid() = seller_id);

CREATE POLICY "Admins can do everything with products" ON public.products
    USING (public.is_admin(auth.uid()));

-- Create addresses table
CREATE TABLE IF NOT EXISTS public.addresses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    full_name TEXT NOT NULL,
    phone_number TEXT NOT NULL,
    address_line1 TEXT NOT NULL,
    address_line2 TEXT,
    city TEXT NOT NULL,
    state TEXT NOT NULL,
    postal_code TEXT NOT NULL,
    country TEXT NOT NULL,
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can manage their own addresses" ON public.addresses
    USING (auth.uid() = user_id);

-- Create payment_methods table
CREATE TABLE IF NOT EXISTS public.payment_methods (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    type TEXT NOT NULL,
    cardholder_name TEXT NOT NULL,
    card_number TEXT NOT NULL,
    expiry_month TEXT,
    expiry_year TEXT,
    card_brand TEXT,
    bank_name TEXT,
    account_number TEXT,
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.payment_methods ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can manage their own payment methods" ON public.payment_methods
    USING (auth.uid() = user_id);

-- Create carts table
CREATE TABLE IF NOT EXISTS public.carts (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    cart_items JSONB DEFAULT '[]'::JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.carts ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can manage their own carts" ON public.carts
    USING (auth.uid() = user_id);

-- Create orders table
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    order_items JSONB NOT NULL,
    payment_method TEXT NOT NULL,
    payment_result JSONB,
    tax_price DECIMAL(12,2) DEFAULT 0,
    total_price DECIMAL(12,2) NOT NULL,
    is_paid BOOLEAN DEFAULT FALSE,
    paid_at TIMESTAMPTZ,
    is_delivered BOOLEAN DEFAULT FALSE,
    delivered_at TIMESTAMPTZ,
    status TEXT DEFAULT 'pending',
    tracking_number TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can view their own orders" ON public.orders
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own orders" ON public.orders
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Create chat_messages table
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    product_id UUID REFERENCES public.products(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    receiver_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    message TEXT NOT NULL,
    type TEXT DEFAULT 'text',
    product_snapshot JSONB,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Users can manage their own messages" ON public.chat_messages
    USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

-- Create discounts (coupons) table
CREATE TABLE IF NOT EXISTS public.discounts (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    code TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    type TEXT NOT NULL,
    value DECIMAL(12,2) NOT NULL,
    minimum_order_value DECIMAL(12,2),
    maximum_discount DECIMAL(12,2),
    valid_from TIMESTAMPTZ,
    valid_until TIMESTAMPTZ,
    usage_limit INTEGER,
    usage_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    applicable_categories TEXT[],
    applicable_products UUID[],
    excluded_products UUID[],
    is_first_time_only BOOLEAN DEFAULT FALSE,
    is_public BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.discounts ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Anyone can view active public discounts" ON public.discounts
    FOR SELECT USING (is_active = TRUE AND is_public = TRUE);

-- Create attribute_definitions table
CREATE TABLE IF NOT EXISTS public.attribute_definitions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL,
    category TEXT NOT NULL,
    is_required BOOLEAN DEFAULT FALSE,
    allow_multi_select BOOLEAN DEFAULT TRUE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create attribute_values table
CREATE TABLE IF NOT EXISTS public.attribute_values (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    attribute_definition_id UUID REFERENCES public.attribute_definitions(id) ON DELETE CASCADE NOT NULL,
    value TEXT NOT NULL,
    display_name TEXT NOT NULL,
    hex_code TEXT,
    image_url TEXT,
    metadata JSONB,
    sort_order INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS for attributes
ALTER TABLE public.attribute_definitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attribute_values ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view active attributes" ON public.attribute_definitions
    FOR SELECT USING (is_active = TRUE);

CREATE POLICY "Anyone can view active attribute values" ON public.attribute_values
    FOR SELECT USING (is_active = TRUE);

-- Functions and Triggers

-- Function to handle new user registration from auth.users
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
    INSERT INTO public.profiles (id, email, name, display_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', SPLIT_PART(NEW.email, '@', 1)),
        user_role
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
            business_images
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
            img_arr
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Trigger for new user
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at triggers to all tables
CREATE TRIGGER set_updated_at_profiles BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_seller_profiles BEFORE UPDATE ON public.seller_profiles FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_buyer_profiles BEFORE UPDATE ON public.buyer_profiles FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_products BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_addresses BEFORE UPDATE ON public.addresses FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_payment_methods BEFORE UPDATE ON public.payment_methods FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_carts BEFORE UPDATE ON public.carts FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_orders BEFORE UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_discounts BEFORE UPDATE ON public.discounts FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_attribute_definitions BEFORE UPDATE ON public.attribute_definitions FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER set_updated_at_attribute_values BEFORE UPDATE ON public.attribute_values FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
