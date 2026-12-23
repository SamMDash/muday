ALTER TABLE public.device_push_deliveries
  ALTER COLUMN device_token_id DROP NOT NULL;

ALTER TABLE public.device_push_deliveries
  DROP CONSTRAINT device_push_deliveries_device_token_id_fkey;

ALTER TABLE public.device_push_deliveries
  ADD CONSTRAINT device_push_deliveries_device_token_id_fkey
  FOREIGN KEY (device_token_id)
  REFERENCES public.device_push_tokens(id)
  ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_device_push_deliveries_device_token_id
  ON public.device_push_deliveries(device_token_id);
