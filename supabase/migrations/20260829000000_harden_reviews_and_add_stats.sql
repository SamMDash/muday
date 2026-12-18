-- Make the review contract explicit: anyone may read product feedback, while
-- only the signed-in owner may create, edit, or remove their own review.
-- The table already has a UNIQUE(product_id, user_id) constraint, which keeps
-- one review per shopper and product even if a client retries a request.

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.reviews FROM anon, authenticated;
GRANT SELECT ON TABLE public.reviews TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.reviews TO authenticated;

DROP POLICY IF EXISTS "Anyone can view reviews" ON public.reviews;
DROP POLICY IF EXISTS "Authenticated users can insert reviews" ON public.reviews;
DROP POLICY IF EXISTS "Users can update their own reviews" ON public.reviews;
DROP POLICY IF EXISTS "Users can delete their own reviews" ON public.reviews;

CREATE POLICY "Public can view reviews"
    ON public.reviews FOR SELECT
    TO anon, authenticated
    USING (true);

CREATE POLICY "Authenticated users can create their own reviews"
    ON public.reviews FOR INSERT
    TO authenticated
    WITH CHECK ((SELECT auth.uid()) = user_id);

CREATE POLICY "Users can update their own reviews"
    ON public.reviews FOR UPDATE
    TO authenticated
    USING ((SELECT auth.uid()) = user_id)
    WITH CHECK ((SELECT auth.uid()) = user_id);

CREATE POLICY "Users can delete their own reviews"
    ON public.reviews FOR DELETE
    TO authenticated
    USING ((SELECT auth.uid()) = user_id);

-- Used by the product page to show the average, total, and complete 5-to-1
-- rating distribution in one small response.
CREATE OR REPLACE FUNCTION public.get_product_review_stats(prod_id UUID)
RETURNS JSONB
LANGUAGE sql
STABLE
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'averageRating', COALESCE(ROUND(AVG(r.rating)::numeric, 1), 0),
    'totalReviews', COUNT(*)::int,
    'ratingCounts', jsonb_build_object(
      '5', COUNT(*) FILTER (WHERE r.rating = 5)::int,
      '4', COUNT(*) FILTER (WHERE r.rating = 4)::int,
      '3', COUNT(*) FILTER (WHERE r.rating = 3)::int,
      '2', COUNT(*) FILTER (WHERE r.rating = 2)::int,
      '1', COUNT(*) FILTER (WHERE r.rating = 1)::int
    )
  )
  FROM public.reviews r
  WHERE r.product_id = prod_id;
$$;

REVOKE ALL ON FUNCTION public.get_product_review_stats(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_product_review_stats(UUID) TO anon, authenticated;
