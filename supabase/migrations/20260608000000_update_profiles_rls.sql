-- Update RLS policies for profiles to allow viewing any profile (for product seller info)
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;

CREATE POLICY "Anyone can view profiles" ON public.profiles
    FOR SELECT USING (TRUE);
