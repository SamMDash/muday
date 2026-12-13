-- Scope buyer membership lookups to the authenticated account.
-- The previous helper accepted an arbitrary user UUID and was executable by
-- anon/PUBLIC callers, which exposed a membership-status oracle.

CREATE OR REPLACE FUNCTION public.has_active_membership(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_active BOOLEAN;
BEGIN
    IF p_user_id IS NULL THEN
        RETURN FALSE;
    END IF;

    IF NOT public.is_privileged_caller()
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
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.has_active_membership(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_active_membership(UUID) TO authenticated, service_role;
