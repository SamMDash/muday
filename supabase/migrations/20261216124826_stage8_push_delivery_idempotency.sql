-- Idempotent push-delivery ledger; clients must never read or write this table.
create table if not exists public.device_push_deliveries (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.notifications(id) on delete cascade,
  device_token_id uuid not null references public.device_push_tokens(id) on delete cascade,
  status text not null default 'sending' check (status in ('sending', 'sent', 'failed')),
  attempt_count integer not null default 1 check (attempt_count > 0),
  last_error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  unique (notification_id, device_token_id)
);

create index if not exists device_push_deliveries_notification_idx
  on public.device_push_deliveries (notification_id);

alter table public.device_push_deliveries enable row level security;
revoke all on public.device_push_deliveries from anon, authenticated, public;
