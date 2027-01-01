-- Keep moderation status (pending/approved/rejected) separate from seller visibility.
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS listing_state TEXT NOT NULL DEFAULT 'active';

ALTER TABLE public.products
  DROP CONSTRAINT IF EXISTS products_listing_state_check;

ALTER TABLE public.products
  ADD CONSTRAINT products_listing_state_check
  CHECK (listing_state IN ('active', 'paused'));

COMMENT ON COLUMN public.products.listing_state IS
  'Seller-controlled public visibility for an approved listing: active or paused.';

-- Paused listings are hidden from public catalogue access. Owners and admins
-- retain access to manage them, including reactivation.
DROP POLICY IF EXISTS "Public can view approved products" ON public.products;
CREATE POLICY "Public can view active approved products"
ON public.products FOR SELECT TO anon
USING (status = 'approved' AND listing_state = 'active');

DROP POLICY IF EXISTS "Authenticated users can view approved or owned products" ON public.products;
CREATE POLICY "Authenticated users can view active approved or owned products"
ON public.products FOR SELECT TO authenticated
USING (
  (status = 'approved' AND listing_state = 'active')
  OR seller_id = (SELECT auth.uid())
  OR public.is_admin((SELECT auth.uid()))
);
