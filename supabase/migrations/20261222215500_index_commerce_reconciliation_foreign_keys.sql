-- Cover Phase 2 return and reconciliation foreign-key lookups.
CREATE INDEX IF NOT EXISTS idx_order_returns_fulfillment_id
  ON public.order_returns (fulfillment_id);
CREATE INDEX IF NOT EXISTS idx_order_returns_order_id
  ON public.order_returns (order_id);
CREATE INDEX IF NOT EXISTS idx_stripe_reconciliation_reconciled_by
  ON public.stripe_reconciliation_records (reconciled_by)
  WHERE reconciled_by IS NOT NULL;
