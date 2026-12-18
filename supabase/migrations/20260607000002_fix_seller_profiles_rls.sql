-- Fix seller_profiles RLS policies: add INSERT and make sure all operations are covered

-- Drop existing policies to recreate them properly
DROP POLICY IF EXISTS "Anyone can view seller profiles" ON public.seller_profiles;
DROP POLICY IF EXISTS "Sellers can update their own seller profiles" ON public.seller_profiles;
DROP POLICY IF EXISTS "Admins can do everything with seller profiles" ON public.seller_profiles;

-- Create comprehensive policies
CREATE POLICY "Anyone can view seller profiles"
  ON public.seller_profiles
  FOR SELECT
  USING (TRUE);

CREATE POLICY "Users can insert their own seller profile"
  ON public.seller_profiles
  FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update their own seller profile"
  ON public.seller_profiles
  FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Admins can do everything with seller profiles"
  ON public.seller_profiles
  FOR ALL
  USING (public.is_admin(auth.uid()))
  WITH CHECK (public.is_admin(auth.uid()));
