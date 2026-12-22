-- Serialize manual reconciliation against webhook processing and reject event-ID payload collisions.
CREATE OR REPLACE FUNCTION public.reconcile_stripe_payment(p_reconciliation_id uuid, p_order_id uuid, p_user_id uuid, p_admin_notes text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_rec RECORD;
    v_order RECORD;
    v_existing_event RECORD;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Reconciliation execution requires service_role or admin.';
    END IF;
    IF p_reconciliation_id IS NULL OR p_order_id IS NULL OR p_user_id IS NULL THEN
        RAISE EXCEPTION 'Reconciliation ID, order ID, and purchaser ID are required.';
    END IF;

    SELECT * INTO v_rec
    FROM public.stripe_reconciliation_records
    WHERE id = p_reconciliation_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reconciliation record % not found.', p_reconciliation_id;
    END IF;

    -- Never let an admin UI retry silently rebind a reconciled record to another order.
    IF v_rec.order_id IS DISTINCT FROM p_order_id::TEXT
       OR v_rec.user_id IS DISTINCT FROM p_user_id::TEXT THEN
        RAISE EXCEPTION 'Reconciliation record order/user binding does not match the requested order.';
    END IF;

    IF v_rec.status = 'reconciled' THEN
        RETURN jsonb_build_object(
            'success', TRUE,
            'already_reconciled', TRUE,
            'order_id', p_order_id,
            'message', 'Payment was already reconciled.'
        );
    END IF;
    IF v_rec.status <> 'pending' THEN
        RAISE EXCEPTION 'Only pending reconciliation records can be reconciled (current status: %).', v_rec.status;
    END IF;

    -- Only a verified PaymentIntent success event is eligible for this operation.
    -- Do not substitute order totals/currency when provider evidence is absent.
    IF v_rec.event_type <> 'payment_intent.succeeded'
       OR v_rec.stripe_object_id IS NULL
       OR v_rec.stripe_object_id !~ '^pi_[A-Za-z0-9]+$'
       OR v_rec.amount IS NULL
       OR v_rec.amount <= 0
       OR v_rec.currency IS NULL
       OR BTRIM(v_rec.currency) = '' THEN
        RAISE EXCEPTION 'Reconciliation record lacks a valid PaymentIntent, amount, currency, or success event type.';
    END IF;

    SELECT * INTO v_order
    FROM public.orders
    WHERE id = p_order_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Target order % not found.', p_order_id;
    END IF;
    IF v_order.user_id IS NULL OR v_order.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Target order % does not belong to the supplied purchaser.', p_order_id;
    END IF;
    IF ABS(v_rec.amount - v_order.total_price) > 0.009 THEN
        RAISE EXCEPTION 'Reconciliation amount mismatch for order %: expected %, received %.',
            p_order_id, v_order.total_price, v_rec.amount;
    END IF;
    IF LOWER(BTRIM(v_rec.currency)) <> LOWER(BTRIM(COALESCE(v_order.currency, ''))) THEN
        RAISE EXCEPTION 'Reconciliation currency mismatch for order %: expected %, received %.',
            p_order_id, v_order.currency, v_rec.currency;
    END IF;

    -- Serialize manual reconciliation with webhook processing for this Stripe event.
    PERFORM pg_advisory_xact_lock(hashtextextended(v_rec.event_id, 0));

    -- If this event was already processed, it must refer to this exact transaction.
    SELECT * INTO v_existing_event
    FROM public.processed_stripe_events
    WHERE event_id = v_rec.event_id
    FOR UPDATE;

    IF FOUND AND (
        v_existing_event.order_id IS DISTINCT FROM p_order_id
        OR v_existing_event.payment_intent_id IS DISTINCT FROM v_rec.stripe_object_id
        OR v_existing_event.amount IS DISTINCT FROM v_rec.amount
        OR LOWER(COALESCE(v_existing_event.currency, '')) <> LOWER(v_rec.currency)
    ) THEN
        RAISE EXCEPTION 'Stripe event % is already bound to a different transaction.', v_rec.event_id;
    END IF;

    PERFORM public.fulfill_order(
        p_order_id := p_order_id,
        p_payment_intent_id := v_rec.stripe_object_id,
        p_payment_method := 'card',
        p_amount := v_rec.amount,
        p_currency := v_rec.currency,
        p_user_id := p_user_id
    );

    INSERT INTO public.processed_stripe_events (
        event_id, event_type, order_id, payment_intent_id, amount, currency, processed_at
    ) VALUES (
        v_rec.event_id, v_rec.event_type, p_order_id, v_rec.stripe_object_id,
        v_rec.amount, LOWER(v_rec.currency), NOW()
    )
    ON CONFLICT (event_id) DO NOTHING;

    UPDATE public.stripe_reconciliation_records
    SET status = 'reconciled',
        reconciled_at = NOW(),
        reconciled_by = auth.uid(),
        reconciliation_notes = LEFT(p_admin_notes, 2000),
        updated_at = NOW()
    WHERE id = p_reconciliation_id
      AND status = 'pending';

    RETURN jsonb_build_object(
        'success', TRUE,
        'reconciliation_id', p_reconciliation_id,
        'order_id', p_order_id,
        'status', 'reconciled'
    );
END;
$function$
;

CREATE OR REPLACE FUNCTION public.record_and_fulfill_stripe_event(p_event_id text, p_event_type text, p_order_id uuid, p_payment_intent_id text, p_payment_method text, p_amount numeric, p_currency text, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_existing_event RECORD;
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
        IF v_existing_event.event_type IS DISTINCT FROM p_event_type
           OR v_existing_event.order_id IS DISTINCT FROM p_order_id
           OR v_existing_event.payment_intent_id IS DISTINCT FROM p_payment_intent_id
           OR v_existing_event.amount IS DISTINCT FROM p_amount
           OR LOWER(COALESCE(v_existing_event.currency, '')) <> LOWER(COALESCE(p_currency, '')) THEN
            RAISE EXCEPTION 'Stripe event % is already recorded with a different payment binding.', p_event_id;
        END IF;
        RETURN jsonb_build_object(
            'success', TRUE,
            'duplicate', TRUE,
            'message', 'Webhook event already processed.'
        );
    END IF;

    PERFORM public.fulfill_order(
        p_order_id := p_order_id,
        p_payment_intent_id := p_payment_intent_id,
        p_payment_method := p_payment_method,
        p_amount := p_amount,
        p_currency := p_currency,
        p_user_id := p_user_id
    );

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
$function$
;

COMMENT ON FUNCTION public.reconcile_stripe_payment(UUID, UUID, UUID, TEXT) IS
'Manually reconciles only a pending, bound payment_intent.succeeded record; serializes with webhook event processing and rejects event-ID collisions.';
COMMENT ON FUNCTION public.record_and_fulfill_stripe_event(TEXT, TEXT, UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) IS
'Serializes Stripe event processing by event ID, rejects event-ID payload collisions, and fulfills the bound order exactly once.';
