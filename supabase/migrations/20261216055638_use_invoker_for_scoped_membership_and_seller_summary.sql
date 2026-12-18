-- These functions only read rows the caller is already allowed to read.
-- SECURITY INVOKER keeps the underlying table RLS policies in force.
CREATE OR REPLACE FUNCTION public.has_active_membership(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
    v_active BOOLEAN;
BEGIN
    IF p_user_id IS NULL THEN
        RETURN FALSE;
    END IF;

    IF auth.role() IS DISTINCT FROM 'service_role'
       AND auth.uid() IS DISTINCT FROM p_user_id THEN
        RAISE EXCEPTION 'Users may only check their own buyer membership.';
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.buyer_subscriptions
        WHERE user_id = p_user_id
          AND revoked_at IS NULL
          AND (
              (status IN ('active', 'cancelled') AND current_period_ends_at > NOW())
              OR (status = 'in_grace_period' AND (grace_period_ends_at IS NULL OR grace_period_ends_at > NOW()))
          )
    ) INTO v_active;

    IF v_active THEN
        RETURN TRUE;
    END IF;

    SELECT (
        registration_fee_paid IS TRUE
        AND (membership_expires_at IS NULL OR membership_expires_at > NOW())
    )
    INTO v_active
    FROM public.buyer_profiles
    WHERE id = p_user_id;

    RETURN COALESCE(v_active, FALSE);
END;
$$;
REVOKE ALL ON FUNCTION public.has_active_membership(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_active_membership(UUID) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_seller_fulfillment_summary()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
    v_seller_id UUID;
    v_total INT;
    v_processing INT;
    v_shipped INT;
    v_delivered INT;
    v_cancelled INT;
    v_total_revenue NUMERIC;
BEGIN
    v_seller_id := auth.uid();
    IF v_seller_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated.';
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE status = 'processing'),
        COUNT(*) FILTER (WHERE status = 'shipped'),
        COUNT(*) FILTER (WHERE status = 'delivered'),
        COUNT(*) FILTER (WHERE status = 'cancelled'),
        COALESCE(SUM(subtotal) FILTER (WHERE status IN ('processing', 'shipped', 'delivered')), 0.00)
    INTO
        v_total,
        v_processing,
        v_shipped,
        v_delivered,
        v_cancelled,
        v_total_revenue
    FROM public.order_fulfillments
    WHERE seller_id = v_seller_id;

    RETURN jsonb_build_object(
        'total_orders', v_total,
        'processing', v_processing,
        'shipped', v_shipped,
        'delivered', v_delivered,
        'cancelled', v_cancelled,
        'total_revenue', v_total_revenue
    );
END;
$$;
REVOKE ALL ON FUNCTION public.get_seller_fulfillment_summary() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_seller_fulfillment_summary() TO authenticated, service_role;
