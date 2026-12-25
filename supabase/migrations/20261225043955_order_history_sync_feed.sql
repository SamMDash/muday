-- Add a minimal, owner-scoped order-history projection to the durable feed.
-- Payment results, payment credentials, shipping addresses, and internal
-- inventory/idempotency fields are deliberately excluded from the payload.

alter table public.user_sync_changes
  drop constraint if exists user_sync_changes_entity_type_check;

alter table public.user_sync_changes
  add constraint user_sync_changes_entity_type_check
  check (entity_type in (
    'cart_snapshot',
    'wishlist_snapshot',
    'chat_message',
    'chat_conversation',
    'chat_unread_count',
    'order'
  ));

create or replace function private.capture_order_history_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_order_id uuid;
  v_payload jsonb;
  v_deleted_at bigint;
begin
  if tg_op = 'DELETE' then
    v_owner := old.user_id;
    v_order_id := old.id;
    v_payload := '{}'::jsonb;
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
  else
    v_owner := new.user_id;
    v_order_id := new.id;
    v_deleted_at := null;
    v_payload := pg_catalog.jsonb_build_object(
      'id', new.id,
      'date', new.created_at,
      'total', new.total_price,
      'currency', coalesce(new.currency, 'ETB'),
      'items', coalesce(new.order_items, '[]'::jsonb),
      'status', coalesce(new.status, 'pending')
    );
  end if;

  if v_owner is null or v_order_id is null then
    return case when tg_op = 'DELETE' then old else new end;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_owner::text, 0)
  );

  insert into public.user_sync_changes (
    user_id, entity_type, entity_id, payload, deleted_at
  ) values (
    v_owner,
    'order',
    v_order_id::text,
    v_payload,
    v_deleted_at
  );

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_order_history_sync_change()
  from public, anon, authenticated;

drop trigger if exists capture_order_history_sync_change on public.orders;
create trigger capture_order_history_sync_change
  after insert or update or delete on public.orders
  for each row execute function private.capture_order_history_sync_change();

create index if not exists user_sync_changes_order_owner_sequence_idx
  on public.user_sync_changes (user_id, sequence)
  where entity_type = 'order';
