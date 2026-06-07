-- Create wishlists table
CREATE TABLE IF NOT EXISTS public.wishlists (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL UNIQUE,
    wishlist_items JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.wishlists ENABLE ROW LEVEL SECURITY;

-- Create policies
DROP POLICY IF EXISTS "Users can manage their own wishlists" ON public.wishlists;
CREATE POLICY "Users can manage their own wishlists" ON public.wishlists
    FOR ALL
    USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Add updated_at trigger
DROP TRIGGER IF EXISTS set_updated_at_wishlists ON public.wishlists;
CREATE TRIGGER set_updated_at_wishlists BEFORE UPDATE ON public.wishlists FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Grant necessary table privileges to authenticated users
GRANT SELECT, INSERT, UPDATE, DELETE ON public.wishlists TO authenticated;
