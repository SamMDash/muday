-- Stage 10: prevent clients from rewriting order identity or creation time.
-- The existing order guard already protects price, items, payment state,
-- shipping snapshot, delivery state and buyer cancellation transitions.

CREATE OR REPLACE FUNCTION public.enforce_order_identity_immutability()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
BEGIN
    IF public.is_privileged_caller() THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'INSERT' THEN
        NEW.created_at := NOW();
        NEW.updated_at := NOW();
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.id IS DISTINCT FROM OLD.id
           OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
            RAISE EXCEPTION 'Order identity and creation timestamp are immutable.';
        END IF;
    END IF;

    RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS aaa_enforce_order_identity_immutability ON public.orders;
CREATE TRIGGER aaa_enforce_order_identity_immutability
BEFORE INSERT OR UPDATE ON public.orders
FOR EACH ROW
EXECUTE FUNCTION public.enforce_order_identity_immutability();
