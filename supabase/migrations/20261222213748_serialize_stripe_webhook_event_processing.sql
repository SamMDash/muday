-- Serialize concurrent Stripe webhook deliveries by provider event ID.
-- This makes the initial deduplication read and fulfillment decision atomic.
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
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_existing_event RECORD;
    v_fulfilled BOOLEAN;
    v_inserted_rows INTEGER;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Webhook fulfillment requires service_role or admin.';
    END IF;
    IF p_event_id IS NULL OR BTRIM(p_event_id) = '' THEN
        RAISE EXCEPTION 'Non-empty event_id is required.';
    END IF;
    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID is required for webhook fulfillment.';
    END IF;
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Purchaser identity (p_user_id) is required for webhook fulfillment.';
    END IF;

    -- Stripe can redeliver the same event concurrently. Serialize by event ID
    -- before checking the ledger so only one transaction can fulfill it.
    PERFORM pg_advisory_xact_lock(hashtextextended(p_event_id, 0));

    SELECT *
    INTO v_existing_event
    FROM public.processed_stripe_events
    WHERE event_id = p_event_id;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'success', TRUE,
            'duplicate', TRUE,
            'message', 'Webhook event already processed.'
        );
    END IF;

    v_fulfilled := public.fulfill_order(
        p_order_id := p_order_id,
        p_payment_intent_id := p_payment_intent_id,
        p_payment_method := p_payment_method,
        p_amount := p_amount,
        p_currency := p_currency,
        p_user_id := p_user_id
    );

    INSERT INTO public.processed_stripe_events (
        event_id, event_type, order_id, payment_intent_id, amount, currency, processed_at
    ) VALUES (
        p_event_id, p_event_type, p_order_id, p_payment_intent_id, p_amount, p_currency, NOW()
    )
    ON CONFLICT (event_id) DO NOTHING;

    GET DIAGNOSTICS v_inserted_rows = ROW_COUNT;
    IF v_inserted_rows = 0 THEN
        RETURN jsonb_build_object(
            'success', TRUE,
            'duplicate', TRUE,
            'message', 'Webhook event was processed concurrently.'
        );
    END IF;

    RETURN jsonb_build_object(
        'success', TRUE,
        'duplicate', FALSE,
        'message', 'Order fulfilled and webhook event recorded.'
    );
END;
$$;
