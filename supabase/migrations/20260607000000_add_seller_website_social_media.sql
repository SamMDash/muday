-- Add website and social_media columns to seller_profiles
ALTER TABLE public.seller_profiles
ADD COLUMN IF NOT EXISTS website TEXT,
ADD COLUMN IF NOT EXISTS social_media JSONB DEFAULT '{}'::jsonb;
