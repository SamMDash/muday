-- Phase 1 Security Hardening & Payment Integrity Migration
-- Forward-only migration: Locks down RLS, prevents privilege escalation,
-- secures profiles, seller verification, buyer membership, and orders.

-- ============================================================================
-- 0. PRIVILEGE CHECK HELPER (Distinguishes service_role / superuser from anon)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_privileged_caller()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN (
        auth.role() = 'service_role'
        OR public.is_admin(auth.uid())
    );
END;
$$ LANGUAGE plpgsql STABLE SET search_path = public;

REVOKE EXECUTE ON FUNCTION public.is_privileged_caller() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_privileged_caller() TO service_role, postgres;

-- ============================================================================
-- 1. PROFILES SECURITY: Prevent PII Exposure & Role Escalation
-- ============================================================================

-- Drop all existing SELECT and permissive policies on public.profiles
DROP POLICY IF EXISTS "Anyone can view profiles" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Anyone can view seller profiles" ON public.profiles;
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;

-- Ensure RLS is active on public.profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 1.1 Strict SELECT: Only the owner can view their own private profile
CREATE POLICY "Users can view their own profile" ON public.profiles
    FOR SELECT TO authenticated
    USING (auth.uid() = id);

-- 1.2 Strict SELECT: Admins can view all profiles for management
CREATE POLICY "Admins can view all profiles" ON public.profiles
    FOR SELECT TO authenticated
    USING (public.is_admin(auth.uid()));

-- Table-level grants: anon has NO select on profiles table
REVOKE ALL ON public.profiles FROM anon;
REVOKE INSERT, DELETE ON public.profiles FROM authenticated;
GRANT SELECT, UPDATE ON public.profiles TO authenticated;

-- 1.3 Trigger to prevent users from escalating their own role or modifying immutable fields
CREATE OR REPLACE FUNCTION public.protect_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    -- Prevent changing role unless caller is privileged
    IF NEW.role IS DISTINCT FROM OLD.role THEN
        IF NOT public.is_privileged_caller() THEN
            RAISE EXCEPTION 'Unauthorized: Users cannot change their own role or administrative privileges.';
        END IF;
    END IF;

    -- Prevent changing user ID
    IF NEW.id IS DISTINCT FROM OLD.id THEN
        RAISE EXCEPTION 'Unauthorized: User ID is immutable.';
    END IF;

    -- Prevent changing email directly via profile table (must use auth service)
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        IF NOT public.is_privileged_caller() THEN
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

-- 1.4 Secure public profile view exposing only non-sensitive public metadata
-- Runs with view owner privileges (definer) so anon and authenticated can query public storefronts
CREATE OR REPLACE VIEW public.public_profiles
WITH (security_barrier = true) AS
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
    sp.business_type,
    sp.business_description,
    sp.business_address,
    sp.established_year,
    sp.specialties,
    sp.business_images,
    sp.logo_url,
    sp.rating,
    sp.total_sales,
    sp.is_verified
FROM public.profiles p
LEFT JOIN public.seller_profiles sp ON p.id = sp.id;

GRANT SELECT ON public.public_profiles TO anon, authenticated;

-- ============================================================================
-- 2. BUYER PROFILES & MEMBERSHIP INTEGRITY
-- ============================================================================

ALTER TABLE public.buyer_profiles ENABLE ROW LEVEL SECURITY;

-- 2.1 Prevent client-side updates to membership payment fields
CREATE OR REPLACE FUNCTION public.protect_buyer_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.registration_fee_paid IS DISTINCT FROM OLD.registration_fee_paid
       OR NEW.registration_payment_method IS DISTINCT FROM OLD.registration_payment_method
       OR NEW.registration_transaction_id IS DISTINCT FROM OLD.registration_transaction_id
       OR NEW.registration_paid_at IS DISTINCT FROM OLD.registration_paid_at THEN
        IF NOT public.is_privileged_caller() THEN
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
    IF NOT public.is_privileged_caller() THEN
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

-- 2.3 Secure server-side activation function (matches Edge Function contract)
CREATE OR REPLACE FUNCTION public.activate_membership(
    target_user_id UUID,
    p_payment_method TEXT,
    p_transaction_id TEXT
)
RETURNS BOOLEAN AS $$
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Membership activation requires service_role or admin.';
    END IF;

    -- Prevent duplicate transaction ID redemption across accounts (replay protection)
    IF p_transaction_id IS NOT NULL THEN
        IF EXISTS (
            SELECT 1 FROM public.buyer_profiles
            WHERE registration_transaction_id = p_transaction_id
              AND id != target_user_id
        ) THEN
            RAISE EXCEPTION 'Transaction ID has already been redeemed by another account.';
        END IF;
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

REVOKE ALL ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) TO service_role;

-- Enforce transaction uniqueness across all buyer profiles
CREATE UNIQUE INDEX IF NOT EXISTS idx_buyer_profiles_transaction_id 
    ON public.buyer_profiles (registration_transaction_id) 
    WHERE registration_transaction_id IS NOT NULL;

-- ============================================================================
-- 3. SELLER PROFILES: Prevent Self-Verification & Rating Forgery
-- ============================================================================

ALTER TABLE public.seller_profiles ENABLE ROW LEVEL SECURITY;

-- 3.1 Trigger to protect seller verification, approval, sales, and rating on update
CREATE OR REPLACE FUNCTION public.protect_seller_profile_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT public.is_privileged_caller() THEN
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
    IF NOT public.is_privileged_caller() THEN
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

-- 4.1 Explicit currency column on orders
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS currency TEXT DEFAULT 'ETB' NOT NULL;

-- 4.2 Preserve historical orders when user deletes account
ALTER TABLE public.orders ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS orders_user_id_fkey;
ALTER TABLE public.orders
    ADD CONSTRAINT orders_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES public.profiles(id)
    ON DELETE SET NULL;

-- 4.3 Restrict order INSERT: All client orders start as unpaid and pending
CREATE OR REPLACE FUNCTION public.protect_order_insert()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT public.is_privileged_caller() THEN
        NEW.user_id := auth.uid();
        NEW.is_paid := false;
        NEW.paid_at := NULL;
        NEW.payment_result := NULL;
        NEW.status := 'pending';
        NEW.is_delivered := false;
        NEW.delivered_at := NULL;
        NEW.tracking_number := NULL;
        IF NEW.currency IS NULL OR NEW.currency = '' THEN
            NEW.currency := 'ETB';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_order_insert ON public.orders;
CREATE TRIGGER trigger_protect_order_insert
    BEFORE INSERT ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_order_insert();

-- 4.4 Restrict order UPDATE: Only gateway/service_role or admin can update payment status
CREATE OR REPLACE FUNCTION public.protect_order_update()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT public.is_privileged_caller() THEN
        -- Prevent changing is_paid, amounts, currency, or payment confirmation
        IF NEW.is_paid IS DISTINCT FROM OLD.is_paid
           OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
           OR NEW.payment_result IS DISTINCT FROM OLD.payment_result
           OR NEW.total_price IS DISTINCT FROM OLD.total_price
           OR NEW.tax_price IS DISTINCT FROM OLD.tax_price
           OR NEW.currency IS DISTINCT FROM OLD.currency
           OR NEW.order_items IS DISTINCT FROM OLD.order_items THEN
            RAISE EXCEPTION 'Unauthorized: Order payment status, totals, and currency can only be updated by the payment service or administrator.';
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

-- 4.5 Atomic Order Fulfillment Function (called by Webhook or Server Gateway)
CREATE OR REPLACE FUNCTION public.fulfill_order(
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT
)
RETURNS BOOLEAN AS $$
DECLARE
    v_order RECORD;
    v_item JSONB;
    v_prod_id UUID;
    v_qty INT;
    v_current_stock INT;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Order fulfillment requires service_role or admin.';
    END IF;

    -- Lock order row for update
    SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order not found.';
    END IF;

    IF v_order.is_paid THEN
        -- Idempotent return if already marked paid
        RETURN TRUE;
    END IF;

    IF v_order.status = 'cancelled' THEN
        RAISE EXCEPTION 'Cannot fulfill a cancelled order.';
    END IF;

    -- Atomic stock validation and decrement
    FOR v_item IN SELECT * FROM jsonb_array_elements(v_order.order_items)
    LOOP
        v_prod_id := (v_item->>'product')::uuid;
        v_qty := COALESCE((v_item->>'qty')::int, (v_item->>'quantity')::int, 1);

        IF v_prod_id IS NOT NULL THEN
            SELECT count_in_stock INTO v_current_stock
            FROM public.products
            WHERE id = v_prod_id
            FOR UPDATE;

            IF v_current_stock IS NOT NULL THEN
                IF v_current_stock < v_qty THEN
                    RAISE EXCEPTION 'Insufficient stock for product % (available: %, requested: %)', v_prod_id, v_current_stock, v_qty;
                END IF;

                UPDATE public.products
                SET count_in_stock = count_in_stock - v_qty
                WHERE id = v_prod_id;
            END IF;
        END IF;
    END LOOP;

    -- Mark order as paid and processing
    UPDATE public.orders
    SET is_paid = TRUE,
        status = 'processing',
        paid_at = NOW(),
        payment_method = COALESCE(p_payment_method, payment_method),
        payment_result = jsonb_build_object(
            'id', p_payment_intent_id,
            'status', 'succeeded',
            'amount', p_amount,
            'currency', p_currency,
            'fulfilled_at', NOW()
        ),
        updated_at = NOW()
    WHERE id = p_order_id;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT) TO service_role;

-- 4.6 Seller Order Visibility Helper
CREATE OR REPLACE FUNCTION public.is_order_seller(order_items JSONB, seller_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    IF order_items IS NULL OR jsonb_typeof(order_items) != 'array' THEN
        RETURN FALSE;
    END IF;

    RETURN EXISTS (
        SELECT 1
        FROM jsonb_array_elements(order_items) item
        JOIN public.products p ON p.id = ((item->>'product')::uuid)
        WHERE p.seller_id = is_order_seller.seller_id
    );
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

-- 4.7 Orders Policies
DROP POLICY IF EXISTS "Users can view their own orders" ON public.orders;
DROP POLICY IF EXISTS "Buyers, sellers, and admins can view orders" ON public.orders;

CREATE POLICY "Buyers, sellers, and admins can view orders" ON public.orders
    FOR SELECT USING (
        auth.role() = 'service_role'
        OR auth.uid() = user_id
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

ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage their own messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can view their messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can send messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Senders can edit their own messages" ON public.chat_messages;
DROP POLICY IF EXISTS "Senders can delete their own messages" ON public.chat_messages;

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

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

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

    IF NOT (public.is_admin(auth.uid()) OR auth.uid() = product_seller_id) THEN
        RAISE EXCEPTION 'Unauthorized: Only the product seller or an admin may reply to reviews.';
    END IF;

    UPDATE public.reviews
    SET reply = reply_text,
        replied_at = NOW()
    WHERE id = r_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- ============================================================================
-- 7. NOTIFICATIONS, MODERATION & USER BLOCKS TABLES
-- ============================================================================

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

DROP POLICY IF EXISTS "Users can view their own notifications" ON public.notifications;
CREATE POLICY "Users can view their own notifications" ON public.notifications
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications;
CREATE POLICY "Users can update their own notifications" ON public.notifications
    FOR UPDATE USING (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.content_reports (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    reporter_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    target_id TEXT NOT NULL,
    content_type TEXT NOT NULL,
    reason TEXT NOT NULL,
    reason_display TEXT,
    details TEXT,
    status TEXT DEFAULT 'pending_review',
    reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ,
    admin_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.content_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can file reports" ON public.content_reports;
CREATE POLICY "Users can file reports" ON public.content_reports
    FOR INSERT WITH CHECK (auth.uid() = reporter_id);

DROP POLICY IF EXISTS "Admins can view and manage reports" ON public.content_reports;
CREATE POLICY "Admins can view and manage reports" ON public.content_reports
    FOR ALL USING (public.is_admin(auth.uid()));

CREATE TABLE IF NOT EXISTS public.user_blocks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    blocker_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    blocked_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (blocker_id, blocked_id)
);

ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their blocks" ON public.user_blocks;
CREATE POLICY "Users can view their blocks" ON public.user_blocks
    FOR SELECT USING (auth.uid() = blocker_id);

DROP POLICY IF EXISTS "Users can block other users" ON public.user_blocks;
CREATE POLICY "Users can block other users" ON public.user_blocks
    FOR INSERT WITH CHECK (auth.uid() = blocker_id);

DROP POLICY IF EXISTS "Users can unblock users" ON public.user_blocks;
CREATE POLICY "Users can unblock users" ON public.user_blocks
    FOR DELETE USING (auth.uid() = blocker_id);

-- ============================================================================
-- 8. QUERY PERFORMANCE INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_orders_user_id ON public.orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON public.orders(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_orders_status ON public.orders(status);
CREATE INDEX IF NOT EXISTS idx_products_seller_id ON public.products(seller_id);
CREATE INDEX IF NOT EXISTS idx_products_category ON public.products(category);
CREATE INDEX IF NOT EXISTS idx_products_status ON public.products(status);
CREATE INDEX IF NOT EXISTS idx_chat_messages_sender ON public.chat_messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_receiver ON public.chat_messages(receiver_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_product ON public.chat_messages(product_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON public.notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_content_reports_target ON public.content_reports(target_id);
CREATE INDEX IF NOT EXISTS idx_user_blocks_blocker ON public.user_blocks(blocker_id);

-- Ensure service_role has administrative access to tables and sequences
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL ROUTINES IN SCHEMA public TO service_role;
