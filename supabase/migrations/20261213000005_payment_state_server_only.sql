-- Keep payment and membership entitlements server-authoritative.
-- Mobile/web clients may create unpaid orders, but cannot mark orders paid or
-- grant buyer membership by writing profile fields directly.

CREATE OR REPLACE FUNCTION public.guard_client_managed_payment_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF public.is_privileged_caller() THEN
        RETURN NEW;
    END IF;

    IF TG_TABLE_NAME = 'orders' THEN
        IF TG_OP = 'INSERT' THEN
            NEW.is_paid := FALSE;
            NEW.paid_at := NULL;
            NEW.payment_result := NULL;
        ELSIF TG_OP = 'UPDATE' THEN
            IF NEW.is_paid IS DISTINCT FROM OLD.is_paid
                OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
                OR NEW.payment_result IS DISTINCT FROM OLD.payment_result THEN
                RAISE EXCEPTION 'Order payment state can only be changed by verified payment processing.';
            END IF;
        END IF;
    ELSIF TG_TABLE_NAME = 'buyer_profiles' THEN
        IF TG_OP = 'INSERT' THEN
            NEW.registration_fee_paid := FALSE;
            NEW.registration_payment_method := NULL;
            NEW.membership_status := 'inactive';
            NEW.membership_expires_at := NULL;
            NEW.active_subscription_id := NULL;
        ELSIF TG_OP = 'UPDATE' THEN
            IF NEW.registration_fee_paid IS DISTINCT FROM OLD.registration_fee_paid
                OR NEW.registration_payment_method IS DISTINCT FROM OLD.registration_payment_method
                OR NEW.membership_status IS DISTINCT FROM OLD.membership_status
                OR NEW.membership_expires_at IS DISTINCT FROM OLD.membership_expires_at
                OR NEW.active_subscription_id IS DISTINCT FROM OLD.active_subscription_id THEN
                RAISE EXCEPTION 'Buyer membership state can only be changed by verified store purchase processing.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_order_payment_fields ON public.orders;
CREATE TRIGGER trg_guard_order_payment_fields
    BEFORE INSERT OR UPDATE ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.guard_client_managed_payment_fields();

DROP TRIGGER IF EXISTS trg_guard_buyer_membership_fields ON public.buyer_profiles;
CREATE TRIGGER trg_guard_buyer_membership_fields
    BEFORE INSERT OR UPDATE ON public.buyer_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.guard_client_managed_payment_fields();

COMMENT ON FUNCTION public.guard_client_managed_payment_fields() IS
'Prevents authenticated clients from forging paid orders or buyer membership entitlements. Only privileged server-side payment functions may mutate these fields.';
