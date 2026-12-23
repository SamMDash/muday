-- Durable, account-scoped change feed for local-first cart and wishlist snapshots.
-- The per-user transaction advisory lock ensures sequence order also reflects
-- commit order for a given user (plain identity sequences alone do not).

create table if not exists public.user_sync_changes (
  sequence bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  entity_type text not null check (entity_type in ('cart_snapshot', 'wishlist_snapshot')),
  entity_id text not null,
  payload jsonb not null default '{}'::jsonb,
  deleted_at bigint,
  created_at timestamptz not null default now()
);

create index if not exists user_sync_changes_owner_entity_sequence_idx
  on public.user_sync_changes (user_id, entity_type, sequence);

alter table public.user_sync_changes enable row level security;

drop policy if exists "Users can read their own sync changes" on public.user_sync_changes;
create policy "Users can read their own sync changes"
  on public.user_sync_changes
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

revoke all on table public.user_sync_changes from anon, authenticated;
grant select on table public.user_sync_changes to authenticated;

create or replace function private.capture_user_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_entity_type text;
  v_items jsonb;
  v_deleted_at bigint;
begin
  if tg_op = 'DELETE' then
    v_user_id := old.user_id;
    v_entity_type := case when tg_table_name = 'carts'
      then 'cart_snapshot' else 'wishlist_snapshot' end;
    v_items := '[]'::jsonb;
    v_deleted_at := (extract(epoch from clock_timestamp()) * 1000)::bigint;
  else
    v_user_id := new.user_id;
    v_entity_type := case when tg_table_name = 'carts'
      then 'cart_snapshot' else 'wishlist_snapshot' end;
    v_items := case when tg_table_name = 'carts'
      then coalesce(new.cart_items, '[]'::jsonb)
      else coalesce(new.wishlist_items, '[]'::jsonb) end;
    v_deleted_at := null;
  end if;

  -- Serialize feed writes for this user until the source transaction commits.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_user_id::text, 0)
  );

  insert into public.user_sync_changes (
    user_id, entity_type, entity_id, payload, deleted_at
  ) values (
    v_user_id, v_entity_type, v_user_id::text,
    pg_catalog.jsonb_build_object('items', v_items), v_deleted_at
  );

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_user_sync_change() from public, anon, authenticated;

drop trigger if exists capture_cart_sync_change on public.carts;
create trigger capture_cart_sync_change
  after insert or update or delete on public.carts
  for each row execute function private.capture_user_sync_change();

drop trigger if exists capture_wishlist_sync_change on public.wishlists;
create trigger capture_wishlist_sync_change
  after insert or update or delete on public.wishlists
  for each row execute function private.capture_user_sync_change();
