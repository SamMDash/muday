-- Extend the per-user durable delta feed to chat messages.
-- Each participant receives their own RLS-scoped feed row; message content is
-- never exposed to unrelated users. The client can therefore resume message
-- history without relying on realtime delivery.

alter table public.user_sync_changes
  drop constraint if exists user_sync_changes_entity_type_check;

alter table public.user_sync_changes
  add constraint user_sync_changes_entity_type_check
  check (entity_type in ('cart_snapshot', 'wishlist_snapshot', 'chat_message'));

create or replace function private.capture_chat_message_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sender uuid;
  v_receiver uuid;
  v_payload jsonb;
  v_deleted_at bigint;
  v_user uuid;
begin
  if tg_op = 'DELETE' then
    v_sender := old.sender_id;
    v_receiver := old.receiver_id;
    v_payload := pg_catalog.to_jsonb(old);
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
  else
    v_sender := new.sender_id;
    v_receiver := new.receiver_id;
    v_payload := pg_catalog.to_jsonb(new);
    v_deleted_at := null;
  end if;

  -- Use the same per-user advisory lock as the cart/wishlist feed so each
  -- participant's sequence reflects committed source-row changes.
  foreach v_user in array array[v_sender, v_receiver] loop
    if v_user is not null then
      perform pg_catalog.pg_advisory_xact_lock(
        pg_catalog.hashtextextended(v_user::text, 0)
      );

      insert into public.user_sync_changes (
        user_id, entity_type, entity_id, payload, deleted_at
      ) values (
        v_user,
        'chat_message',
        case when tg_op = 'DELETE' then old.id::text else new.id::text end,
        case when tg_op = 'DELETE' then '{}'::jsonb else v_payload end,
        v_deleted_at
      );
    end if;
  end loop;

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_chat_message_sync_change()
  from public, anon, authenticated;

drop trigger if exists capture_chat_message_sync_change on public.chat_messages;
create trigger capture_chat_message_sync_change
  after insert or update or delete on public.chat_messages
  for each row execute function private.capture_chat_message_sync_change();

create index if not exists user_sync_changes_chat_owner_sequence_idx
  on public.user_sync_changes (user_id, sequence)
  where entity_type = 'chat_message';
