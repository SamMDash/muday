-- Apply the current user's block list to authenticated catalogue reads.
-- A restrictive policy combines with existing permissive catalogue policies.

CREATE POLICY "Hide products from blocked sellers"
ON public.products
AS RESTRICTIVE
FOR SELECT
TO authenticated
USING (
  (SELECT public.is_admin(auth.uid()))
  OR NOT EXISTS (
    SELECT 1
    FROM public.user_blocks AS blocked
    WHERE blocked.blocker_id = (SELECT auth.uid())
      AND blocked.blocked_id = products.seller_id
  )
);

CREATE POLICY "Hide blocked seller profiles"
ON public.seller_profiles
AS RESTRICTIVE
FOR SELECT
TO authenticated
USING (
  (SELECT public.is_admin(auth.uid()))
  OR NOT EXISTS (
    SELECT 1
    FROM public.user_blocks AS blocked
    WHERE blocked.blocker_id = (SELECT auth.uid())
      AND blocked.blocked_id = seller_profiles.id
  )
);
