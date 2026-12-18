-- ============================================================================
-- Migration: 20261115000001_phase1_final_security_corrections.sql
-- Description: Final Phase 1 Security Corrections
--   1. Restrict public.public_profiles view strictly to approved sellers (INNER JOIN)
--      Preventing any buyer profile enumeration.
--   2. Restrict public.seller_profiles direct SELECT to approved sellers.
--   3. Create durable public.processed_stripe_events table for webhook idempotency.
--   4. Strengthen public.fulfill_order with strict PaymentIntent, user, amount,
--      currency, and cancellation verification.
--   5. Create atomic public.record_and_fulfill_stripe_event RPC for transaction-safe
--      webhook event deduplication and inventory decrement.
--   6. Strengthen public.activate_membership with mandatory non-empty transaction ID
--      and strict cross-account replay protection.
-- ============================================================================

-- ============================================================================
-- 1. PUBLIC PROFILES VIEW: Restrict Strictly to Approved Sellers
-- ============================================================================

-- Recreate view with INNER JOIN and explicit role and approval checks.
-- This guarantees that NO buyer, admin, or unapproved seller can ever be enumerated.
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
    sp.is_verified,
    sp.registration_type,
    sp.approval_status
FROM public.profiles p
INNER JOIN public.seller_profiles sp ON p.id = sp.id
WHERE p.role = 'seller'
  AND sp.approval_status = 'approved';

-- Restrict permissions: read-only for public consumers
REVOKE ALL ON public.public_profiles FROM PUBLIC;
GRANT SELECT ON public.public_profiles TO anon, authenticated;

-- Also harden public.seller_profiles RLS: ensure anon cannot view pending/rejected seller profiles
DROP POLICY IF EXISTS "Anyone can view seller profiles" ON public.seller_profiles;
DROP POLICY IF EXISTS "Anyone can view approved seller profiles" ON public.seller_profiles;

CREATE POLICY "Anyone can view approved seller profiles"
    ON public.seller_profiles
    FOR SELECT
    USING (
        approval_status = 'approved'
        OR auth.uid() = id
        OR public.is_admin(auth.uid())
        OR auth.role() = 'service_role'
    );

-- ============================================================================
-- 2. STRIPE WEBHOOK IDEMPOTENCY: Processed Events Table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.processed_stripe_events (
    event_id TEXT PRIMARY KEY,
    event_type TEXT NOT NULL,
    order_id UUID REFERENCES public.orders(id) ON DELETE SET NULL,
    payment_intent_id TEXT NOT NULL,
    amount NUMERIC,
    currency TEXT,
    processed_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.processed_stripe_events ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.processed_stripe_events FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.processed_stripe_events TO service_role;

-- Index for querying events by payment_intent_id or order_id
CREATE INDEX IF NOT EXISTS idx_processed_stripe_events_order_id
    ON public.processed_stripe_events (order_id);
CREATE INDEX IF NOT EXISTS idx_processed_stripe_events_pi
    ON public.processed_stripe_events (payment_intent_id);

-- ============================================================================
-- 3. HARDEN ORDER FULFILLMENT: Comprehensive In-Database Security Verification
-- ============================================================================

-- Drop prior signature to support clean replacement with user verification
DROP FUNCTION IF EXISTS public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT);
DROP FUNCTION IF EXISTS public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID);

CREATE OR REPLACE FUNCTION public.fulfill_order(
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_user_id UUID DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_order RECORD;
    v_item JSONB;
    v_prod_id UUID;
    v_qty INT;
    v_current_stock INT;
    v_recorded_pi TEXT;
    v_order_currency TEXT;
BEGIN
    -- 1. Authorization check: must be privileged server caller
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Order fulfillment requires service_role or admin.';
    END IF;

    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID cannot be null.';
    END IF;

    IF p_payment_intent_id IS NULL OR TRIM(p_payment_intent_id) = '' THEN
        RAISE EXCEPTION 'PaymentIntent ID cannot be null or empty.';
    END IF;

    -- 2. Lock order row for update
    SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found.', p_order_id;
    END IF;

    -- 3. Check order status eligibility
    IF v_order.status = 'cancelled' THEN
        RAISE EXCEPTION 'Cannot fulfill cancelled order %.', p_order_id;
    END IF;

    -- 4. Check user binding if provided
    IF p_user_id IS NOT NULL AND v_order.user_id IS NOT NULL AND v_order.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Order % belongs to user %, not caller %.', p_order_id, v_order.user_id, p_user_id;
    END IF;

    -- 5. Extract recorded PaymentIntent if present
    v_recorded_pi := v_order.payment_result->>'id';

    -- 6. Verify PaymentIntent binding: if an intent was previously recorded, incoming must match
    IF v_recorded_pi IS NOT NULL AND TRIM(v_recorded_pi) <> '' AND v_recorded_pi <> p_payment_intent_id THEN
        RAISE EXCEPTION 'PaymentIntent mismatch for order %: recorded %, got %', p_order_id, v_recorded_pi, p_payment_intent_id;
    END IF;

    -- 7. Verify order has not already been fulfilled by a different PaymentIntent
    IF v_order.is_paid THEN
        IF v_recorded_pi = p_payment_intent_id THEN
            -- Idempotent fulfillment for the exact same payment intent
            RETURN TRUE;
        ELSE
            RAISE EXCEPTION 'Order % was already fulfilled by a different PaymentIntent: %', p_order_id, v_recorded_pi;
        END IF;
    END IF;

    -- 8. Verify amount against authoritative database total
    IF p_amount IS NOT NULL THEN
        IF ABS(p_amount - v_order.total_price) > 0.009 THEN
            RAISE EXCEPTION 'Fulfillment amount mismatch for order %: authoritative total is %, got %',
                p_order_id, v_order.total_price, p_amount;
        END IF;
    END IF;

    -- 9. Verify currency against authoritative database currency
    v_order_currency := LOWER(TRIM(COALESCE(v_order.currency, 'usd')));
    IF p_currency IS NOT NULL THEN
        IF LOWER(TRIM(p_currency)) <> v_order_currency THEN
            RAISE EXCEPTION 'Fulfillment currency mismatch for order %: authoritative currency is %, got %',
                p_order_id, v_order_currency, p_currency;
        END IF;
    END IF;

    -- 10. Atomic stock validation and decrement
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
                    RAISE EXCEPTION 'Insufficient stock for product % (available: %, requested: %)',
                        v_prod_id, v_current_stock, v_qty;
                END IF;

                UPDATE public.products
                SET count_in_stock = count_in_stock - v_qty
                WHERE id = v_prod_id;
            END IF;
        END IF;
    END LOOP;

    -- 11. Mark order as paid and processing
    UPDATE public.orders
    SET is_paid = TRUE,
        status = 'processing',
        paid_at = NOW(),
        payment_method = COALESCE(p_payment_method, payment_method, 'card'),
        payment_result = jsonb_build_object(
            'id', p_payment_intent_id,
            'status', 'succeeded',
            'amount', COALESCE(p_amount, total_price),
            'currency', COALESCE(p_currency, currency, 'usd'),
            'fulfilled_at', NOW()
        )
    WHERE id = p_order_id;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) TO service_role;

-- ============================================================================
-- 4. ATOMIC WEBHOOK EVENT DEDUPLICATION AND FULFILLMENT RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.record_and_fulfill_stripe_event(
    p_event_id TEXT,
    p_event_type TEXT,
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_user_id UUID DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
    v_existing_event RECORD;
    v_fulfilled BOOLEAN;
BEGIN
    -- Privileged caller check
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Webhook fulfillment requires service_role or admin.';
    END IF;

    IF p_event_id IS NULL OR TRIM(p_event_id) = '' THEN
        RAISE EXCEPTION 'Non-empty event_id is required.';
    END IF;

    -- Check if event was already recorded (idempotency at database level)
    SELECT * INTO v_existing_event
    FROM public.processed_stripe_events
    WHERE event_id = p_event_id;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'success', true,
            'duplicate', true,
            'message', 'Webhook event already processed.'
        );
    END IF;

    -- Execute order fulfillment in the same transaction.
    -- If this fails (e.g. stock insufficient, mismatch, cancelled), transaction rolls back!
    v_fulfilled := public.fulfill_order(
        p_order_id := p_order_id,
        p_payment_intent_id := p_payment_intent_id,
        p_payment_method := p_payment_method,
        p_amount := p_amount,
        p_currency := p_currency,
        p_user_id := p_user_id
    );

    -- Record event in the same transaction
    INSERT INTO public.processed_stripe_events (
        event_id,
        event_type,
        order_id,
        payment_intent_id,
        amount,
        currency,
        processed_at
    ) VALUES (
        p_event_id,
        p_event_type,
        p_order_id,
        p_payment_intent_id,
        p_amount,
        p_currency,
        NOW()
    );

    RETURN jsonb_build_object(
        'success', true,
        'duplicate', false,
        'message', 'Order fulfilled and webhook event recorded.'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.record_and_fulfill_stripe_event(TEXT, TEXT, UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_and_fulfill_stripe_event(TEXT, TEXT, UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) TO service_role;

-- ============================================================================
-- 5. MEMBERSHIP ACTIVATION: Require Non-Empty Transaction ID & Replay Protection
-- ============================================================================

DROP FUNCTION IF EXISTS public.activate_membership(UUID, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.activate_membership(
    target_user_id UUID,
    p_payment_method TEXT,
    p_transaction_id TEXT
)
RETURNS BOOLEAN AS $$
DECLARE
    v_existing_buyer RECORD;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Membership activation requires service_role privileges.';
    END IF;

    IF target_user_id IS NULL THEN
        RAISE EXCEPTION 'target_user_id cannot be null.';
    END IF;

    IF p_transaction_id IS NULL OR TRIM(p_transaction_id) = '' THEN
        RAISE EXCEPTION 'A non-empty transaction identifier is required for membership activation.';
    END IF;

    -- Prevent cross-account transaction replay
    SELECT id INTO v_existing_buyer
    FROM public.buyer_profiles
    WHERE registration_transaction_id = p_transaction_id
    LIMIT 1;

    IF FOUND THEN
        IF v_existing_buyer.id = target_user_id THEN
            -- Idempotent success for the same account
            RETURN TRUE;
        ELSE
            RAISE EXCEPTION 'Transaction ID % has already been claimed by another account.', p_transaction_id;
        END IF;
    END IF;

    -- Insert or update buyer profile with membership status
    INSERT INTO public.buyer_profiles (
        id,
        registration_fee_paid,
        registration_payment_method,
        registration_transaction_id,
        registration_paid_at,
        created_at,
        updated_at
    ) VALUES (
        target_user_id,
        TRUE,
        COALESCE(p_payment_method, 'apple_iap'),
        p_transaction_id,
        NOW(),
        NOW(),
        NOW()
    )
    ON CONFLICT (id) DO UPDATE
    SET registration_fee_paid = TRUE,
        registration_payment_method = COALESCE(p_payment_method, public.buyer_profiles.registration_payment_method),
        registration_transaction_id = p_transaction_id,
        registration_paid_at = NOW(),
        updated_at = NOW();

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) TO service_role;
