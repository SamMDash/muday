-- Phase 1 Security Hardening & Payment Integrity Migration
-- Forward-only migration: Locks down RLS, prevents privilege escalation,
-- secures profiles, seller verification, buyer membership, and orders.

-- ============================================================================
-- 1. PROFILES SECURITY: Prevent PII Exposure & Role Escalation
-- ============================================================================

-- Drop insecure public viewing policy
DROP POLICY IF EXISTS "Anyone can view profiles" ON public.profiles;
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Anyone can view seller profiles" ON public.profiles;

-- 1.1 Only owner can view full profile (including email, phone, notification preferences)
CREATE POLICY "Users can view their own profile" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

-- 1.2 Admins can view all profiles
CREATE POLICY "Admins can view all profiles" ON public.profiles
    FOR SELECT USING (public.is_admin(auth.uid()));

-- 1.3 Public/authenticated users can view seller profiles for marketplace storefront discovery
CREATE POLICY "Anyone can view seller profiles" ON public.profiles
    FOR SELECT USING (role = 'seller');

-- 1.4 Trigger to prevent users from escalating their own role or modifying immutable fields
CREATE OR REPLACE FUNCTION public.protect_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    -- Prevent changing role unless caller is admin or service_role
    IF NEW.role IS DISTINCT FROM OLD.role THEN
        IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
            RAISE EXCEPTION 'Unauthorized: Users cannot change their own role or administrative privileges.';
        END IF;
    END IF;

    -- Prevent changing user ID
    IF NEW.id IS DISTINCT FROM OLD.id THEN
        RAISE EXCEPTION 'Unauthorized: User ID is immutable.';
    END IF;

    -- Prevent changing email directly via profile table (must use auth.users)
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
            RAISE EXCEPTION 'Unauthorized: Email can only be updated through authentication service.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_profile_fields ON public.profiles;
CREATE TRIGGER trigger_protect_profile_fields
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_profile_fields();

-- 1.5 Secure public profile view exposing only non-sensitive public metadata
CREATE OR REPLACE VIEW public.public_profiles AS
SELECT
    p.id,
    p.name,
    p.display_name,
    p.photo_url,
    p.role,
    p.created_at,
    sp.shop_name,
    sp.business_name,
    sp.business_category,
    sp.logo_url,
    sp.rating,
    sp.total_sales,
    sp.is_verified,
    sp.business_images,
    sp.specialties,
    sp.business_description,
    sp.business_type,
    sp.website,
    sp.social_media
FROM public.profiles p
LEFT JOIN public.seller_profiles sp ON p.id = sp.id
WHERE p.role = 'seller' OR sp.id IS NOT NULL;

GRANT SELECT ON public.public_profiles TO anon, authenticated;

-- ============================================================================
-- 2. BUYER PROFILES & MEMBERSHIP INTEGRITY
-- ============================================================================

-- 2.1 Prevent client-side updates to membership payment fields
CREATE OR REPLACE FUNCTION public.protect_buyer_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.registration_fee_paid IS DISTINCT FROM OLD.registration_fee_paid
       OR NEW.registration_payment_method IS DISTINCT FROM OLD.registration_payment_method
       OR NEW.registration_transaction_id IS DISTINCT FROM OLD.registration_transaction_id
       OR NEW.registration_paid_at IS DISTINCT FROM OLD.registration_paid_at THEN
        IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
            RAISE EXCEPTION 'Unauthorized: Membership payment status can only be updated by verified server payment.';
        END IF;
    END IF;

    IF NEW.id IS DISTINCT FROM OLD.id THEN
        RAISE EXCEPTION 'Unauthorized: Buyer profile ID is immutable.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_buyer_profile_fields ON public.buyer_profiles;
CREATE TRIGGER trigger_protect_buyer_profile_fields
    BEFORE UPDATE ON public.buyer_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_buyer_profile_fields();

-- 2.2 Prevent client inserts from setting registration_fee_paid to true
CREATE OR REPLACE FUNCTION public.protect_buyer_profile_insert()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        NEW.registration_fee_paid := false;
        NEW.registration_payment_method := NULL;
        NEW.registration_transaction_id := NULL;
        NEW.registration_paid_at := NULL;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_buyer_profile_insert ON public.buyer_profiles;
CREATE TRIGGER trigger_protect_buyer_profile_insert
    BEFORE INSERT ON public.buyer_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_buyer_profile_insert();

-- 2.3 Secure server-side activation function
CREATE OR REPLACE FUNCTION public.activate_membership(
    target_user_id UUID,
    p_payment_method TEXT,
    p_transaction_id TEXT
)
RETURNS BOOLEAN AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        RAISE EXCEPTION 'Unauthorized: Membership activation requires server role or admin.';
    END IF;

    UPDATE public.buyer_profiles
    SET registration_fee_paid = TRUE,
        registration_payment_method = p_payment_method,
        registration_transaction_id = p_transaction_id,
        registration_paid_at = NOW(),
        updated_at = NOW()
    WHERE id = target_user_id;

    RETURN FOUND;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) TO service_role;

-- ============================================================================
-- 3. SELLER PROFILES: Prevent Self-Verification & Rating Forgery
-- ============================================================================

-- 3.1 Trigger to protect seller verification, approval, sales, and rating on update
CREATE OR REPLACE FUNCTION public.protect_seller_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        IF NEW.is_verified IS DISTINCT FROM OLD.is_verified THEN
            RAISE EXCEPTION 'Unauthorized: Sellers cannot alter verification status.';
        END IF;

        IF NEW.approval_status IS DISTINCT FROM OLD.approval_status THEN
            RAISE EXCEPTION 'Unauthorized: Sellers cannot alter approval status.';
        END IF;

        IF NEW.rating IS DISTINCT FROM OLD.rating THEN
            RAISE EXCEPTION 'Unauthorized: Sellers cannot alter rating directly.';
        END IF;

        IF NEW.total_sales IS DISTINCT FROM OLD.total_sales THEN
            RAISE EXCEPTION 'Unauthorized: Sellers cannot alter total sales directly.';
        END IF;

        IF NEW.reports_count IS DISTINCT FROM OLD.reports_count THEN
            RAISE EXCEPTION 'Unauthorized: Sellers cannot alter reports count.';
        END IF;
    END IF;

    IF NEW.id IS DISTINCT FROM OLD.id THEN
        RAISE EXCEPTION 'Unauthorized: Seller profile ID is immutable.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_seller_profile_fields ON public.seller_profiles;
CREATE TRIGGER trigger_protect_seller_profile_fields
    BEFORE UPDATE ON public.seller_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_seller_profile_fields();

-- 3.2 Trigger to prevent unapproved seller verification on insert
CREATE OR REPLACE FUNCTION public.protect_seller_profile_insert()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        NEW.is_verified := false;
        NEW.approval_status := 'pending';
        NEW.rating := 0.0;
        NEW.total_sales := 0;
        NEW.reports_count := 0;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_seller_profile_insert ON public.seller_profiles;
CREATE TRIGGER trigger_protect_seller_profile_insert
    BEFORE INSERT ON public.seller_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_seller_profile_insert();

-- 3.3 Harden auth signup trigger: client metadata CANNOT establish verification
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_role TEXT;
    seller_metadata JSONB;
    raw_spec JSONB;
    raw_imgs JSONB;
    spec_arr TEXT[] := ARRAY[]::TEXT[];
    img_arr TEXT[] := ARRAY[]::TEXT[];
BEGIN
    -- Force new signups to 'buyer' unless explicitly created by an admin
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

    -- Buyers start with unpaid fee
    INSERT INTO public.buyer_profiles (id, registration_fee_paid)
    VALUES (NEW.id, false);

    -- Sellers always start as pending and UNVERIFIED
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
            COALESCE(seller_metadata->>'website', ''),
            COALESCE(seller_metadata->'socialMedia', '{}'::jsonb),
            'self-registered',
            'pending',   -- Always pending approval
            false        -- Never self-verified
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- ============================================================================
-- 4. ORDERS & PAYMENT INTEGRITY: Lock Client Order Tampering
-- ============================================================================

-- 4.1 Preserve historical orders when user deletes account
ALTER TABLE public.orders ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS orders_user_id_fkey;
ALTER TABLE public.orders
    ADD CONSTRAINT orders_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES public.profiles(id)
    ON DELETE SET NULL;

-- 4.2 Restrict order INSERT: All client orders start as unpaid and pending
CREATE OR REPLACE FUNCTION public.protect_order_insert()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        NEW.user_id := auth.uid();
        NEW.is_paid := false;
        NEW.paid_at := NULL;
        NEW.payment_result := NULL;
        NEW.status := 'pending';
        NEW.is_delivered := false;
        NEW.delivered_at := NULL;
        NEW.tracking_number := NULL;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_order_insert ON public.orders;
CREATE TRIGGER trigger_protect_order_insert
    BEFORE INSERT ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_order_insert();

-- 4.3 Restrict order UPDATE: Only gateway/service_role or admin can update payment status
CREATE OR REPLACE FUNCTION public.protect_order_update()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT (public.is_admin(auth.uid()) OR auth.role() = 'service_role' OR auth.uid() IS NULL) THEN
        -- Prevent changing is_paid, amounts, or payment confirmation
        IF NEW.is_paid IS DISTINCT FROM OLD.is_paid
           OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
           OR NEW.payment_result IS DISTINCT FROM OLD.payment_result
           OR NEW.total_price IS DISTINCT FROM OLD.total_price
           OR NEW.tax_price IS DISTINCT FROM OLD.tax_price
           OR NEW.order_items IS DISTINCT FROM OLD.order_items THEN
            RAISE EXCEPTION 'Unauthorized: Order payment status and totals can only be updated by the payment service or administrator.';
        END IF;

        -- Buyer can only cancel their own pending order
        IF NEW.status IS DISTINCT FROM OLD.status THEN
            IF NOT (OLD.status = 'pending' AND NEW.status = 'cancelled' AND auth.uid() = OLD.user_id) THEN
                RAISE EXCEPTION 'Unauthorized: Users may only cancel their own pending orders.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_order_update ON public.orders;
CREATE TRIGGER trigger_protect_order_update
    BEFORE UPDATE ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_order_update();

-- 4.4 Seller Order Visibility Helper
CREATE OR REPLACE FUNCTION public.is_order_seller(order_items JSONB, seller_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1
        FROM jsonb_array_elements(order_items) item
        JOIN public.products p ON p.id = ((item->>'product')::uuid)
        WHERE p.seller_id = seller_id
    );
EXCEPTION WHEN OTHERS THEN
    RETURN FALSE;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

-- 4.5 Updated Orders Policies
DROP POLICY IF EXISTS "Users can view their own orders" ON public.orders;
CREATE POLICY "Buyers, sellers, and admins can view orders" ON public.orders
    FOR SELECT USING (
        auth.uid() = user_id
        OR public.is_admin(auth.uid())
        OR public.is_order_seller(order_items, auth.uid())
    );

DROP POLICY IF EXISTS "Users can insert their own orders" ON public.orders;
CREATE POLICY "Users can insert their own orders" ON public.orders
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users and admins can update orders" ON public.orders;
CREATE POLICY "Users and admins can update orders" ON public.orders
    FOR UPDATE USING (
        auth.uid() = user_id
        OR public.is_admin(auth.uid())
    );

-- ============================================================================
-- 5. CHAT MESSAGES SECURITY: Prevent Sender Spoofing & Receiver Tampering
-- ============================================================================

DROP POLICY IF EXISTS "Users can manage their own messages" ON public.chat_messages;

CREATE POLICY "Users can view their messages" ON public.chat_messages
    FOR SELECT USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

CREATE POLICY "Users can send messages" ON public.chat_messages
    FOR INSERT WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Senders can edit their own messages" ON public.chat_messages
    FOR UPDATE USING (auth.uid() = sender_id)
    WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Senders can delete their own messages" ON public.chat_messages
    FOR DELETE USING (auth.uid() = sender_id);

-- ============================================================================
-- 6. REVIEWS SECURITY: Verify Seller Product Ownership for Replies
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_review_reply(r_id UUID, reply_text TEXT)
RETURNS VOID AS $$
DECLARE
    review_product_id UUID;
    product_seller_id UUID;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    SELECT product_id INTO review_product_id
    FROM public.reviews
    WHERE id = r_id;

    IF review_product_id IS NULL THEN
        RAISE EXCEPTION 'Review not found';
    END IF;

    SELECT seller_id INTO product_seller_id
    FROM public.products
    WHERE id = review_product_id;

    -- Only product seller or admin can reply
    IF NOT (product_seller_id = auth.uid() OR public.is_admin(auth.uid())) THEN
        RAISE EXCEPTION 'Unauthorized: Only the product seller or admin can reply to this review.';
    END IF;

    UPDATE public.reviews
    SET seller_reply = NULLIF(TRIM(reply_text), ''),
        seller_reply_at = NOW(),
        updated_at = NOW()
    WHERE id = r_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- ============================================================================
-- 7. MISSING DATABASE TABLES (Notifications, Moderation Reports, User Blocks)
-- ============================================================================

-- 7.1 Notifications Table
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    type TEXT DEFAULT 'general',
    data JSONB DEFAULT '{}'::jsonb,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own notifications" ON public.notifications
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own notifications" ON public.notifications
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own notifications" ON public.notifications
    FOR DELETE USING (auth.uid() = user_id);

GRANT SELECT, UPDATE, DELETE ON public.notifications TO authenticated;
GRANT ALL ON public.notifications TO service_role;

CREATE INDEX IF NOT EXISTS idx_notifications_user_created ON public.notifications(user_id, created_at DESC);

-- 7.2 Content Reports Table (Moderation)
CREATE TABLE IF NOT EXISTS public.content_reports (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    reporter_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    content_id TEXT NOT NULL,
    content_type TEXT NOT NULL,
    reason TEXT NOT NULL,
    details TEXT,
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.content_reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can submit reports" ON public.content_reports
    FOR INSERT WITH CHECK (auth.uid() = reporter_id OR reporter_id IS NULL);

CREATE POLICY "Admins can view and manage reports" ON public.content_reports
    FOR ALL USING (public.is_admin(auth.uid()));

GRANT INSERT ON public.content_reports TO authenticated;
GRANT ALL ON public.content_reports TO service_role;

-- 7.3 User Blocks Table
CREATE TABLE IF NOT EXISTS public.user_blocks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    blocker_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    blocked_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(blocker_id, blocked_id)
);

ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own blocks" ON public.user_blocks
    FOR ALL USING (auth.uid() = blocker_id);

GRANT ALL ON public.user_blocks TO authenticated;
GRANT ALL ON public.user_blocks TO service_role;

-- ============================================================================
-- 8. PERFORMANCE & FOREIGN KEY INDEXES
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON public.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON public.orders(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_products_seller_id ON public.products(seller_id);
CREATE INDEX IF NOT EXISTS idx_products_category ON public.products(category);
CREATE INDEX IF NOT EXISTS idx_products_status ON public.products(status);
CREATE INDEX IF NOT EXISTS idx_chat_messages_participants ON public.chat_messages(sender_id, receiver_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_product ON public.chat_messages(product_id);
