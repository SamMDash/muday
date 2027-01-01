-- Product listings support an asking price that is either fixed or negotiable.
-- Dynamic pricing is not part of the independent buyer-seller marketplace.
UPDATE public.products
SET pricing_strategy = CASE
  WHEN LOWER(BTRIM(COALESCE(pricing_strategy, ''))) = 'negotiable'
    THEN 'negotiable'
  ELSE 'fixed'
END
WHERE pricing_strategy IS DISTINCT FROM CASE
  WHEN LOWER(BTRIM(COALESCE(pricing_strategy, ''))) = 'negotiable'
    THEN 'negotiable'
  ELSE 'fixed'
END;

ALTER TABLE public.products
  ALTER COLUMN pricing_strategy SET DEFAULT 'fixed';

ALTER TABLE public.products
  DROP CONSTRAINT IF EXISTS products_pricing_strategy_check;

ALTER TABLE public.products
  ADD CONSTRAINT products_pricing_strategy_check
  CHECK (pricing_strategy IN ('fixed', 'negotiable'));

COMMENT ON COLUMN public.products.pricing_strategy IS
  'Seller-declared asking-price arrangement: fixed or negotiable. MUDAY does not process product payments.';
