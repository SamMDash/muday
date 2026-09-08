-- Temporary rollout: trust all sellers that currently exist.
UPDATE public.seller_profiles
SET
    is_verified = TRUE,
    approval_status = 'approved',
    updated_at = NOW()
WHERE is_verified IS DISTINCT FROM TRUE;