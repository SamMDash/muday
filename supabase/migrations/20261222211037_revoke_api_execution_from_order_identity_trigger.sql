-- Trigger functions are invoked by PostgreSQL triggers and should not be exposed as Data API RPCs.
-- This removes the unintended anon/authenticated EXECUTE grant without changing trigger behavior.
REVOKE EXECUTE ON FUNCTION public.enforce_order_identity_immutability() FROM PUBLIC, anon, authenticated;
