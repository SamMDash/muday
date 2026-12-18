-- Admin-only policies should not require anonymous clients to execute is_admin().
ALTER POLICY "Admins can do everything with buyer profiles"
  ON public.buyer_profiles TO authenticated;
ALTER POLICY "Admins can view and manage reports"
  ON public.content_reports TO authenticated;
ALTER POLICY "Admins can do everything with products"
  ON public.products TO authenticated;
ALTER POLICY "Admins can delete any profile"
  ON public.profiles TO authenticated;
ALTER POLICY "Admins can update any profile"
  ON public.profiles TO authenticated;
ALTER POLICY "Admins can view all profiles"
  ON public.profiles TO authenticated;
ALTER POLICY "Admins can do everything with seller profiles"
  ON public.seller_profiles TO authenticated;
ALTER POLICY "Buyers and admins can view orders"
  ON public.orders TO authenticated;
ALTER POLICY "Users and admins can update orders"
  ON public.orders TO authenticated;

-- Public seller discovery remains public for approved sellers; admin access is handled by
-- the separate authenticated admin policy above.
ALTER POLICY "Anyone can view approved seller profiles"
  ON public.seller_profiles
  USING (
    approval_status = 'approved'
    OR auth.uid() = id
    OR auth.role() = 'service_role'
  );

REVOKE EXECUTE ON FUNCTION public.is_admin(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_admin(uuid) TO authenticated, service_role;
