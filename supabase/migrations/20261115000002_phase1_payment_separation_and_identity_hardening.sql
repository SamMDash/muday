-- ============================================================================
-- Migration: 20261115000002_phase1_payment_separation_and_identity_hardening.sql
-- Description: Phase 1 Final Payment Separation & Identity Hardening
--   1. Harden public.fulfill_order against purchaser identity bypass:
--      - Require non-null, authenticated purchaser identity (p_user_id).
--      - Require non-null order owner (v_order.user_id) - fail closed on deleted/anonymized accounts.
--      - Enforce exact match between v_order.user_id and p_user_id.
--   2. Harden public.record_and_fulfill_stripe_event:
--      - Require non-null p_user_id and p_order_id.
--      - Pass purchaser identity strictly to fulfill_order.
--   3. Database-level Payment Separation:
--      - Restrict buyer_profiles.registration_payment_method to 'apple_iap' or 'google_play'.
--      - Restrict orders.payment_method to exclude in-app purchase types ('apple_iap', 'google_play').
-- ============================================================================

-- ============================================================================
-- 1. HARDEN ORDER FULFILLMENT: Fail-Closed Purchaser Identity Verification
-- ============================================================================

DROP FUNCTION IF EXISTS public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID);

CREATE OR REPLACE FUNCTION public.fulfill_order(
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_user_id UUID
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
    -- 1. Authorization check: privileged caller only
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Order fulfillment requires service_role or admin.';
    END IF;

    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID cannot be null.';
    END IF;

    IF p_payment_intent_id IS NULL OR TRIM(p_payment_intent_id) = '' THEN
        RAISE EXCEPTION 'PaymentIntent ID cannot be null or empty.';
    END IF;

    -- 2. Fail-Closed Purchaser Identity Check:
    -- Identity cannot be bypassed when either value is null.
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Unauthorized: Authenticated purchaser identity (p_user_id) is required to fulfill order %.', p_order_id;
    END IF;

    -- 3. Lock order row for update
    SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found.', p_order_id;
    END IF;

    -- Fail closed if order owner is null (e.g. deleted or anonymized account)
    IF v_order.user_id IS NULL THEN
        RAISE EXCEPTION 'Order % cannot be fulfilled because the purchasing account has been deleted or is unlinked.', p_order_id;
    END IF;

    -- Purchaser identity must strictly match order owner
    IF v_order.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Order % belongs to user %, not purchaser %.', p_order_id, v_order.user_id, p_user_id;
    END IF;

    -- 4. Check order status eligibility
    IF v_order.status = 'cancelled' THEN
        RAISE EXCEPTION 'Cannot fulfill cancelled order %.', p_order_id;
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
-- 2. HARDEN WEBHOOK DEDUPLICATION RPC: Require Purchaser Identity
-- ============================================================================

DROP FUNCTION IF EXISTS public.record_and_fulfill_stripe_event(TEXT, TEXT, UUID, TEXT, TEXT, NUMERIC, TEXT, UUID);

CREATE OR REPLACE FUNCTION public.record_and_fulfill_stripe_event(
    p_event_id TEXT,
    p_event_type TEXT,
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_user_id UUID
)
RETURNS JSONB AS $$
DECLARE
    v_existing_event RECORD;
    v_fulfilled BOOLEAN;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Webhook fulfillment requires service_role or admin.';
    END IF;

    IF p_event_id IS NULL OR TRIM(p_event_id) = '' THEN
        RAISE EXCEPTION 'Non-empty event_id is required.';
    END IF;

    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID is required for webhook fulfillment.';
    END IF;

    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Purchaser identity (p_user_id) is required for webhook fulfillment.';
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
-- 3. PAYMENT SEPARATION DATABASE CONSTRAINTS
-- ============================================================================

-- Ensure buyer_profiles registration payment method is strictly IAP
ALTER TABLE public.buyer_profiles DROP CONSTRAINT IF EXISTS chk_buyer_profiles_payment_method;
ALTER TABLE public.buyer_profiles ADD CONSTRAINT chk_buyer_profiles_payment_method
    CHECK (registration_payment_method IS NULL OR registration_payment_method IN ('apple_iap', 'google_play'));

-- Ensure physical product orders cannot be fulfilled via in-app purchase payment methods
ALTER TABLE public.orders DROP CONSTRAINT IF EXISTS chk_orders_payment_method;
ALTER TABLE public.orders ADD CONSTRAINT chk_orders_payment_method
    CHECK (payment_method IS NULL OR payment_method NOT IN ('apple_iap', 'google_play'));
