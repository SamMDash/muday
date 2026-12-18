ALTER TABLE public.products
  ALTER COLUMN status SET DEFAULT 'pending',
  ALTER COLUMN status SET NOT NULL;

ALTER TABLE public.products
  ADD CONSTRAINT products_status_check
    CHECK (status IN ('pending','approved','rejected')),
  ADD CONSTRAINT products_rejection_reason_required_check
    CHECK (
      status <> 'rejected'
      OR nullif(btrim(rejection_reason), '') IS NOT NULL
    );
