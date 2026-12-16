-- Stage 8: securely register per-account device tokens for remote push delivery.
create table if not exists public.device_push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null,
  platform text not null check (platform in ('android', 'ios')),
  app_identifier text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  unique (token)
);

create index if not exists device_push_tokens_user_platform_idx
  on public.device_push_tokens (user_id, platform);

alter table public.device_push_tokens enable row level security;

drop policy if exists "Users can read their own push tokens" on public.device_push_tokens;
create policy "Users can read their own push tokens"
  on public.device_push_tokens for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can register their own push tokens" on public.device_push_tokens;
create policy "Users can register their own push tokens"
  on public.device_push_tokens for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can refresh their own push tokens" on public.device_push_tokens;
create policy "Users can refresh their own push tokens"
  on public.device_push_tokens for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can remove their own push tokens" on public.device_push_tokens;
create policy "Users can remove their own push tokens"
  on public.device_push_tokens for delete to authenticated
  using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.device_push_tokens to authenticated;
revoke all on public.device_push_tokens from anon, public;

comment on table public.device_push_tokens is
  'FCM device tokens scoped to the authenticated account; never expose tokens across users.';
