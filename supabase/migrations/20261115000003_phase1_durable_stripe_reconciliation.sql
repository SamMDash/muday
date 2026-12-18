-- ============================================================================
-- Migration: 20261115000003_phase1_durable_stripe_reconciliation.sql
-- Description: Phase 1 Durable Stripe Webhook Reconciliation & Recovery System
--   1. Create public.stripe_reconciliation_records table to durably store
--      webhook events that cannot be automatically fulfilled (missing metadata,
--      identity discrepancies, or unrecoverable inventory/status errors).
--   2. Implement public.record_stripe_reconciliation_event RPC.
--   3. Implement public.reconcile_stripe_payment administrative RPC.
--   4. RLS policies and indexes for secure administrative access and auditability.
-- ============================================================================

-- 1. Create stripe_reconciliation_records table
CREATE TABLE IF NOT EXISTS public.stripe_reconciliation_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id TEXT NOT NULL,
    event_type TEXT NOT NULL,
    stripe_object_id TEXT NOT NULL,
    order_id TEXT,
    user_id TEXT,
    amount NUMERIC,
    currency TEXT,
    failure_reason TEXT NOT NULL,
    diagnostic_data JSONB DEFAULT '{}'::jsonb NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    reconciled_at TIMESTAMPTZ,
    reconciled_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    reconciliation_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    CONSTRAINT chk_reconciliation_status CHECK (status IN ('pending', 'investigating', 'reconciled', 'rejected')),
    CONSTRAINT uq_stripe_reconciliation_event UNIQUE (event_id)
);

ALTER TABLE public.stripe_reconciliation_records ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.stripe_reconciliation_records FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.stripe_reconciliation_records TO service_role;

-- Administrative read and update policies for authenticated admins
CREATE POLICY "Admins can view reconciliation records"
    ON public.stripe_reconciliation_records
    FOR SELECT
    TO authenticated
    USING (public.is_admin(auth.uid()));

CREATE POLICY "Admins can update reconciliation records"
    ON public.stripe_reconciliation_records
    FOR UPDATE
    TO authenticated
    USING (public.is_admin(auth.uid()))
    WITH CHECK (public.is_admin(auth.uid()));

-- Indexes for efficient queries by status, object ID, and date
CREATE INDEX IF NOT EXISTS idx_stripe_reconciliation_status
    ON public.stripe_reconciliation_records (status);
CREATE INDEX IF NOT EXISTS idx_stripe_reconciliation_object_id
    ON public.stripe_reconciliation_records (stripe_object_id);
CREATE INDEX IF NOT EXISTS idx_stripe_reconciliation_created_at
    ON public.stripe_reconciliation_records (created_at DESC);

-- ============================================================================
-- 2. RPC: record_stripe_reconciliation_event
-- Durably records an unfulfilled Stripe webhook event before returning an error.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.record_stripe_reconciliation_event(
    p_event_id TEXT,
    p_event_type TEXT,
    p_stripe_object_id TEXT,
    p_order_id TEXT,
    p_user_id TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_failure_reason TEXT,
    p_diagnostic_data JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB AS $$
DECLARE
    v_record_id UUID;
    v_status TEXT;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Reconciliation recording requires service_role or admin.';
    END IF;

    IF p_event_id IS NULL OR TRIM(p_event_id) = '' THEN
        RAISE EXCEPTION 'Event ID is required to record reconciliation.';
    END IF;

    IF p_failure_reason IS NULL OR TRIM(p_failure_reason) = '' THEN
        RAISE EXCEPTION 'Failure reason is required to record reconciliation.';
    END IF;

    INSERT INTO public.stripe_reconciliation_records (
        event_id,
        event_type,
        stripe_object_id,
        order_id,
        user_id,
        amount,
        currency,
        failure_reason,
        diagnostic_data,
        status,
        created_at,
        updated_at
    ) VALUES (
        p_event_id,
        COALESCE(p_event_type, 'payment_intent.succeeded'),
        COALESCE(p_stripe_object_id, 'unknown'),
        p_order_id,
        p_user_id,
        p_amount,
        p_currency,
        p_failure_reason,
        COALESCE(p_diagnostic_data, '{}'::jsonb),
        'pending',
        NOW(),
        NOW()
    )
    ON CONFLICT (event_id) DO UPDATE
    SET updated_at = NOW(),
        failure_reason = EXCLUDED.failure_reason,
        diagnostic_data = EXCLUDED.diagnostic_data
    RETURNING id, status INTO v_record_id, v_status;

    RETURN jsonb_build_object(
        'success', true,
        'reconciliation_id', v_record_id,
        'status', v_status
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.record_stripe_reconciliation_event(TEXT, TEXT, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_stripe_reconciliation_event(TEXT, TEXT, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, JSONB) TO service_role;

-- ============================================================================
-- 3. RPC: reconcile_stripe_payment
-- Authorized administrative workflow to resolve a reconciliation record,
-- fulfill the linked physical product order, and prevent future duplicates.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.reconcile_stripe_payment(
    p_reconciliation_id UUID,
    p_order_id UUID,
    p_user_id UUID,
    p_admin_notes TEXT
)
RETURNS JSONB AS $$
DECLARE
    v_rec RECORD;
    v_order RECORD;
    v_fulfilled BOOLEAN;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Reconciliation execution requires service_role or admin.';
    END IF;

    IF p_reconciliation_id IS NULL THEN
        RAISE EXCEPTION 'Reconciliation ID is required.';
    END IF;

    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID is required to reconcile payment.';
    END IF;

    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Purchaser user ID is required to reconcile payment.';
    END IF;

    -- Lock reconciliation record
    SELECT * INTO v_rec
    FROM public.stripe_reconciliation_records
    WHERE id = p_reconciliation_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reconciliation record % not found.', p_reconciliation_id;
    END IF;

    IF v_rec.status = 'reconciled' THEN
        RETURN jsonb_build_object(
            'success', true,
            'already_reconciled', true,
            'order_id', p_order_id,
            'message', 'Payment was already reconciled.'
        );
    END IF;

    IF v_rec.status = 'rejected' THEN
        RAISE EXCEPTION 'Cannot reconcile rejected record %.', p_reconciliation_id;
    END IF;

    -- Verify the target order exists and belongs to the given user
    SELECT * INTO v_order
    FROM public.orders
    WHERE id = p_order_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Target order % not found.', p_order_id;
    END IF;

    IF v_order.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Target order % belongs to user %, not provided user %.', p_order_id, v_order.user_id, p_user_id;
    END IF;

    -- Execute order fulfillment with strict validation
    v_fulfilled := public.fulfill_order(
        p_order_id := p_order_id,
        p_payment_intent_id := v_rec.stripe_object_id,
        p_payment_method := 'card',
        p_amount := COALESCE(v_rec.amount, v_order.total_price),
        p_currency := COALESCE(v_rec.currency, v_order.currency, 'usd'),
        p_user_id := p_user_id
    );

    -- Record event into processed_stripe_events to prevent future replay
    INSERT INTO public.processed_stripe_events (
        event_id,
        event_type,
        order_id,
        payment_intent_id,
        amount,
        currency,
        processed_at
    ) VALUES (
        v_rec.event_id,
        v_rec.event_type,
        p_order_id,
        v_rec.stripe_object_id,
        COALESCE(v_rec.amount, v_order.total_price),
        COALESCE(v_rec.currency, v_order.currency, 'usd'),
        NOW()
    )
    ON CONFLICT (event_id) DO NOTHING;

    -- Update reconciliation record status to reconciled
    UPDATE public.stripe_reconciliation_records
    SET status = 'reconciled',
        reconciled_at = NOW(),
        reconciled_by = auth.uid(),
        reconciliation_notes = p_admin_notes,
        order_id = p_order_id::text,
        user_id = p_user_id::text,
        updated_at = NOW()
    WHERE id = p_reconciliation_id;

    RETURN jsonb_build_object(
        'success', true,
        'reconciliation_id', p_reconciliation_id,
        'order_id', p_order_id,
        'status', 'reconciled'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.reconcile_stripe_payment(UUID, UUID, UUID, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reconcile_stripe_payment(UUID, UUID, UUID, TEXT) TO service_role;
