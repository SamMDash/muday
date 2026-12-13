-- Direct buyer/seller settlement must not be blocked by the payment-gateway
-- fulfillment rules. Card orders still require a verified paid state before a
-- seller can begin fulfillment.

CREATE OR REPLACE FUNCTION public.protect_order_fulfillment_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_payment_method TEXT;
    v_order_is_paid BOOLEAN;
BEGIN
    IF NEW.id <> OLD.id THEN
        RAISE EXCEPTION 'Fulfillment ID is immutable.';
    END IF;

    IF NEW.order_id <> OLD.order_id THEN
        RAISE EXCEPTION 'Order ID reference on fulfillment is immutable.';
    END IF;

    IF NEW.seller_id <> OLD.seller_id THEN
        RAISE EXCEPTION 'Seller ID on fulfillment is immutable.';
    END IF;

    IF NEW.items IS DISTINCT FROM OLD.items THEN
        RAISE EXCEPTION 'Fulfillment items are immutable.';
    END IF;

    IF NEW.subtotal IS DISTINCT FROM OLD.subtotal THEN
        RAISE EXCEPTION 'Fulfillment subtotal is immutable.';
    END IF;

    IF NEW.status IS DISTINCT FROM OLD.status THEN
        IF OLD.status = 'pending' THEN
            IF NEW.status <> 'processing' AND NOT public.is_privileged_caller() THEN
                RAISE EXCEPTION 'Pending fulfillment may only move to processing.';
            END IF;

            IF NEW.status = 'processing' AND NOT public.is_privileged_caller() THEN
                SELECT payment_method, is_paid
                INTO v_payment_method, v_order_is_paid
                FROM public.orders
                WHERE id = OLD.order_id;

                IF NOT COALESCE(v_order_is_paid, FALSE)
                   AND COALESCE(v_payment_method, '') <> 'direct' THEN
                    RAISE EXCEPTION 'Card orders require verified payment before fulfillment.';
                END IF;
            END IF;
        ELSIF OLD.status = 'processing' THEN
            IF NEW.status NOT IN ('shipped', 'cancelled') THEN
                RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', NEW.status;
            END IF;
            IF NEW.status = 'shipped' THEN
                NEW.shipped_at := COALESCE(NEW.shipped_at, NOW());
            ELSIF NEW.status = 'cancelled' THEN
                NEW.cancelled_at := COALESCE(NEW.cancelled_at, NOW());
            END IF;
        ELSIF OLD.status = 'shipped' THEN
            IF NEW.status <> 'delivered' THEN
                RAISE EXCEPTION 'Invalid status transition from shipped to % (allowed: delivered).', NEW.status;
            END IF;
            NEW.delivered_at := COALESCE(NEW.delivered_at, NOW());
        ELSIF OLD.status IN ('delivered', 'cancelled') THEN
            RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', OLD.status, NEW.status;
        END IF;
    END IF;

    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_seller_fulfillment_status(
    p_fulfillment_id UUID,
    p_status TEXT,
    p_tracking_number TEXT DEFAULT NULL,
    p_shipping_carrier TEXT DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_fulfillment RECORD;
    v_caller_id UUID;
    v_is_admin BOOLEAN;
    v_new_status TEXT;
    v_payment_method TEXT;
    v_order_is_paid BOOLEAN;
BEGIN
    v_caller_id := auth.uid();
    v_is_admin := public.is_admin(v_caller_id);

    IF v_caller_id IS NULL AND auth.role() <> 'service_role' THEN
        RAISE EXCEPTION 'Not authenticated.';
    END IF;

    SELECT * INTO v_fulfillment
    FROM public.order_fulfillments
    WHERE id = p_fulfillment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fulfillment record % not found.', p_fulfillment_id;
    END IF;

    IF auth.role() <> 'service_role' AND NOT v_is_admin
       AND v_fulfillment.seller_id <> v_caller_id THEN
        RAISE EXCEPTION 'Unauthorized: You can only update your own fulfillment records.';
    END IF;

    v_new_status := LOWER(TRIM(p_status));

    IF v_fulfillment.status = v_new_status THEN
        UPDATE public.order_fulfillments
        SET tracking_number = COALESCE(p_tracking_number, tracking_number),
            shipping_carrier = COALESCE(p_shipping_carrier, shipping_carrier),
            fulfillment_notes = COALESCE(p_notes, fulfillment_notes),
            updated_at = NOW()
        WHERE id = p_fulfillment_id;

        RETURN jsonb_build_object(
            'success', true,
            'fulfillment_id', p_fulfillment_id,
            'status', v_new_status,
            'message', 'Fulfillment details updated.'
        );
    END IF;

    IF v_fulfillment.status = 'pending' THEN
        IF v_new_status <> 'processing' THEN
            RAISE EXCEPTION 'Pending fulfillment may only move to processing.';
        END IF;

        SELECT payment_method, is_paid
        INTO v_payment_method, v_order_is_paid
        FROM public.orders
        WHERE id = v_fulfillment.order_id;

        IF NOT v_is_admin
           AND auth.role() <> 'service_role'
           AND NOT COALESCE(v_order_is_paid, FALSE)
           AND COALESCE(v_payment_method, '') <> 'direct' THEN
            RAISE EXCEPTION 'Card orders require verified payment before fulfillment.';
        END IF;
    ELSIF v_fulfillment.status = 'processing' THEN
        IF v_new_status NOT IN ('shipped', 'cancelled') THEN
            RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', v_new_status;
        END IF;
    ELSIF v_fulfillment.status = 'shipped' THEN
        IF v_new_status <> 'delivered' THEN
            RAISE EXCEPTION 'Invalid status transition from shipped to % (allowed: delivered).', v_new_status;
        END IF;
    ELSIF v_fulfillment.status IN ('delivered', 'cancelled') THEN
        RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', v_fulfillment.status, v_new_status;
    ELSE
        RAISE EXCEPTION 'Unknown fulfillment status %.', v_fulfillment.status;
    END IF;

    UPDATE public.order_fulfillments
    SET status = v_new_status,
        tracking_number = COALESCE(p_tracking_number, tracking_number),
        shipping_carrier = COALESCE(p_shipping_carrier, shipping_carrier),
        fulfillment_notes = COALESCE(p_notes, fulfillment_notes),
        shipped_at = CASE WHEN v_new_status = 'shipped' AND shipped_at IS NULL THEN NOW() ELSE shipped_at END,
        delivered_at = CASE WHEN v_new_status = 'delivered' AND delivered_at IS NULL THEN NOW() ELSE delivered_at END,
        cancelled_at = CASE WHEN v_new_status = 'cancelled' AND cancelled_at IS NULL THEN NOW() ELSE cancelled_at END,
        updated_at = NOW()
    WHERE id = p_fulfillment_id;

    RETURN jsonb_build_object(
        'success', true,
        'fulfillment_id', p_fulfillment_id,
        'status', v_new_status,
        'message', format('Fulfillment status updated to %s.', v_new_status)
    );
END;
$$;
