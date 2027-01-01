-- Product listings support an asking price that is either fixed or negotiable.
-- Dynamic pricing is not part of the independent buyer-seller marketplace.
UPDATE public.products
SET pricing_strategy = 'fixed'
WHERE pricing_strategy IS NULL
   OR LOWER(BTRIM(pricing_strategy)) NOT IN ('fixed', 'negotiable');

ALTER TABLE public.products
  ALTER COLUMN pricing_strategy SET DEFAULT 'fixed';

ALTER TABLE public.products
  DROP CONSTRAINT IF EXISTS products_pricing_strategy_check;

ALTER TABLE public.products
  ADD CONSTRAINT products_pricing_strategy_check
  CHECK (pricing_strategy IN ('fixed', 'negotiable'));

COMMENT ON COLUMN public.products.pricing_strategy IS
  'Seller-declared asking-price arrangement: fixed or negotiable. MUDAY does not process product payments.';
