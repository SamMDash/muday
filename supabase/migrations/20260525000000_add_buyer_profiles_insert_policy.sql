-- Add INSERT policy for buyer_profiles to allow users to insert their own buyer profile
CREATE POLICY "Users can insert their own buyer profile" ON public.buyer_profiles
    FOR INSERT WITH CHECK (auth.uid() = id);
