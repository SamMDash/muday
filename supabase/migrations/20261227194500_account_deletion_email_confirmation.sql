create schema if not exists private;

create table if not exists private.account_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  status text not null default 'pending'
    check (status in ('pending', 'consumed', 'cancelled')),
  created_at timestamptz not null default now()
);

create index if not exists account_deletion_requests_user_pending_idx
  on private.account_deletion_requests (user_id, created_at desc)
  where status = 'pending';

alter table private.account_deletion_requests enable row level security;
revoke all on schema private from public, anon, authenticated;
revoke all on table private.account_deletion_requests from public, anon, authenticated;
grant usage on schema private to service_role;
grant all on table private.account_deletion_requests to service_role;

create or replace function private.consume_account_deletion_request(p_token_hash text)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid;
begin
  update private.account_deletion_requests
     set status = 'consumed'
   where token_hash = p_token_hash
     and status = 'pending'
     and expires_at > now()
  returning user_id into v_user_id;

  return v_user_id;
end;
$$;

revoke all on function private.consume_account_deletion_request(text) from public, anon, authenticated;
grant execute on function private.consume_account_deletion_request(text) to service_role;
