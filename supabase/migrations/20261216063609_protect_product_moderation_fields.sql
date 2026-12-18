ALTER TABLE public.products
  ADD CONSTRAINT products_price_positive CHECK (price > 0),
  ADD CONSTRAINT products_discount_range CHECK (discount IS NULL OR (discount >= 0 AND discount < 100)),
  ADD CONSTRAINT products_stock_nonnegative CHECK (count_in_stock IS NULL OR count_in_stock >= 0);

CREATE OR REPLACE FUNCTION public.protect_product_moderation_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
    IF public.is_privileged_caller() THEN
        RETURN NEW;
    END IF;

    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required to manage products.';
    END IF;

    IF TG_OP = 'INSERT' THEN
        NEW.seller_id := auth.uid();
        NEW.status := 'pending';
        NEW.rejection_reason := NULL;
        NEW.rating := 0;
        NEW.num_reviews := 0;
        NEW.is_new_arrival := FALSE;
        NEW.is_bestseller := FALSE;
        NEW.created_at := NOW();
        NEW.updated_at := NOW();
        RETURN NEW;
    END IF;

    IF NEW.seller_id IS DISTINCT FROM OLD.seller_id THEN
        RAISE EXCEPTION 'Unauthorized: Product ownership cannot be changed.';
    END IF;

    IF NEW.rating IS DISTINCT FROM OLD.rating
       OR NEW.num_reviews IS DISTINCT FROM OLD.num_reviews THEN
        RAISE EXCEPTION 'Unauthorized: Product ratings and review counts are system-managed.';
    END IF;

    IF NEW.is_new_arrival IS DISTINCT FROM OLD.is_new_arrival
       OR NEW.is_bestseller IS DISTINCT FROM OLD.is_bestseller THEN
        RAISE EXCEPTION 'Unauthorized: Product merchandising badges are admin-managed.';
    END IF;

    IF NEW.created_at IS DISTINCT FROM OLD.created_at THEN
        RAISE EXCEPTION 'Unauthorized: Product creation timestamp is immutable.';
    END IF;

    IF NEW.status IS DISTINCT FROM OLD.status THEN
        IF NEW.status = 'pending' AND OLD.status IN ('approved', 'rejected') THEN
            -- Sellers may resubmit a product for moderation, but cannot approve it.
            NEW.rejection_reason := NULL;
        ELSE
            RAISE EXCEPTION 'Unauthorized: Only administrators can approve or reject products.';
        END IF;
    ELSIF NEW.rejection_reason IS DISTINCT FROM OLD.rejection_reason THEN
        RAISE EXCEPTION 'Unauthorized: Product rejection reasons are admin-managed.';
    END IF;

    RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_protect_product_moderation_fields ON public.products;
CREATE TRIGGER trg_protect_product_moderation_fields
BEFORE INSERT OR UPDATE ON public.products
FOR EACH ROW
EXECUTE FUNCTION public.protect_product_moderation_fields();

REVOKE ALL ON FUNCTION public.protect_product_moderation_fields() FROM PUBLIC, anon, authenticated, service_role;