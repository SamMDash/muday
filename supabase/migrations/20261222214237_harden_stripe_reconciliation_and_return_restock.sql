-- Harden Stripe manual reconciliation and returned-inventory accounting.
-- Reconciliation must use the original event's immutable order/user/amount/currency.
-- Return restocking must be backed by a delivered inventory ledger entry.

CREATE OR REPLACE FUNCTION public.reconcile_stripe_payment(
    p_reconciliation_id UUID,
    p_order_id UUID,
    p_user_id UUID,
    p_admin_notes TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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

    IF v_rec.order_id IS DISTINCT FROM p_order_id::TEXT
       OR v_rec.user_id IS DISTINCT FROM p_user_id::TEXT THEN
        RAISE EXCEPTION 'Reconciliation record order/user binding does not match the requested order.';
    END IF;
    IF v_rec.status = 'reconciled' THEN
        RETURN jsonb_build_object('success', TRUE, 'already_reconciled', TRUE,
            'order_id', p_order_id, 'message', 'Payment was already reconciled.');
    END IF;
    IF v_rec.status <> 'pending' THEN
        RAISE EXCEPTION 'Only pending reconciliation records can be reconciled (current status: %).', v_rec.status;
    END IF;

    IF v_rec.event_type <> 'payment_intent.succeeded'
       OR v_rec.stripe_object_id IS NULL
       OR v_rec.stripe_object_id !~ '^pi_[A-Za-z0-9]+$'
       OR v_rec.amount IS NULL OR v_rec.amount <= 0
       OR v_rec.currency IS NULL OR BTRIM(v_rec.currency) = '' THEN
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
    WHERE id = p_reconciliation_id AND status = 'pending';

    RETURN jsonb_build_object('success', TRUE, 'reconciliation_id', p_reconciliation_id,
        'order_id', p_order_id, 'status', 'reconciled');
END;
$$;

COMMENT ON FUNCTION public.reconcile_stripe_payment(UUID, UUID, UUID, TEXT) IS
'Manually reconciles only a pending, bound payment_intent.succeeded record with explicit matching PaymentIntent, amount, currency, purchaser, and order; rejects event-ID collisions.';

CREATE OR REPLACE FUNCTION public.restock_received_order_return(p_return_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_caller UUID := auth.uid();
    v_return RECORD;
    v_item JSONB;
    v_product_id UUID;
    v_quantity INTEGER;
    v_reservation RECORD;
    v_updated INTEGER;
BEGIN
    IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to process a return.'; END IF;
    IF p_return_id IS NULL THEN RAISE EXCEPTION 'RETURN_ID_REQUIRED: Select a return request.'; END IF;

    SELECT * INTO v_return FROM public.order_returns WHERE id = p_return_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'RETURN_NOT_FOUND: Return request not found.'; END IF;
    IF v_return.seller_id <> v_caller AND NOT public.is_admin(v_caller) THEN
        RAISE EXCEPTION 'FORBIDDEN: Only the seller or an administrator can receive returned goods.';
    END IF;
    IF v_return.status <> 'approved' THEN
        RAISE EXCEPTION 'RETURN_NOT_APPROVED: Approve the return before restocking.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM jsonb_array_elements(v_return.items) AS x(item)
        WHERE jsonb_typeof(x.item) IS DISTINCT FROM 'object'
           OR COALESCE(x.item->>'product_id', '') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
           OR COALESCE(x.item->>'quantity', '') !~ '^[1-9][0-9]*$'
    ) THEN
        RAISE EXCEPTION 'INVALID_RETURN_ITEMS: Return items must contain product UUIDs and positive quantities.';
    END IF;
    IF (SELECT COUNT(*) FROM jsonb_array_elements(v_return.items))
       <> (SELECT COUNT(DISTINCT x.item->>'product_id') FROM jsonb_array_elements(v_return.items) AS x(item)) THEN
        RAISE EXCEPTION 'INVALID_RETURN_ITEMS: A product may appear only once per return.';
    END IF;

    FOR v_item IN SELECT value FROM jsonb_array_elements(v_return.items)
    LOOP
        v_product_id := (v_item->>'product_id')::UUID;
        v_quantity := (v_item->>'quantity')::INTEGER;

        SELECT * INTO v_reservation
        FROM public.order_inventory_reservations
        WHERE fulfillment_id = v_return.fulfillment_id AND product_id = v_product_id
        FOR UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'RETURN_INVENTORY_LEDGER_MISSING: Product % has no original inventory reservation; manual review is required.',
                v_product_id;
        END IF;
        IF v_reservation.status NOT IN ('consumed', 'restocked')
           OR v_reservation.restocked_quantity + v_quantity > v_reservation.quantity THEN
            RAISE EXCEPTION 'RETURN_INVENTORY_LEDGER_MISMATCH: Returned quantity exceeds the delivered inventory ledger for product %.',
                v_product_id;
        END IF;

        UPDATE public.products
        SET count_in_stock = CASE WHEN count_in_stock IS NULL THEN NULL ELSE count_in_stock + v_quantity END
        WHERE id = v_product_id AND seller_id = v_return.seller_id;
        GET DIAGNOSTICS v_updated = ROW_COUNT;
        IF v_updated <> 1 THEN
            RAISE EXCEPTION 'RETURN_PRODUCT_UNAVAILABLE: Product % is missing or no longer belongs to this seller.',
                v_product_id;
        END IF;

        UPDATE public.order_inventory_reservations
        SET restocked_quantity = restocked_quantity + v_quantity,
            status = CASE WHEN restocked_quantity + v_quantity = quantity THEN 'restocked' ELSE 'consumed' END,
            updated_at = NOW()
        WHERE id = v_reservation.id
          AND status IN ('consumed', 'restocked')
          AND restocked_quantity + v_quantity <= quantity;
        GET DIAGNOSTICS v_updated = ROW_COUNT;
        IF v_updated <> 1 THEN
            RAISE EXCEPTION 'RETURN_INVENTORY_LEDGER_MISMATCH: Could not account for returned product %.', v_product_id;
        END IF;
    END LOOP;

    UPDATE public.order_returns
    SET status = 'restocked', restocked_at = NOW(), updated_at = NOW()
    WHERE id = p_return_id AND status = 'approved';

    INSERT INTO public.order_fulfillment_events (
        order_id, fulfillment_id, seller_id, actor_id, event_type, metadata
    ) VALUES (
        v_return.order_id, v_return.fulfillment_id, v_return.seller_id, v_caller,
        'return_restocked', jsonb_build_object('return_id', p_return_id, 'items', v_return.items)
    );

    RETURN jsonb_build_object('success', TRUE, 'return_id', p_return_id, 'status', 'restocked');
END;
$$;

COMMENT ON FUNCTION public.restock_received_order_return(UUID) IS
'Restocks only approved returns backed by a consumed inventory reservation, locks the ledger against concurrent restocks, and preserves NULL unlimited-stock semantics.';
