CREATE OR REPLACE FUNCTION public.protect_product_moderation_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF public.is_privileged_caller() THEN
    RETURN NEW;
  END IF;

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required to manage products.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.profiles p
    JOIN public.seller_profiles s ON s.id = p.id
    WHERE p.id = auth.uid()
      AND p.role = 'seller'
      AND s.approval_status = 'approved'
  ) THEN
    RAISE EXCEPTION 'An approved seller account is required to create or edit product listings.';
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

CREATE OR REPLACE FUNCTION public.hide_seller_products_when_unapproved()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE public.products
    SET status = 'pending', rejection_reason = NULL
    WHERE seller_id = OLD.id AND status = 'approved';
    RETURN OLD;
  END IF;

  IF NEW.approval_status IS DISTINCT FROM OLD.approval_status
     AND NEW.approval_status IS DISTINCT FROM 'approved' THEN
    UPDATE public.products
    SET status = 'pending', rejection_reason = NULL
    WHERE seller_id = NEW.id AND status = 'approved';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.revoke_seller_approval_on_role_demotion()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF OLD.role = 'seller' AND NEW.role IS DISTINCT FROM 'seller' THEN
    UPDATE public.seller_profiles
    SET approval_status = 'rejected',
        is_verified = FALSE
    WHERE id = NEW.id
      AND approval_status IS DISTINCT FROM 'rejected';
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trigger_hide_seller_products_when_unapproved ON public.seller_profiles;
CREATE TRIGGER trigger_hide_seller_products_when_unapproved
AFTER UPDATE OF approval_status ON public.seller_profiles
FOR EACH ROW
EXECUTE FUNCTION public.hide_seller_products_when_unapproved();

DROP TRIGGER IF EXISTS trigger_hide_seller_products_after_profile_delete ON public.seller_profiles;
CREATE TRIGGER trigger_hide_seller_products_after_profile_delete
AFTER DELETE ON public.seller_profiles
FOR EACH ROW
EXECUTE FUNCTION public.hide_seller_products_when_unapproved();

DROP TRIGGER IF EXISTS trigger_revoke_seller_approval_on_role_demotion ON public.profiles;
CREATE TRIGGER trigger_revoke_seller_approval_on_role_demotion
AFTER UPDATE OF role ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.revoke_seller_approval_on_role_demotion();

REVOKE ALL ON FUNCTION public.hide_seller_products_when_unapproved() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.revoke_seller_approval_on_role_demotion() FROM PUBLIC, anon, authenticated;
