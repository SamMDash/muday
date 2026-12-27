-- Account deletion retains historical orders in anonymized form.
-- The account-deletion Edge Function clears orders.user_id before removing
-- the profile, so this column must allow NULL rather than cascading away
-- legally/operationally relevant order history.
ALTER TABLE public.orders
  ALTER COLUMN user_id DROP NOT NULL;
