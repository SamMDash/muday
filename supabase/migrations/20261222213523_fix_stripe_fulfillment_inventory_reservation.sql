-- Prevent Stripe fulfillment from deducting stock a second time.
-- New orders reserve stock in protect_order_insert before payment is collected.
-- Legacy orders without a reservation are reserved atomically at fulfillment time.
CREATE OR REPLACE FUNCTION public.fulfill_order(
    p_order_id UUID,
    p_payment_intent_id TEXT,
    p_payment_method TEXT,
    p_amount NUMERIC,
    p_currency TEXT,
    p_user_id UUID
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_order RECORD;
    v_item JSONB;
    v_prod_id UUID;
    v_product_identifier TEXT;
    v_qty INTEGER;
    v_current_stock INTEGER;
    v_recorded_pi TEXT;
    v_order_currency TEXT;
    v_previous_inventory_setting TEXT;
    v_fulfillment_count INTEGER;
    v_reservation_count INTEGER;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Order fulfillment requires service_role or admin.';
    END IF;

    IF p_order_id IS NULL THEN
        RAISE EXCEPTION 'Order ID cannot be null.';
    END IF;
    IF p_payment_intent_id IS NULL OR BTRIM(p_payment_intent_id) = '' THEN
        RAISE EXCEPTION 'PaymentIntent ID cannot be null or empty.';
    END IF;
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Authenticated purchaser identity (p_user_id) is required to fulfill order %.', p_order_id;
    END IF;

    SELECT * INTO v_order
    FROM public.orders
    WHERE id = p_order_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found.', p_order_id;
    END IF;
    IF v_order.user_id IS NULL THEN
        RAISE EXCEPTION 'Order % cannot be fulfilled because the purchasing account is deleted or unlinked.', p_order_id;
    END IF;
    IF v_order.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Order % does not belong to the supplied purchaser.', p_order_id;
    END IF;
    IF v_order.status = 'cancelled' THEN
        RAISE EXCEPTION 'Cannot fulfill cancelled order %.', p_order_id;
    END IF;

    v_recorded_pi := v_order.payment_result->>'id';
    IF v_recorded_pi IS NOT NULL
       AND BTRIM(v_recorded_pi) <> ''
       AND v_recorded_pi <> p_payment_intent_id THEN
        RAISE EXCEPTION 'PaymentIntent mismatch for order %.', p_order_id;
    END IF;

    IF v_order.is_paid THEN
        IF v_recorded_pi = p_payment_intent_id THEN
            RETURN TRUE;
        END IF;
        RAISE EXCEPTION 'Order % was already fulfilled by a different PaymentIntent.', p_order_id;
    END IF;

    IF p_amount IS NOT NULL AND ABS(p_amount - v_order.total_price) > 0.009 THEN
        RAISE EXCEPTION 'Fulfillment amount mismatch for order %: expected %, received %.',
            p_order_id, v_order.total_price, p_amount;
    END IF;

    v_order_currency := LOWER(BTRIM(COALESCE(v_order.currency, 'usd')));
    IF p_currency IS NOT NULL AND LOWER(BTRIM(p_currency)) <> v_order_currency THEN
        RAISE EXCEPTION 'Fulfillment currency mismatch for order %: expected %, received %.',
            p_order_id, v_order_currency, p_currency;
    END IF;

    -- Stock was already decremented during checkout for current orders.
    -- Only legacy orders without the reservation flag need a stock decrement here.
    IF NOT COALESCE(v_order.inventory_reserved, FALSE) THEN
        SELECT COUNT(*) INTO v_fulfillment_count
        FROM public.order_fulfillments
        WHERE order_id = p_order_id;

        IF v_fulfillment_count = 0 THEN
            RAISE EXCEPTION 'Cannot fulfill order % without seller fulfillment records.', p_order_id;
        END IF;

        FOR v_item IN
            SELECT value
            FROM jsonb_array_elements(COALESCE(v_order.order_items, '[]'::JSONB))
        LOOP
            v_product_identifier := COALESCE(
                NULLIF(v_item->>'product_id', ''),
                NULLIF(v_item->>'id', ''),
                NULLIF(v_item->>'product', '')
            );

            IF v_product_identifier IS NULL
               OR v_product_identifier !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
                RAISE EXCEPTION 'Order % contains an invalid product identifier.', p_order_id;
            END IF;

            v_prod_id := v_product_identifier::UUID;
            v_qty := COALESCE(
                NULLIF(v_item->>'qty', '')::INTEGER,
                NULLIF(v_item->>'quantity', '')::INTEGER,
                1
            );

            IF v_qty < 1 THEN
                RAISE EXCEPTION 'Order % contains an invalid quantity for product %.', p_order_id, v_prod_id;
            END IF;

            SELECT count_in_stock
            INTO v_current_stock
            FROM public.products
            WHERE id = v_prod_id
            FOR UPDATE;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Product % in order % no longer exists.', v_prod_id, p_order_id;
            END IF;

            IF v_current_stock IS NOT NULL THEN
                IF v_current_stock < v_qty THEN
                    RAISE EXCEPTION 'Insufficient stock for product % (available: %, requested: %).',
                        v_prod_id, v_current_stock, v_qty;
                END IF;

                UPDATE public.products
                SET count_in_stock = count_in_stock - v_qty
                WHERE id = v_prod_id;
            END IF;
        END LOOP;

        -- Record the late reservation so later cancellation/delivery uses the
        -- same inventory ledger and cannot release or consume stock twice.
        v_previous_inventory_setting := current_setting('app.inventory_maintenance', TRUE);
        PERFORM set_config('app.inventory_maintenance', 'true', TRUE);

        UPDATE public.order_fulfillments
        SET inventory_reserved = TRUE
        WHERE order_id = p_order_id
          AND inventory_reserved IS DISTINCT FROM TRUE;

        UPDATE public.orders
        SET inventory_reserved = TRUE
        WHERE id = p_order_id
          AND inventory_reserved IS DISTINCT FROM TRUE;

        PERFORM set_config(
            'app.inventory_maintenance',
            COALESCE(v_previous_inventory_setting, ''),
            TRUE
        );

        INSERT INTO public.order_inventory_reservations
            (order_id, fulfillment_id, product_id, seller_id, quantity, status)
        SELECT
            p_order_id,
            f.id,
            COALESCE(
                NULLIF(line.item->>'product_id', ''),
                NULLIF(line.item->>'id', ''),
                NULLIF(line.item->>'product', '')
            )::UUID,
            f.seller_id,
            SUM(COALESCE(
                NULLIF(line.item->>'qty', '')::INTEGER,
                NULLIF(line.item->>'quantity', '')::INTEGER,
                1
            ))::INTEGER,
            'reserved'
        FROM public.order_fulfillments f
        CROSS JOIN LATERAL jsonb_array_elements(COALESCE(f.items, '[]'::JSONB)) AS line(item)
        WHERE f.order_id = p_order_id
          AND COALESCE(
                NULLIF(line.item->>'product_id', ''),
                NULLIF(line.item->>'id', ''),
                NULLIF(line.item->>'product', '')
              ) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        GROUP BY f.id, f.seller_id, COALESCE(
            NULLIF(line.item->>'product_id', ''),
            NULLIF(line.item->>'id', ''),
            NULLIF(line.item->>'product', '')
        )
        HAVING SUM(COALESCE(
            NULLIF(line.item->>'qty', '')::INTEGER,
            NULLIF(line.item->>'quantity', '')::INTEGER,
            1
        )) > 0
        ON CONFLICT (fulfillment_id, product_id) DO NOTHING;

        SELECT COUNT(*) INTO v_reservation_count
        FROM public.order_inventory_reservations
        WHERE order_id = p_order_id
          AND status = 'reserved';

        IF v_reservation_count = 0 THEN
            RAISE EXCEPTION 'Could not create an inventory reservation ledger for order %.', p_order_id;
        END IF;
    END IF;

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
$$;

COMMENT ON FUNCTION public.fulfill_order(UUID, TEXT, TEXT, NUMERIC, TEXT, UUID) IS
'Verifies and records a product payment exactly once. Reuses checkout inventory reservations; legacy unreserved orders are reserved once at fulfillment. Product identifiers are read from product_id/id before legacy product.';
