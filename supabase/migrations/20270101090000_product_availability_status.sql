-- Separate listing availability from an optional exact quantity.
-- Existing listings retain their current stock meaning.
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS availability_status TEXT NOT NULL DEFAULT 'available';

-- The moderation guard requires an authenticated approved seller for normal
-- client edits. This controlled migration backfill temporarily disables only
-- that guard; it is immediately restored in the same migration transaction.
ALTER TABLE public.products DISABLE TRIGGER trg_protect_product_moderation_fields;

UPDATE public.products
SET availability_status = CASE
  WHEN count_in_stock IS NULL THEN 'available'
  WHEN count_in_stock <= 0 THEN 'out_of_stock'
  ELSE 'available'
END;

ALTER TABLE public.products ENABLE TRIGGER trg_protect_product_moderation_fields;

ALTER TABLE public.products
  ALTER COLUMN count_in_stock DROP DEFAULT;

ALTER TABLE public.products
  DROP CONSTRAINT IF EXISTS products_availability_status_check;

ALTER TABLE public.products
  ADD CONSTRAINT products_availability_status_check
  CHECK (availability_status IN ('available', 'limited', 'out_of_stock', 'sold'));

COMMENT ON COLUMN public.products.availability_status IS
  'Seller-declared listing availability: available, limited, out_of_stock, or sold.';

COMMENT ON COLUMN public.products.count_in_stock IS
  'Optional exact quantity. NULL means the seller has not specified a quantity.';
