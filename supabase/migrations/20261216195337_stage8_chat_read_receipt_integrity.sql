-- Restrict chat message updates to one-way read-receipt transitions by the recipient.
drop policy if exists "Participants can update messages" on public.chat_messages;
drop policy if exists "Senders can edit their own messages" on public.chat_messages;
drop policy if exists "Recipients can mark received messages read" on public.chat_messages;

create policy "Recipients can mark received messages read"
on public.chat_messages
for update
to authenticated
using (
  auth.uid() = receiver_id
  and coalesce(is_read, false) = false
)
with check (
  auth.uid() = receiver_id
  and is_read is true
  and read_at is not null
);

create or replace function public.enforce_chat_read_receipt_only()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $function$
begin
  -- Trusted backend maintenance may still perform controlled updates.
  if auth.uid() is null then
    if current_user in ('service_role', 'postgres', 'supabase_admin') then
      return new;
    end if;
    raise exception 'Authenticated recipient required to update chat messages'
      using errcode = '42501';
  end if;

  if auth.uid() <> old.receiver_id then
    raise exception 'Only the message recipient can update its read receipt'
      using errcode = '42501';
  end if;

  if new.id is distinct from old.id
     or new.product_id is distinct from old.product_id
     or new.sender_id is distinct from old.sender_id
     or new.receiver_id is distinct from old.receiver_id
     or new.message is distinct from old.message
     or new.type is distinct from old.type
     or new.product_snapshot is distinct from old.product_snapshot
     or new.created_at is distinct from old.created_at then
    raise exception 'Chat message content and participants are immutable'
      using errcode = '42501';
  end if;

  if coalesce(old.is_read, false) is true
     or new.is_read is not true
     or new.read_at is null then
    raise exception 'A message can only transition once from unread to read'
      using errcode = '22023';
  end if;

  return new;
end;
$function$;

drop trigger if exists enforce_chat_read_receipt_only on public.chat_messages;
create trigger enforce_chat_read_receipt_only
before update on public.chat_messages
for each row
execute function public.enforce_chat_read_receipt_only();

create index if not exists idx_chat_messages_receiver_unread_created
on public.chat_messages (receiver_id, created_at desc)
where is_read is false or is_read is null;

create index if not exists idx_chat_messages_conversation_created
on public.chat_messages (product_id, sender_id, receiver_id, created_at desc);
