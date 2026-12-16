-- Stage 4: harden seller registration metadata and complete confirmed email synchronization.

CREATE OR REPLACE FUNCTION public.protect_seller_profile_insert()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text;
BEGIN
  IF NOT public.is_privileged_caller() THEN
    SELECT role INTO v_role FROM public.profiles WHERE id = NEW.id;
    IF v_role IS DISTINCT FROM 'seller' THEN
      RAISE EXCEPTION 'A seller profile can only be created for an account with the seller role.';
    END IF;

    NEW.is_verified := FALSE;
    NEW.approval_status := 'pending';
    NEW.registration_type := 'self-registered';
    NEW.rating := 0.0;
    NEW.total_sales := 0;
    NEW.followers_count := 0;
    NEW.reports_count := 0;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.protect_seller_profile_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_privileged_caller() THEN
    IF NEW.is_verified IS DISTINCT FROM OLD.is_verified THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter verification status.';
    END IF;
    IF NEW.approval_status IS DISTINCT FROM OLD.approval_status THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter approval status.';
    END IF;
    IF NEW.registration_type IS DISTINCT FROM OLD.registration_type THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter registration type.';
    END IF;
    IF NEW.rating IS DISTINCT FROM OLD.rating THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter rating directly.';
    END IF;
    IF NEW.total_sales IS DISTINCT FROM OLD.total_sales THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter total sales directly.';
    END IF;
    IF NEW.followers_count IS DISTINCT FROM OLD.followers_count THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter follower counts directly.';
    END IF;
    IF NEW.reports_count IS DISTINCT FROM OLD.reports_count THEN
      RAISE EXCEPTION 'Unauthorized: Sellers cannot alter reports count.';
    END IF;
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Unauthorized: Seller profile ID is immutable.';
  END IF;
  RETURN NEW;
END;
$$;

-- Confirmed email changes originate in auth.users. Permit only this tightly
-- scoped trigger path to synchronize profiles.email; clients still cannot edit it.
CREATE OR REPLACE FUNCTION public.protect_profile_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.role IS DISTINCT FROM OLD.role AND NOT public.is_privileged_caller() THEN
    RAISE EXCEPTION 'Unauthorized: Users cannot change their own role or administrative privileges.';
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Unauthorized: User ID is immutable.';
  END IF;

  IF NEW.email IS DISTINCT FROM OLD.email
     AND NOT public.is_privileged_caller()
     AND current_setting('app.auth_email_sync', TRUE) IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'Unauthorized: Email can only be updated through authentication service.';
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.sync_profile_email_from_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.email IS DISTINCT FROM OLD.email THEN
    PERFORM set_config('app.auth_email_sync', 'true', TRUE);
    UPDATE public.profiles SET email = NEW.email WHERE id = NEW.id;
    PERFORM set_config('app.auth_email_sync', 'false', TRUE);
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.sync_profile_email_from_auth_user() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_sync_profile_email_from_auth_user ON auth.users;
CREATE TRIGGER trg_sync_profile_email_from_auth_user
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
WHEN (OLD.email IS DISTINCT FROM NEW.email)
EXECUTE FUNCTION public.sync_profile_email_from_auth_user();
