-- Persist restock-alert subscriptions alongside the account's wishlist.
-- The existing wishlists RLS policy keeps this JSON collection owner-scoped.
ALTER TABLE public.wishlists
  ADD COLUMN IF NOT EXISTS notify_me_items jsonb NOT NULL DEFAULT '[]'::jsonb;

ALTER TABLE public.wishlists
  ADD CONSTRAINT wishlists_notify_me_items_array_check
  CHECK (jsonb_typeof(notify_me_items) = 'array');

COMMENT ON COLUMN public.wishlists.notify_me_items IS
  'Account-owned restock alert subscriptions; clients validate each item before replay.';
